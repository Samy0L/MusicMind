import 'dart:async';
import 'dart:js_interop';
import 'chart_export.dart';

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, _BlobOptions options);
}
extension type _BlobOptions._(JSObject _) implements JSObject {
  external factory _BlobOptions({String type});
}
@JS('URL.createObjectURL')
external String _createUrl(_Blob blob);
@JS('URL.revokeObjectURL')
external void _revokeUrl(String url);
@JS('document.createElement')
external _Anchor _anchor(String name);
@JS('document.body.appendChild')
external void _append(_Anchor anchor);
extension type _Anchor._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
  external void remove();
}

Future<String> saveChartFile(ChartExport file) async {
  final blob = _Blob(
    [file.content.toJS].toJS,
    _BlobOptions(type: '${file.mime};charset=utf-8'),
  );
  final url = _createUrl(blob);
  final anchor = _anchor('a');
  try {
    anchor.href = url;
    anchor.download = file.filename;
    _append(anchor);
    anchor.click();
  } finally {
    anchor.remove();
    Timer(const Duration(seconds: 30), () => _revokeUrl(url));
  }
  return 'Download requested. Check your browser downloads.';
}
