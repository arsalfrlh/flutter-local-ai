import 'package:ailocal/services/ai_service.dart';
import 'package:ailocal/services/media_service.dart';
import 'package:ailocal/services/qdrant_database.dart';
import 'package:flutter/material.dart';

class MultiEmbedPage extends StatefulWidget {
  const MultiEmbedPage({super.key});

  @override
  State<MultiEmbedPage> createState() => _MultiEmbedPageState();
}

class _MultiEmbedPageState extends State<MultiEmbedPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();

  SelectedMedia? _image;
  SelectedMedia? _audio;

  bool _saving = false;

  String? _vectorPreview;

  // Memilih gambar.
  Future<void> _pickImage() async {
    try {
      final result = await MediaService.pickImage();

      if (!mounted || result == null) return;

      setState(() {
        _image = result;
      });
    } catch (e) {
      _showMessage(e.toString());
    }
  }

  // Memilih audio.
  Future<void> _pickAudio() async {
    try {
      final result = await MediaService.pickAudio();

      if (!mounted || result == null) return;

      setState(() {
        _audio = result;
      });
    } catch (e) {
      _showMessage(e.toString());
    }
  }

  // Membuat embedding dan menyimpan produk.
  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _vectorPreview = null;
    });

    try {
      final name = _nameController.text.trim();
      final category = _categoryController.text.trim();
      final description = _descriptionController.text.trim();

      final price = double.parse(
        _priceController.text.trim(),
      );

      // Menggabungkan informasi produk.
      final text = '''
Product Name: $name
Category: $category
Description: $description
''';

      // Membuat multimodal embedding.
      final vector = await AiService.instance.embedProduct(
        text: text,
        imageBytes: _image?.bytes,
        audioBytes: _audio?.bytes,
      );

      // Membuat ID produk.
      final id = DateTime.now().microsecondsSinceEpoch;

      // Menyimpan ke Qdrant.
      QdrantDatabase.instance.insertProduct(
        id: id,
        name: name,
        category: category,
        description: description,
        price: price,
        imagePath: _image?.path,
        audioPath: _audio?.path,
        vector: vector,
      );

      if (!mounted) return;

      setState(() {
        // Preview 8 angka pertama.
        _vectorPreview = vector
            .take(8)
            .map((value) => value.toStringAsFixed(4))
            .join(', ');

        _nameController.clear();
        _categoryController.clear();
        _descriptionController.clear();
        _priceController.clear();

        _image = null;
        _audio = null;
      });

      _showMessage('Product successfully embedded!');
    } catch (e) {
      _showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Multimodal Product Embedding',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Combine text, image and audio into one vector.',
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Product Information',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // Nama produk.
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Product Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Product name is required.';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            // Kategori.
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Category is required.';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            // Deskripsi.
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Description is required.';
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            // Harga.
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Price',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (double.tryParse(value ?? '') == null) {
                  return 'Invalid price.';
                }

                return null;
              },
            ),

            const SizedBox(height: 24),

            const Text(
              'Multimodal Data',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // Image.
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickImage,
              icon: const Icon(Icons.image),
              label: const Text('Select Product Image'),
            ),

            if (_image != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Selected: ${_image!.fileName}',
                  style: const TextStyle(
                    color: Colors.green,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Audio.
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickAudio,
              icon: const Icon(Icons.audio_file),
              label: const Text('Select Product Audio'),
            ),

            if (_audio != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Selected: ${_audio!.fileName}',
                  style: const TextStyle(
                    color: Colors.green,
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Generate embedding.
            SizedBox(
              width: double.infinity,

              child: ElevatedButton.icon(
                onPressed: _saving ? null : _saveProduct,

                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),

                label: Text(
                  _saving
                      ? 'Generating Embedding...'
                      : 'Generate Vector & Save',
                ),

                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                  ),
                ),
              ),
            ),

            // Preview hasil embedding.
            if (_vectorPreview != null) ...[
              const SizedBox(height: 20),

              Card(
                color: Colors.green.shade50,

                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Embedding Completed!',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'Vector Dimension: ${AiService.instance.dimension}',
                      ),

                      const SizedBox(height: 8),

                      const Text('First 8 values:'),

                      const SizedBox(height: 5),

                      Text(
                        _vectorPreview!,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Vector saved to Qdrant successfully.',
                        style: TextStyle(
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}