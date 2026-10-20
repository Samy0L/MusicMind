import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'photo_chart.dart';
import 'photo_import.dart';

@JS('musicMindPhotos.recognize')
external JSPromise<JSString> _recognize(JSUint8Array bytes);
@JS('musicMindPhotos.retain')
external JSPromise<JSAny?> _retain(String id, JSUint8Array bytes);
@JS('musicMindPhotos.load')
external JSPromise<JSUint8Array?> _load(String id);
@JS('musicMindPhotos.remove')
external JSPromise<JSAny?> _remove(String id);

PhotoImporter createPhotoImporter() => WebPhotoImporter();

class WebPhotoImporter implements PhotoImporter {
  @override
  Future<PhotoScan?> pick({required bool camera}) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
    );
    if (file == null) return null;
    if (await file.length() > maxPhotoBytes) {
      throw const FormatException('Choose an image smaller than 12 MB.');
    }
    final bytes = await file.readAsBytes();
    final json =
        jsonDecode((await _recognize(bytes.toJS).toDart).toDart)
            as Map<String, dynamic>;
    final raw = json['text'] as String;
    if (raw.trim().isEmpty) {
      throw const FormatException(
        'No readable text found. Try a clear, straight photo of one song.',
      );
    }
    if (raw.length > 20000) {
      throw const FormatException(
        'Crop the photo to one song (20,000 characters maximum).',
      );
    }
    return PhotoScan(
      bytes: bytes,
      rawText: raw,
      engine: 'Tesseract.js 6 Latin OCR',
      words: [
        for (final word in json['words'] as List)
          PhotoWord.fromJson(word as Map<String, dynamic>),
      ],
    );
  }

  @override
  Future<PhotoScan?> recover() async => null;
  @override
  Future<void> retain(String id, Uint8List bytes) async {
    await _retain(id, bytes.toJS).toDart;
  }

  @override
  Future<Uint8List?> load(String id) async => (await _load(id).toDart)?.toDart;
  @override
  Future<void> remove(String id) async {
    await _remove(id).toDart;
  }
}
