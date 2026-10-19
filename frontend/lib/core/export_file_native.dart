import 'package:flutter/services.dart';
import 'chart_export.dart';

Future<String> saveChartFile(ChartExport file) async {
  final result = await const MethodChannel('ai.musicmind/export')
      .invokeMethod<bool>('save', {
        'filename': file.filename,
        'mime': file.mime,
        'content': file.content,
      });
  return result == true ? 'File saved' : 'Export cancelled';
}
