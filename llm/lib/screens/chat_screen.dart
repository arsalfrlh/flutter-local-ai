
import 'dart:async';
import 'dart:io';

import 'package:ailocal/models/chat_message.dart';
import 'package:ailocal/screens/ai_settings_screen.dart';
import 'package:ailocal/services/local_ai_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // ==========================================
  // SERVICES
  // ==========================================
  late LocalAiService _ai;
  late LocalAiConfig _config;
  int get _maxCpuThreads {
    final processors = Platform.numberOfProcessors;
    return processors > 0 ? processors : 1;
  }
  final ImagePicker _imagePicker = ImagePicker();

  // ==========================================
  // CONTROLLERS
  // ==========================================

  final TextEditingController _controller =
      TextEditingController();

  // ==========================================
  // CHAT DATA
  // ==========================================

  final List<ChatMessage> _messages = [];

  XFile? _selectedImage;

  // ==========================================
  // STATES
  // ==========================================

  bool _initializing = true;

  bool _isReady = false;

  bool _isSending = false;

  String? _errorMessage;

  String? _activeTool;

  // ==========================================
  // INITIALIZATION
  // ==========================================

  @override
  void initState() {
    super.initState();
    _config = LocalAiConfig(
      cpuThreads: _maxCpuThreads >= 6
          ? 6
          : _maxCpuThreads,
    );
    _ai = LocalAiService(
      config: _config,
    );
    _initializeAI();
  }

  Future<void> _initializeAI() async {
    try {
      setState(() {
        _initializing = true;
        _isReady = false;
        _errorMessage = null;
      });

      await _ai.initialize(
        history: _messages,
      );

      if (!mounted) return;

      setState(() {
        _isReady = true;
      });

    } catch (e) {
      _showError(e);

    } finally {
      if (mounted) {
        setState(() {
          _initializing = false;
        });
      }
    }
  }

  // ==========================================
  // PICK IMAGE
  // ==========================================

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1280,
      );

      if (image == null) return;

      setState(() {
        _selectedImage = image;
      });

    } catch (e) {
      _showError(e);
    }
  }

  // ==========================================
  // SEND MESSAGE
  // ==========================================

  Future<void> _sendMessage() async {
    if (!_isReady || _isSending) return;

    final text = _controller.text.trim();

    final selectedImage = _selectedImage;

    if (text.isEmpty && selectedImage == null) return;

    try {
      // Read image bytes.
      final imageBytes = selectedImage != null
          ? await selectedImage.readAsBytes()
          : null;

      // Create user message.
      final userMessage = ChatMessage(
        text: text.isEmpty
            ? 'Describe this image.'
            : text,
        isUser: true,
        imageBytes: imageBytes,
      );

      // Create empty assistant message.
      final assistantMessage = ChatMessage(
        text: '',
        isUser: false,
      );

      // Update UI.
      setState(() {
        _messages.add(userMessage);

        _messages.add(assistantMessage);

        _selectedImage = null;

        _activeTool = null;

        _isSending = true;
      });

      _controller.clear();

      // Send to local AI.
      await for (final token in _ai.sendMessage(
        text: text.isEmpty
            ? 'Describe this image.'
            : text,

        imageBytes: imageBytes,

        // Listen to tool execution.
        onToolCall: (toolName) {
          if (!mounted) return;

          setState(() {
            _activeTool = toolName;
          });
        },
      )) {
        if (!mounted) return;

        // Append token to assistant message.
        setState(() {
          assistantMessage.text += token;

          _activeTool = null;
        });
      }

      // Handle empty response.
      if (assistantMessage.text.trim().isEmpty) {
        assistantMessage.text = 'No response generated.';
      }

    } catch (e) {
      if (mounted && _messages.isNotEmpty) {
        setState(() {
          _messages.last.text = 'Error: $e';
        });
      }

    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;

          _activeTool = null;
        });
      }
    }
  }

  // ==========================================
  // CLEAR CONVERSATION
  // ==========================================

  Future<void> _clearChat() async {
    if (_isSending) return;

    try {
      await _ai.clearHistory();

      if (!mounted) return;

      setState(() {
        _messages.clear();

        _errorMessage = null;
      });

    } catch (e) {
      _showError(e);
    }
  }

  // ==========================================
  // ERROR HANDLER
  // ==========================================

  void _showError(Object error) {
    if (!mounted) return;

    setState(() {
      _errorMessage = error.toString();
    });
  }

  // ==========================================
  // SETUP SCREEN
  // ==========================================

  // ==========================================
  // OPEN AI SETTINGS
  // ==========================================

  Future<void> _openAiSettings() async {
    if (_isSending || _initializing) return;

    final updatedConfig =
        await Navigator.of(context).push<LocalAiConfig>(
      MaterialPageRoute(
        builder: (context) {
          return AiSettingsScreen(
            initialConfig: _config,
            maxCpuThreads: _maxCpuThreads,
          );
        },
      ),
    );

    if (!mounted || updatedConfig == null) {
      return;
    }

    await _applyAiConfig(updatedConfig);
  }

  // ==========================================
  // APPLY AI CONFIGURATION
  // ==========================================

  Future<void> _applyAiConfig(
    LocalAiConfig updatedConfig,
  ) async {
    if (_isSending || _initializing) return;

    setState(() {
      _config = updatedConfig;

      _initializing = true;
      _isReady = false;

      _errorMessage = null;
    });

    try {
      // Close previous model.
      await _ai.dispose();

      if (!mounted) return;

      // Create service with updated configuration.
      _ai = LocalAiService(
        config: _config,
      );

      // Reload model and restore previous conversation.
      await _initializeAI();

    } catch (e) {
      _showError(e);
    }
  }

  Widget _buildSetupScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            const Icon(
              Icons.memory_rounded,
              size: 80,
              color: Colors.deepPurple,
            ),

            const SizedBox(height: 20),

            const Text(
              'Local AI Assistant',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Gemma 4 E2B is running locally on your device.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 25),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Gemma 4 E2B',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text('Model format: .litertlm'),

                    const Text('Inference: LiteRT-LM'),

                    const Text('Vision: Supported'),

                    const Text('Function Calling: Supported'),

                    const Text('Streaming: Supported'),

                    const SizedBox(height: 20),

                    if (_initializing) ...[
                      const LinearProgressIndicator(),

                      const SizedBox(height: 12),

                      const Text(
                        'Initializing local AI model...',
                      ),
                    ],

                    if (_errorMessage != null) ...[
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),

                      const SizedBox(height: 15),

                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton.icon(
                          onPressed: _initializeAI,

                          icon: const Icon(Icons.refresh),

                          label: const Text('Try Again'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // CHAT MESSAGE BUBBLE
  // ==========================================

  Widget _buildMessage(ChatMessage message) {
    return Align(
      alignment: message.isUser
          ? Alignment.centerRight
          : Alignment.centerLeft,

      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 310,
        ),

        margin: const EdgeInsets.symmetric(
          vertical: 7,
          horizontal: 12,
        ),

        padding: const EdgeInsets.all(14),

        decoration: BoxDecoration(
          color: message.isUser
              ? Colors.deepPurple
              : Colors.grey.shade200,

          borderRadius: BorderRadius.circular(16),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // Display image.
            if (message.imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),

                child: Image.memory(
                  message.imageBytes!,

                  width: 230,

                  fit: BoxFit.cover,
                ),
              ),

              const SizedBox(height: 10),
            ],

            // Display text.
            SelectableText(
              message.text.isEmpty
                  ? '...'
                  : message.text,

              style: TextStyle(
                fontSize: 15,

                height: 1.5,

                color: message.isUser
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // IMAGE PREVIEW
  // ==========================================

  Widget _buildImagePreview() {
    if (_selectedImage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 110,

      padding: const EdgeInsets.all(10),

      alignment: Alignment.centerLeft,

      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),

            child: Image.file(
              File(_selectedImage!.path),

              width: 100,

              height: 100,

              fit: BoxFit.cover,
            ),
          ),

          Positioned(
            top: 0,

            right: 0,

            child: IconButton(
              onPressed: () {
                setState(() {
                  _selectedImage = null;
                });
              },

              icon: const Icon(
                Icons.close,
                color: Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TOOL INDICATOR
  // ==========================================

  Widget _buildToolIndicator() {
    if (_activeTool == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),

      child: Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,

            child: CircularProgressIndicator(
              strokeWidth: 2,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              'Executing tool: $_activeTool',

              style: const TextStyle(
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INPUT AREA
  // ==========================================

  Widget _buildInputArea() {
    return SafeArea(
      top: false,

      child: Container(
        padding: const EdgeInsets.all(12),

        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,

          border: Border(
            top: BorderSide(
              color: Colors.grey.shade300,
            ),
          ),
        ),

        child: Row(
          children: [
            // Image button.
            IconButton(
              onPressed: _isSending
                  ? null
                  : _pickImage,

              icon: const Icon(
                Icons.image_outlined,
              ),
            ),

            // Text input.
            Expanded(
              child: TextField(
                controller: _controller,

                minLines: 1,

                maxLines: 5,

                textInputAction: TextInputAction.newline,

                decoration: InputDecoration(
                  hintText: 'Ask something...',

                  filled: true,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),

                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Send button.
            IconButton.filled(
              onPressed: _isSending
                  ? null
                  : _sendMessage,

              icon: const Icon(
                Icons.send,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // CHAT SCREEN
  // ==========================================

  Widget _buildChatScreen() {
    return Column(
      children: [
        // Conversation list.
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(
              vertical: 12,
            ),

            itemCount: _messages.length,

            itemBuilder: (context, index) {
              return _buildMessage(
                _messages[index],
              );
            },
          ),
        ),

        // Tool calling indicator.
        _buildToolIndicator(),

        // Image preview.
        _buildImagePreview(),

        // Input area.
        _buildInputArea(),
      ],
    );
  }

  // ==========================================
  // MAIN BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Local AI Assistant',

              style: TextStyle(
                fontSize: 17,
              ),
            ),

            Text(
              'Gemma 4 E2B • Offline',

              style: TextStyle(
                fontSize: 11,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            onPressed: (_initializing || _isSending)
                ? null
                : _openAiSettings,

            icon: const Icon(
              Icons.tune_rounded,
            ),

            tooltip: 'AI Settings',
          ),
          if (_isReady)
            IconButton(
              onPressed: _isSending
                  ? null
                  : _clearChat,

              icon: const Icon(
                Icons.delete_outline,
              ),

              tooltip: 'Clear conversation',
            ),
        ],
      ),

      body: _initializing
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _isReady
              ? _buildChatScreen()
              : _buildSetupScreen(),
    );
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _controller.dispose();

    unawaited(_ai.dispose());

    super.dispose();
  }
}