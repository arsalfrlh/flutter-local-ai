import 'package:ailocal/screens/home_page.dart';
import 'package:ailocal/services/ai_service.dart';
import 'package:ailocal/services/qdrant_database.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class StartupPage extends StatefulWidget {
  const StartupPage({super.key});

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  String _status = 'Preparing AI Model...';

  bool _loading = true;

  String? _error;

  @override
  void initState() {
    super.initState();

    _initialize();
  }

  Future<void> _initialize() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Memuat model embedding.
      await AiService.instance.initialize();

      if (!mounted) return;

      setState(() {
        _status = 'Preparing Qdrant Database...';
      });

      // Menentukan lokasi database.
      final appDir = await getApplicationSupportDirectory();

      final databasePath = p.join(
        appDir.path,
        'qdrant',
        'products',
      );

      // Membuka Qdrant.
      QdrantDatabase.instance.initialize(
        databasePath,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePage(),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.psychology_alt_rounded,
                size: 75,
                color: Colors.indigo,
              ),

              const SizedBox(height: 20),

              const Text(
                'Local AI Product Search',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(_status),

              const SizedBox(height: 20),

              if (_loading)
                const CircularProgressIndicator(),

              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _initialize,
                  child: const Text('Try Again'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}