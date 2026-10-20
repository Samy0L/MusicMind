import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'photo_chart.dart';
import 'photo_import_native.dart'
    if (dart.library.js_interop) 'photo_import_web.dart'
    as platform;

abstract class PhotoImporter {
  Future<PhotoScan?> pick({required bool camera});
  Future<PhotoScan?> recover();
  Future<void> retain(String id, Uint8List bytes);
  Future<Uint8List?> load(String id);
  Future<void> remove(String id);
}

final photoImporterProvider = Provider<PhotoImporter>(
  (ref) => platform.createPhotoImporter(),
);
