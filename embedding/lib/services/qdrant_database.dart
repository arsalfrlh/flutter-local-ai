import 'dart:convert';
import 'dart:io';

import 'package:ailocal/models/product.dart';
import 'package:qdrant_edge/qdrant_edge.dart';

class QdrantDatabase {
  QdrantDatabase._internal();
  static final instance = QdrantDatabase._internal();
  EdgeShard? _shard;

  void initialize(String databasePath){
    if(_shard != null){
      return;
    }
    final directory = Directory(databasePath);
    directory.createSync(recursive: true);
    _shard = EdgeShard.load(
      path: directory.path, 
      config: EdgeConfig(
        vectorData: {
          "": VectorDataConfig(
            size: 768,
            distance: Distance.cosine
          )
        })
    );
  }

  EdgeShard get _database{
    if(_shard == null){
      throw Exception("");
    }
    return _shard!;
  }

  void insertProduct({required int id, required String name, required String category, required String description, required double price, String? imagePath, String? audioPath, required List<double> vector}){
    if(vector.length != 768){
       throw Exception('Vector harus memiliki 768 dimensi.');
    }

    final payload = jsonEncode({
      'name': name,
      'category': category,
      'description': description,
      'price': price,
      'imagePath': imagePath,
      'audioPath': audioPath,
    });

    final operation = UpdateOperation.upsertPoints(
      points: [
        Point(
          id: NumIdPointId(id),
          vector: SingleVector(vector),
          payload: payload
        ),
      ]
    );

    try{
      _database.update(operation: operation);
    }finally{
      operation.dispose();
    }
  }

  List<Product> getProducts(){
    final response = _database.scroll(
      request: ScrollRequest(
        limit: 100,
        withPayload: BoolWithPayload(true)
      )
    );

    return response.records.map((record){
      final id = (record.id as NumIdPointId).value;
      final payload = jsonDecode(record.payload ?? "{}") as Map<String, dynamic>;
      return Product.fromPayload(id: id, payload: payload);
    }).toList();
  }

  List<Product> searchProducts({required List<double> queryVector, int limit = 10}){
    if (queryVector.length != 768) {
      throw Exception('Dimensi query tidak sesuai.');
    }

    final results = _database.search(request: SearchRequest(
      query: NearestQuery(
        vector: DenseNamedVector(queryVector), 
        using: null
      ),
      limit: limit,
      withPayload: BoolWithPayload(true)
    ));

    return results.map((result){
      final id = (result.id as NumIdPointId).value;
      final payload = jsonDecode(result.payload ?? "{}") as Map<String, dynamic>;
      return Product.fromPayload(id: id, payload: payload, score: result.score);
    }).toList();
  }

  // Menutup database dengan aman.
  void dispose() {
    if (_shard == null) return;

    try {
      _shard!.flush();
      _shard!.unload();
      _shard!.dispose();
    } finally {
      _shard = null;
    }
  }
}