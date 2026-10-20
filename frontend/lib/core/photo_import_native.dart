import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'photo_chart.dart';
import 'photo_import.dart';

PhotoImporter createPhotoImporter() => NativePhotoImporter();

class NativePhotoImporter implements PhotoImporter {
  final picker = ImagePicker();
  void supported() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Photo import is available on Android and Web.');
    }
  }

  @override
  Future<PhotoScan?> pick({required bool camera}) async {
    supported();
    final file = await picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      requestFullMetadata: false,
    );
    return file == null ? null : scan(file);
  }

  @override
  Future<PhotoScan?> recover() async {
    if (!Platform.isAndroid) return null;
    final lost = await picker.retrieveLostData();
    if (lost.exception != null) throw lost.exception!;
    final files = lost.files;
    return files == null || files.isEmpty ? null : scan(files.first);
  }

  Future<PhotoScan> scan(XFile file) async {
    if (await file.length() > maxPhotoBytes) {
      throw const FormatException('Choose an image smaller than 12 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxPhotoBytes) {
      throw const FormatException('Choose an image smaller than 12 MB.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (descriptor.width * descriptor.height > 24000000) {
          throw const FormatException(
            'Image exceeds 24 megapixels. Crop or resize it first.',
          );
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer
          .processImage(InputImage.fromFilePath(file.path))
          .timeout(
            const Duration(seconds: 60),
            onTimeout: () => throw const FormatException(
              'Recognition timed out. Try a smaller photo.',
            ),
          );
      if (text.text.trim().isEmpty) {
        throw const FormatException(
          'No readable text found. Try a clear, straight photo of one song.',
        );
      }
      if (text.text.length > 20000) {
        throw const FormatException(
          'Crop the photo to one song (20,000 characters maximum).',
        );
      }
      return PhotoScan(
        bytes: bytes,
        rawText: text.text,
        engine: 'ML Kit Latin text recognition',
        words: [
          for (final block in text.blocks)
            for (final line in block.lines)
              for (final word in line.elements)
                PhotoWord(
                  word.text,
                  word.boundingBox.left,
                  word.boundingBox.top,
                  word.boundingBox.width,
                  word.boundingBox.height,
                ),
        ],
      );
    } finally {
      await recognizer.close();
    }
  }

  Future<File> photoFile(String id) async {
    if (!RegExp(r'^[a-zA-Z0-9-]{1,80}$').hasMatch(id)) {
      throw const FormatException('Invalid photo id.');
    }
    final root = await getApplicationSupportDirectory();
    return File('${root.path}/song_photos/$id.image');
  }

  @override
  Future<void> retain(String id, Uint8List bytes) async {
    if (bytes.length > maxPhotoBytes) {
      throw const FormatException('Photo exceeds 12 MB.');
    }
    final file = await photoFile(id);
    await file.parent.create(recursive: true);
    var total = 0;
    await for (final entry in file.parent.list()) {
      if (entry is File) total += await entry.length();
    }
    if (total + bytes.length > 100 * 1024 * 1024) {
      throw const FormatException(
        'Local photo storage is full (100 MB). Remove unused photo songs first.',
      );
    }
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  @override
  Future<Uint8List?> load(String id) async {
    final file = await photoFile(id);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> remove(String id) async {
    final file = await photoFile(id);
    if (await file.exists()) await file.delete();
  }
}
