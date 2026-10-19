import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicmind/core/chart_export.dart';
import 'package:musicmind/core/export_file_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ai.musicmind/export');
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  test('native export forwards exact text and reports cancellation', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
    expect(
      await saveChartFile(
        const ChartExport('song.txt', 'text/plain', 'Café [D]line\n'),
      ),
      'File saved',
    );
    expect(calls.single.method, 'save');
    expect(calls.single.arguments, {
      'filename': 'song.txt',
      'mime': 'text/plain',
      'content': 'Café [D]line\n',
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => false);
    expect(
      await saveChartFile(const ChartExport('song.txt', 'text/plain', 'C')),
      'Export cancelled',
    );
  });
  test('native file errors propagate for UI feedback', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async =>
              throw PlatformException(code: 'export', message: 'Write failed'),
        );
    await expectLater(
      saveChartFile(const ChartExport('song.txt', 'text/plain', 'C')),
      throwsA(isA<PlatformException>()),
    );
  });
}
