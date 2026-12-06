import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class SelectedMedia{
  final Uint8List bytes;
  final String path;
  final String fileName;
  final String extension;

  SelectedMedia({required this.bytes, required this.path, required this.fileName, required this.extension});
}

class MediaService {
  static Future<SelectedMedia?> pickImage()async{
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'gif',
        'bmp'
      ],
    );

    if(file == null){
      return null;
    }
    final bytes = await file.readAsBytes();
    return _saveMedia(bytes, file.name);
  }

  static Future<SelectedMedia?> pickAudio()async{
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: [
        'wav',
        'mp3',
        'flac'
      ]
    );

    if(file == null){
      return null;
    }

    final bytes = await file.readAsBytes();
    return _saveMedia(bytes, file.name);
  }

  static Future<SelectedMedia> _saveMedia(Uint8List bytes, String originalName)async{
    final appDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(
      p.join(appDir.path, 'product_media'),
    );
    await mediaDir.create(recursive: true);
    final extension = p.extension(originalName);
    final fileName = '${DateTime.now().microsecondsSinceEpoch}$extension';
    final file = File(p.join(mediaDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return SelectedMedia(
      bytes: bytes,
      path: file.path,
      fileName: originalName,
      extension: extension
    );
  }
}