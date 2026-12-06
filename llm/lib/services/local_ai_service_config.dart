
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';

class LocalAiConfig {
  const LocalAiConfig({
    this.contextTokens = 1024,
    this.maxOutputTokens = 256,

    this.temperature = 0.65,
    this.topK = 40,
    this.topP = 0.90,
    this.randomSeed,

    this.enableThinking = false,
    this.enableSpeculativeDecoding = false,

    this.supportImage = true,
    this.maxNumImages = 1,

    this.preferredBackend = PreferredBackend.cpu,

    this.maxToolTurns = 4,
  })  : assert(contextTokens >= 1024),
        assert(maxOutputTokens > 0),
        assert(maxOutputTokens <= contextTokens),
        assert(temperature >= 0),
        assert(topK > 0),
        assert(topP > 0 && topP <= 1),
        assert(maxNumImages > 0),
        assert(maxToolTurns > 0);

  // Context configuration.
  final int contextTokens;
  final int maxOutputTokens;

  // Sampling configuration.
  final double temperature;
  final int topK;
  final double topP;
  final int? randomSeed;

  // Generation configuration.
  final bool enableThinking;
  final bool enableSpeculativeDecoding;

  // Multimodal configuration.
  final bool supportImage;
  final int maxNumImages;

  // Runtime configuration.
  final PreferredBackend preferredBackend;

  // Function calling.
  final int maxToolTurns;
}

class LocalAiServiceConfig {
  LocalAiServiceConfig({
    LocalAiConfig config = const LocalAiConfig(),
  }) : config = config;
  final LocalAiConfig config;
  
  static const String modelAsset = 'assets/models/gemma-4-E2B-it.litertlm';
  InferenceModel? _model;
  InferenceChat? _chat;

  bool get isReady => _chat != null;

  Future<void> initialize()async{
    if(!FlutterEdgeAi.hasActiveModel()){
      await installModel();
    }

    _model = await FlutterEdgeAi.getActiveModel(
      maxTokens: config.contextTokens,
      preferredBackend: config.preferredBackend,
      supportImage: config.supportImage,
      maxNumImages: config.supportImage
          ? config.maxNumImages
          : null,
      maxConcurrentSessions: 1,
      enableSpeculativeDecoding: config.enableSpeculativeDecoding,
    );

    _chat = await _model?.openChat(
      modelType: ModelType.gemma4,
      supportImage: config.supportImage,
      supportsFunctionCalls: true,
      tools: tools(),
      toolChoice: ToolChoice.auto,
      // Sampling.
      temperature: config.temperature,
      topK: config.topK,
      topP: config.topP,
      randomSeed: config.randomSeed,
      // Generation.
      enableThinking: config.enableThinking,
      maxOutputTokens: config.maxOutputTokens,
      systemInstruction: '''
You are Kwanza AI, a helpful local AI assistant.

Rules:
- Answer accurately and clearly.
- Be friendly and helpful.
- Use available tools when necessary.
- Never invent tool results.
- Explain answers in a simple and understandable way.
- Keep answers concise unless more detail is requested.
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