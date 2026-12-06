
import 'dart:typed_data';

import 'package:ailocal/models/chat_message.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:litertlm_dart/litertlm_dart.dart' as lm;


class LocalAiConfig {
  const LocalAiConfig({
    this.contextTokens = 1024,
    this.maxOutputTokens = 256,
    // Sampling.
    this.temperature = 0.65,
    this.topK = 40,
    this.topP = 0.90,
    this.randomSeed = 0,
    this.useModelDefaultSampler = false,
    // Thinking.
    this.enableThinking = false,
    this.thinkingTokenBudget = 128,
    // Multimodal.
    this.supportImage = true,
    this.maxNumImages = 1,
    // Runtime.
    this.cpuThreads = 6,
    // Conversation.
    this.systemInstruction = '''
You are Kwanza AI, a helpful local AI assistant.

Rules:
- Answer accurately and clearly.
- Be friendly and helpful.
- Use available tools when necessary.
- Never invent tool results.
- Explain answers in a simple and understandable way.
- Keep answers concise unless more detail is requested.
''',
  })  : assert(contextTokens >= 1024),
        assert(maxOutputTokens > 0),
        assert(maxOutputTokens <= contextTokens),
        assert(temperature >= 0),
        assert(topK > 0),
        assert(topP > 0 && topP <= 1),
        assert(thinkingTokenBudget == -1 ||
            thinkingTokenBudget > 0),
        assert(maxNumImages > 0),
        assert(cpuThreads > 0);
  // Runtime.
  final int contextTokens;
  final int cpuThreads;
  // Generation.
  final int maxOutputTokens;
  // Sampling.
  final double temperature;
  final int topK;
  final double topP;
  final int randomSeed;
  final bool useModelDefaultSampler;
  // Thinking.
  final bool enableThinking;
  final int thinkingTokenBudget;
  // Multimodal.
  final bool supportImage;
  final int maxNumImages;
  // Conversation.
  final String systemInstruction;

  // ==========================================
  // COPY WITH
  // ==========================================

  LocalAiConfig copyWith({
    int? contextTokens,
    int? maxOutputTokens,
    double? temperature,
    int? topK,
    double? topP,
    int? randomSeed,
    bool? useModelDefaultSampler,
    bool? enableThinking,
    int? thinkingTokenBudget,
    bool? supportImage,
    int? maxNumImages,
    int? cpuThreads,
    String? systemInstruction,
  }) {
    return LocalAiConfig(
      contextTokens: contextTokens ?? this.contextTokens,
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,

      temperature: temperature ?? this.temperature,
      topK: topK ?? this.topK,
      topP: topP ?? this.topP,
      randomSeed: randomSeed ?? this.randomSeed,
      useModelDefaultSampler:
          useModelDefaultSampler ?? this.useModelDefaultSampler,

      enableThinking: enableThinking ?? this.enableThinking,
      thinkingTokenBudget:
          thinkingTokenBudget ?? this.thinkingTokenBudget,

      supportImage: supportImage ?? this.supportImage,
      maxNumImages: maxNumImages ?? this.maxNumImages,

      cpuThreads: cpuThreads ?? this.cpuThreads,

      systemInstruction:
          systemInstruction ?? this.systemInstruction,
    );
  }
}

class LocalAiService {
  LocalAiService({
    LocalAiConfig config = const LocalAiConfig(),
  }) : config = config;
  final LocalAiConfig config;
  static const String modelAsset = 'assets/models/gemma-4-E2B-it.litertlm';
  static const String modelFileName = 'gemma-4-E2B-it.litertlm';
  lm.Engine? _engine;
  lm.Conversation? _chat;
  Function(String toolName)? _onToolCall;
  // Transcript untuk memulihkan history ketika engine dibuat ulang.
  List<lm.Message> _history = [];
  bool get isReady => _chat != null;
  // ==========================================
  // INITIALIZATION
  // ==========================================
  Future<void> initialize({List<ChatMessage> history = const []}) async {
    if (_engine != null || _chat != null) {
      await dispose();
    }
    _history = _convertHistory(history);
    final modelPath = await _resolveModelPath();
    try {
      // ======================================
      // CREATE LITERT ENGINE
      // ======================================
      _engine = await lm.Engine.create(
        lm.EngineConfig(
          modelPath: modelPath,
          // CPU THREAD CONFIGURATION.
          backend: lm.Backend.cpu(
            threadCount: config.cpuThreads,
          ),
          // Vision encoder.
          visionBackend: config.supportImage
              ? const lm.Backend.cpu()
              : null,
          // Context.
          maxNumTokens: config.contextTokens,
          // Maximum images.
          maxNumImages: config.supportImage
              ? config.maxNumImages
              : null,
        ),
      );
      // ======================================
      // CREATE CHAT
      // ======================================
      await _openChat();
    } catch (_) {
      await dispose();
      rethrow;
    }
  }

  // ==========================================
  // GET MODEL PATH
  // ==========================================

  Future<String> _resolveModelPath() async {
    try {
      return await FlutterEdgeAi.getModelPath(
        modelFileName,
      );
    } catch (_) {
      // Install model when it is not available.
      await installModel();
      return await FlutterEdgeAi.getModelPath(
        modelFileName,
      );
    }
  }

  // ==========================================
  // INSTALL MODEL
  // ==========================================

  Future<void> installModel() async {
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemma4,
      fileType: ModelFileType.litertlm,
    ).fromAsset(modelAsset).install();
  }

  // ==========================================
  // CREATE CONVERSATION
  // ==========================================

  Future<void> _openChat() async {
    final engine = _engine;
    if (engine == null) {
      throw StateError('Engine is not initialized.');
    }
    _chat = await engine.createConversation(
      lm.ConversationConfig(
        systemInstruction: config.systemInstruction,
        initialMessages: _history,
        samplerConfig: config.useModelDefaultSampler
            ? null
            : lm.SamplerConfig(
                temperature: config.temperature,
                topK: config.topK,
                topP: config.topP,
                seed: config.randomSeed,
              ),
        thinkingConfig: lm.ThinkingConfig(
          enableThinking: config.enableThinking,
          thinkingTokenBudget: config.thinkingTokenBudget,
        ),
        maxOutputTokens: config.maxOutputTokens,
        tools: _buildTools(),
        automaticToolCalling: true,
      ),
    );
  }

  // ==========================================
  // TOOLS
  // ==========================================

  List<lm.Tool> _buildTools() {
    return [
      lm.Tool(
        name: 'get_current_time',
        description: 'Get current device date and time.',
        parameters: {
          'type': 'object',
          'properties': <String, dynamic>{},
        },
        execute: (arguments) {
          return _executeTool(
            'get_current_time',
            arguments,
          );
        },
      ),

      lm.Tool(
        name: 'calculate',
        description: 'Calculate two numbers.',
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
        },
        execute: (arguments) {
          return _executeTool(
            'calculate',
            arguments,
          );
        },
      ),
    ];
  }

  // ==========================================
  // EXECUTE TOOL
  // ==========================================

  Future<Map<String, Object?>> _executeTool(
    String toolName,
    Map<String, Object?> arguments,
  ) async {
    _onToolCall?.call(toolName);

    if (toolName == 'get_current_time') {
      final now = DateTime.now();

      return {
        'success': true,
        'date': now.toIso8601String(),
        'formatted': now.toString(),
      };
    }

    if (toolName == 'calculate') {
      final a = (arguments['a'] as num?)?.toDouble();
      final b = (arguments['b'] as num?)?.toDouble();
      final operation = arguments['operation'];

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

    return {
      'success': false,
      'error': 'Unknown tool',
    };
  }

  // ==========================================
  // SEND MESSAGE
  // ==========================================

  Stream<String> sendMessage({
    required String text,
    Uint8List? imageBytes,
    Function(String toolName)? onToolCall,
  }) async* {
    final chat = _chat;

    if (chat == null) {
      throw StateError('Model AI not loaded.');
    }
    _onToolCall = onToolCall;
    // ========================================
    // BUILD MESSAGE
    // ========================================
    final contents = <lm.Content>[];
    // Gemma 4 expects image before text.
    if (imageBytes != null) {
      contents.add(
        lm.Content.imageBytes(imageBytes),
      );
    }
    contents.add(
      lm.Content.text(text),
    );
    final message = lm.Message(
      role: lm.Role.user,
      contents: contents,
    );
    _history.add(message);
    final responseBuffer = StringBuffer();
    try {
      // ======================================
      // STREAM RESPONSE
      // ======================================
      await for (final response in chat.sendMessageStream(message)){
        if (response.text.isEmpty) continue;
        responseBuffer.write(response.text);
        yield response.text;
      }
      // Save assistant response.
      final responseText = responseBuffer.toString();
      if (responseText.isNotEmpty) {
        _history.add(
          lm.Message.model(responseText),
        );
      }
    } catch (_) {
      // Remove incomplete user message.
      if (_history.isNotEmpty) {
        _history.removeLast();
      }
      rethrow;
    } finally {
      _onToolCall = null;
    }
  }

  // ==========================================
  // CONVERT HISTORY
  // ==========================================

  List<lm.Message> _convertHistory(List<ChatMessage> messages) {
    final result = <lm.Message>[];
    for (final message in messages) {
      // Do not restore error messages.
      if (!message.isUser &&
          message.text.startsWith('Error:')) {
        continue;
      }
      final contents = <lm.Content>[];
      if (message.imageBytes != null) {
        contents.add(
          lm.Content.imageBytes(message.imageBytes!),
        );
      }
      if (message.text.trim().isNotEmpty) {
        contents.add(
          lm.Content.text(message.text),
        );
      }
      if (contents.isEmpty) continue;
      result.add(
        lm.Message(
          role: message.isUser
              ? lm.Role.user
              : lm.Role.model,
          contents: contents,
        ),
      );
    }
    return result;
  }

  // ==========================================
  // CLEAR HISTORY
  // ==========================================

  Future<void> clearHistory() async {
    _history.clear();
    await _chat?.close();
    _chat = null;
    if (_engine != null) {
      await _openChat();
    }
  }

  // ==========================================
  // DISPOSE
  // ==========================================
  Future<void> dispose() async {
    _onToolCall = null;
    final chat = _chat;
    _chat = null;
    if (chat != null) {
      await chat.close();
    }
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      await engine.close();
    }
  }
}