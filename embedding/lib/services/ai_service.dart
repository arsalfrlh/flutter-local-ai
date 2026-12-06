import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

class AiService {
  AiService._internal();
  static final instance = AiService._internal();

  EmbeddingModel? _embedder;
  bool _initialized = false;

  Future<void> initialize()async{
    if(_embedder != null && !_embedder!.isClosed){
      return;
    }

    if(!_initialized){
      await FlutterEdgeAi.initialize(
        embeddingBackends: [
          const LiteRtEmbeddingBackend()
        ]
      );
    }
    _initialized = true;

    try{
      // Mencoba membuka model yang sudah terpasang.
      _embedder = await FlutterEdgeAi.getActiveEmbedder(
        supportImage: true,
        supportAudio: true
      );
    }catch(_){
      // Jika belum tersedia, pasang model dari assets.
      await FlutterEdgeAi.installEmbedder().modelFromAsset(
        "assets/models/embeddinggemma-2-740m.litertlm",
        filename: "embeddinggemma-2-740m.litertlm"
      ).install();

      _embedder = await FlutterEdgeAi.getActiveEmbedder(
        supportImage: true,
        supportAudio: true
      );
    }

    if (_embedder!.dimension != 768) {
      throw Exception('Dimensi embedding model tidak sesuai.');
    }
  }

  Future<List<double>> embedProduct({required String text, Uint8List? imageBytes, Uint8List? audioBytes})async{
    if (_embedder == null || _embedder!.isClosed) {
      throw Exception('AI model belum siap.');
    }

    final input = EmbeddingInput(
      text: text,
      images: imageBytes != null
      ? [imageBytes]
      : [],
      audio: audioBytes
    );

    final vector = await _embedder!.embed(input, taskType: TaskType.retrievalDocument);
    return vector;
  }

  Future<List<double>> embedQuery(String text)async{
    if (_embedder == null || _embedder!.isClosed) {
      throw Exception('AI model belum siap.');
    }

    final vector = await _embedder!.embed(EmbeddingInput.text(text), taskType: TaskType.retrievalQuery);
    return vector;
  }

  int get dimension => _embedder?.dimension ?? 0;
}