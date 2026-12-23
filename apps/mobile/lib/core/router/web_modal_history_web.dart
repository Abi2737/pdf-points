import 'dart:js_interop';

@JS('__pdfPointsPwa')
external _PdfPointsModalHistoryBridge? get _bridge;

extension type _PdfPointsModalHistoryBridge._(JSObject _) implements JSObject {
  external void setModalBackHandler(JSFunction? cb);
  external int pushModalHistory();
  external void popModalHistory(int token);
}

void setWebModalBackHandler(void Function(int token)? handler) {
  try {
    if (handler == null) {
      _bridge?.setModalBackHandler(null);
      return;
    }
    _bridge?.setModalBackHandler(((JSNumber token) {
      handler(token.toDartInt);
    }).toJS);
  } catch (_) {}
}

int pushWebModalHistory() {
  try {
    return _bridge?.pushModalHistory() ?? 0;
  } catch (_) {
    return 0;
  }
}

void popWebModalHistory(int token) {
  if (token <= 0) return;
  try {
    _bridge?.popModalHistory(token);
  } catch (_) {}
}
