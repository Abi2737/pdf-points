import 'dart:js_interop';

@JS('__pdfPointsPwa')
external _PdfPointsPwaBridge? get _bridge;

extension type _PdfPointsPwaBridge._(JSObject _) implements JSObject {
  external bool acquireWakeLock();
  external void releaseWakeLock();
  external bool downloadGpx(String filename, String xmlContent);
}

bool acquirePwaWakeLock() {
  try {
    return _bridge?.acquireWakeLock() ?? false;
  } catch (_) {
    return false;
  }
}

void releasePwaWakeLock() {
  try {
    _bridge?.releaseWakeLock();
  } catch (_) {}
}

bool downloadGpxInBrowser({
  required String filename,
  required String xmlContent,
}) {
  try {
    return _bridge?.downloadGpx(filename, xmlContent) ?? false;
  } catch (_) {
    return false;
  }
}
