import 'dart:js_interop';

@JS('document')
external _Document get _document;

extension type _Document._(JSObject _) implements JSObject {
  external _Anchor createElement(String tagName);
}

extension type _Anchor._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

/// Downloads [url] (a file of this web site) under the name [fileName].
bool downloadUrl(String url, String fileName) {
  final anchor = _document.createElement('a')
    ..href = url
    ..download = fileName;
  anchor.click();
  return true;
}
