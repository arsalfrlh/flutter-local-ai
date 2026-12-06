
import 'dart:math';

import 'package:ailocal/services/local_ai_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AiSettingsScreen extends StatefulWidget {
  const AiSettingsScreen({
    super.key,
    required this.initialConfig,
    required this.maxCpuThreads,
  });

  final LocalAiConfig initialConfig;
  final int maxCpuThreads;

  @override
  State<AiSettingsScreen> createState() =>
      _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  // ==========================================
  // CONTROLLERS
  // ==========================================

  late final TextEditingController _seedController;
  late final TextEditingController _systemController;

  // ==========================================
  // RUNTIME
  // ==========================================

  late int _cpuThreads;
  late int _contextTokens;
  late bool _supportImage;
  late int _maxNumImages;

  // ==========================================
  // GENERATION
  // ==========================================

  late int _maxOutputTokens;
  late bool _enableThinking;
  late int _thinkingTokenBudget;

  // ==========================================
  // SAMPLING
  // ==========================================

  late double _temperature;
  late int _topK;
  late double _topP;
  late bool _useModelDefaultSampler;

  // ==========================================
  // INITIALIZATION
  // ==========================================

  @override
  void initState() {
    super.initState();

    final config = widget.initialConfig;

    _cpuThreads = config.cpuThreads
        .clamp(1, widget.maxCpuThreads);

    _contextTokens = config.contextTokens;
    _supportImage = config.supportImage;
    _maxNumImages = config.maxNumImages;

    _maxOutputTokens = config.maxOutputTokens;
    _enableThinking = config.enableThinking;
    _thinkingTokenBudget = config.thinkingTokenBudget;

    _temperature = config.temperature;
    _topK = config.topK;
    _topP = config.topP;
    _useModelDefaultSampler = config.useModelDefaultSampler;

    _seedController = TextEditingController(
      text: config.randomSeed.toString(),
    );

    _systemController = TextEditingController(
      text: config.systemInstruction,
    );
  }

  // ==========================================
  // SAVE SETTINGS
  // ==========================================

  void _saveSettings() {
    final seed = int.tryParse(
      _seedController.text.trim(),
    );

    if (seed == null || seed < 0 || seed > 2147483647) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seed must be between 0 and 2147483647.'),
        ),
      );

      return;
    }

    final instruction = _systemController.text.trim();

    if (instruction.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('System instruction cannot be empty.'),
        ),
      );

      return;
    }

    final updatedConfig = widget.initialConfig.copyWith(
      cpuThreads: _cpuThreads,

      contextTokens: _contextTokens,
      supportImage: _supportImage,
      maxNumImages: _maxNumImages,

      maxOutputTokens: _maxOutputTokens,
      enableThinking: _enableThinking,
      thinkingTokenBudget: _thinkingTokenBudget,

      temperature: _temperature,
      topK: _topK,
      topP: _topP,
      randomSeed: seed,
      useModelDefaultSampler: _useModelDefaultSampler,

      systemInstruction: instruction,
    );

    Navigator.pop(context, updatedConfig);
  }

  // ==========================================
  // RANDOM SEED
  // ==========================================

  void _generateRandomSeed() {
    setState(() {
      _seedController.text =
          Random.secure().nextInt(2147483647).toString();
    });
  }

  // ==========================================
  // DROPDOWN
  // ==========================================

  Widget _dropdown({
    required String label,
    required int value,
    required List<int> items,
    required ValueChanged<int?> onChanged,
    String Function(int value)? labelBuilder,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
      ),

      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          isExpanded: true,

          items: items.map((item) {
            return DropdownMenuItem<int>(
              value: item,
              child: Text(
                labelBuilder?.call(item) ?? item.toString(),
              ),
            );
          }).toList(),

          onChanged: onChanged,
        ),
      ),
    );
  }

  // ==========================================
  // SLIDER
  // ==========================================

  Widget _slider({
    required String title,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,

          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),

            Text(
              valueText,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
          ],
        ),

        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ==========================================
  // SETTINGS SECTION
  // ==========================================

  Widget _section({
    required String title,
    required String description,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Colors.deepPurple,
                ),

                const SizedBox(width: 10),

                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 5),

            Text(
              description,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 20),

            ...children,
          ],
        ),
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final outputOptions = [
      128,
      256,
      512,
      1024,
      2048,
    ].where((value) => value <= _contextTokens).toList();

    final thinkingOptions = [
      -1,
      64,
      128,
      256,
      512,
      1024,
      2048,
    ].where((value) {
      return value == -1 || value <= _maxOutputTokens;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Settings'),

        actions: [
          TextButton.icon(
            onPressed: _saveSettings,

            icon: const Icon(Icons.save_outlined),

            label: const Text('Apply'),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [
          // ====================================
          // RUNTIME SETTINGS
          // ====================================

          _section(
            title: 'Runtime Settings',
            description: 'Configure model execution and resources.',
            icon: Icons.memory_rounded,

            children: [
              _slider(
                title: 'CPU Threads',
                valueText: '$_cpuThreads / ${widget.maxCpuThreads}',
                value: _cpuThreads.toDouble(),
                min: 1,
                max: widget.maxCpuThreads.toDouble(),
                divisions: widget.maxCpuThreads > 1
                    ? widget.maxCpuThreads - 1
                    : 1,

                onChanged: (value) {
                  setState(() {
                    _cpuThreads = value.round();
                  });
                },
              ),

              const Divider(height: 25),

              _dropdown(
                label: 'Context Length',
                value: _contextTokens,
                items: const [
                  1024,
                  2048,
                  4096,
                  8192,
                ],

                labelBuilder: (value) => '$value tokens',

                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _contextTokens = value;

                    if (_maxOutputTokens > value) {
                      _maxOutputTokens = value;
                    }

                    if (_thinkingTokenBudget > _maxOutputTokens) {
                      _thinkingTokenBudget = _maxOutputTokens;
                    }
                  });
                },
              ),

              const SizedBox(height: 15),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Image Support'),
                subtitle: const Text(
                  'Allow the model to process images.',
                ),
                value: _supportImage,

                onChanged: (value) {
                  setState(() {
                    _supportImage = value;
                  });
                },
              ),

              if (_supportImage)
                _dropdown(
                  label: 'Maximum Images',
                  value: _maxNumImages,
                  items: const [1, 2, 3, 4],
                  labelBuilder: (value) => '$value images',

                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _maxNumImages = value;
                    });
                  },
                ),
            ],
          ),

          // ====================================
          // GENERATION SETTINGS
          // ====================================

          _section(
            title: 'Generation Settings',
            description: 'Configure response length and reasoning.',
            icon: Icons.auto_awesome,

            children: [
              _dropdown(
                label: 'Maximum Output Tokens',
                value: _maxOutputTokens,
                items: outputOptions,
                labelBuilder: (value) => '$value tokens',

                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _maxOutputTokens = value;

                    if (_thinkingTokenBudget > value) {
                      _thinkingTokenBudget = value;
                    }
                  });
                },
              ),

              const SizedBox(height: 15),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,

                title: const Text('Enable Thinking'),

                subtitle: const Text(
                  'Allow Gemma to use its reasoning mode.',
                ),

                value: _enableThinking,

                onChanged: (value) {
                  setState(() {
                    _enableThinking = value;
                  });
                },
              ),

              if (_enableThinking) ...[
                const SizedBox(height: 12),

                _dropdown(
                  label: 'Thinking Token Budget',
                  value: _thinkingTokenBudget,
                  items: thinkingOptions,

                  labelBuilder: (value) {
                    return value == -1
                        ? 'Unlimited'
                        : '$value tokens';
                  },

                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _thinkingTokenBudget = value;
                    });
                  },
                ),

                const SizedBox(height: 8),

                Text(
                  'Thinking and final response tokens share the '
                  'Maximum Output Tokens limit.',

                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange.shade800,
                  ),
                ),
              ],
            ],
          ),

          // ====================================
          // SAMPLING SETTINGS
          // ====================================

          _section(
            title: 'Sampling Settings',
            description: 'Control how the model selects tokens.',
            icon: Icons.tune_rounded,

            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,

                title: const Text('Use Model Default Sampler'),

                subtitle: const Text(
                  'Use sampling parameters embedded in the model.',
                ),

                value: _useModelDefaultSampler,

                onChanged: (value) {
                  setState(() {
                    _useModelDefaultSampler = value;
                  });
                },
              ),

              if (!_useModelDefaultSampler) ...[
                const Divider(height: 25),

                _slider(
                  title: 'Temperature',
                  valueText: _temperature.toStringAsFixed(2),
                  value: _temperature,
                  min: 0,
                  max: 2,
                  divisions: 40,

                  onChanged: (value) {
                    setState(() {
                      _temperature = value;
                    });
                  },
                ),

                const SizedBox(height: 10),

                _slider(
                  title: 'Top K',
                  valueText: '$_topK',
                  value: _topK.toDouble(),
                  min: 1,
                  max: 100,
                  divisions: 99,

                  onChanged: (value) {
                    setState(() {
                      _topK = value.round();
                    });
                  },
                ),

                const SizedBox(height: 10),

                _slider(
                  title: 'Top P',
                  valueText: _topP.toStringAsFixed(2),
                  value: _topP,
                  min: 0.05,
                  max: 1,
                  divisions: 19,

                  onChanged: (value) {
                    setState(() {
                      _topP = value;
                    });
                  },
                ),

                const Divider(height: 25),

                const Text(
                  'Random Seed',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _seedController,

                        keyboardType: TextInputType.number,

                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],

                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'Enter seed',
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    IconButton.filledTonal(
                      onPressed: _generateRandomSeed,

                      icon: const Icon(
                        Icons.shuffle_rounded,
                      ),

                      tooltip: 'Generate random seed',
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  'Use 0 as the initial seed, or generate a different '
                  'number when you want a different sampling sequence.',

                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ],
          ),

          // ====================================
          // SYSTEM INSTRUCTION
          // ====================================

          _section(
            title: 'System Instruction',
            description: 'Define the assistant personality and behavior.',
            icon: Icons.description_outlined,

            children: [
              TextField(
                controller: _systemController,

                minLines: 5,
                maxLines: 12,

                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter system instruction...',
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,

            child: FilledButton.icon(
              onPressed: _saveSettings,

              icon: const Icon(Icons.check),

              label: const Text('Apply Configuration'),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _seedController.dispose();
    _systemController.dispose();

    super.dispose();
  }
}