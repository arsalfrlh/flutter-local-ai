

import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';

class LocalAiServiceSimple {
  static const String modelAsset = 'assets/models/gemma-4-E2B-it.litertlm';
  InferenceModel? _model;
  InferenceChat? _chat;

  bool get isReady => _chat != null;

  Future<void> initialize()async{
    if(!FlutterEdgeAi.hasActiveModel()){
      await installModel();
    }

    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: 1024,
      supportImage: true,
      preferredBackend: PreferredBackend.cpu,
      maxConcurrentSessions: 1
    );

    _chat = await _model?.openChat(
      modelType: ModelType.gemma4,
      supportImage: true,
      supportsFunctionCalls: true,
      tools: tools(),
      toolChoice: ToolChoice.auto,
      // enableThinking: true,
      maxOutputTokens: 256,
      systemInstruction: '''
You are a helpful local AI assistant.
Your name is Kwanza AI.
Rules:
- You can answer general question
- Be friendly and helpful.
- Use available tools when necessary.
- Never invent tool results.
- Explain your answers clearly.
'''
    );
  }

  Future<void> installModel()async{
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemma4,
      fileType: ModelFileType.litertlm
    ).fromAsset(modelAsset).install();
  }

  List<Tool> tools(){
    return [
      Tool(
        name: "get_current_time",
        description: "Get current device date and time.",
        parameters: {
          'type': 'object',
          'properties': <String, dynamic>{},
        }
      ),
      Tool(
        name: "calculate",
        description: "Calculate two numbers.",
        parameters: {
          'type': 'object',
          'properties': {
            'a': {
              'type': 'number',
              'description': 'First number',
            },
            'b': {
              'type': 'number',
              'description': 'Second number',
            },
            'operation': {
              'type': 'string',
              'enum': [
                'add',
                'subtract',
                'multiply',
                'divide',
              ],
            },
          },
          'required': [
            'a',
            'b',
            'operation',
          ],
        }
      )
    ];
  }

  Future<Map<String, dynamic>> execTool(FunctionCallResponse call)async{
    final toolName = call.name;
    final arguments = call.args;

    if(toolName == "get_current_time"){
      final now = DateTime.now();
      return {
        'success': true,
        'date': now.toIso8601String(),
        'formatted': now.toString(),
      };
    }else if(toolName == "calculate"){
      final a = (arguments['a'] as num?)?.toDouble();
      final b = (arguments['b'] as num?)?.toDouble();
      final operation = arguments['operation'] as String?;
      if (a == null || b == null || operation == null) {
        return {
          'success': false,
          'error': 'Invalid arguments',
        };
      }
      double result;
      switch (operation) {
        case 'add':
          result = a + b;
          break;
        case 'subtract':
          result = a - b;
          break;
        case 'multiply':
          result = a * b;
          break;
        case 'divide':
          if (b == 0) {
            return {
              'success': false,
              'error': 'Cannot divide by zero',
            };
          }
          result = a / b;
          break;
        default:
          return {
            'success': false,
            'error': 'Unknown operation',
          };
      }
      return {
        'success': true,
        'result': result,
      };
    }
    return{
      "success": false,
      "error": "Unknown Tool calling"
    };
  }
  
  Stream<String> sendMessage({required String text, Uint8List? imageBytes, Function(String toolName)? onToolCall})async*{
    if(_chat == null){
      throw Exception("Model AI not loaded");
    }

    final message = imageBytes != null
    ? Message.withImage(text: text, imageBytes: imageBytes)
    : Message.text(text: text);

    await _chat!.addQueryChunk(message);
    final streamResponse = _chat!.generateChatResponseWithTools(
      maxToolTurns: 5,
      onToolCall: (call)async{
        onToolCall?.call(call.name);
        final result = await execTool(call);
        print("Tool Result: ${result.toString()}");
        return result;
      }
    );

    await for(final response in streamResponse){
      if(response is TextResponse){
        yield response.token;
      }

      if(response is ThinkingResponse){
        print("Thinking: ${response.content}");
      }
    }
  }

  Future<void> clearHistory() async {
    await _chat?.clearHistory();
  }

  Future<void> dispose() async {
    await _chat?.close();
    await _model?.close();
    _chat = null;
    _model = null;
  }
}