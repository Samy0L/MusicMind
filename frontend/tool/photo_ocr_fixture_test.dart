// Run after node tool/verify_photo_ocr.cjs; uses actual OCR geometry.
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/photo_chart.dart';
import 'package:musicmind/core/chart_transform.dart';

void main() {
  test('real OCR fixture geometry produces a transposable chart', () {
    final json =
        jsonDecode(
              File(
                '../.tooling/photo-ocr-validation/result.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final chart = photoWordsToChart([
      for (final word in json['words'] as List)
        PhotoWord.fromJson(word as Map<String, dynamic>),
    ]);
    expect(chart, contains('[C]Morning'));
    expect(chart, contains('[G/B]'));
    expect(chart, contains('Lumina vine peste noi'));
    final transposed = const ChartOptions(target: 'D').transform(chart);
    expect(transposed, contains('[D]Morning'));
    expect(transposed, contains('[A/C#]'));
    expect(transposed, contains('Lumina vine peste noi'));
  });
}
