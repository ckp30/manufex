import 'dart:js_interop';

const _storageKey = 'manufex.auth.callback';

@JS('sessionStorage')
external _WebStorage get _sessionStorage;

@JS('location')
external _Location get _location;

@JS('history')
external _History get _history;

extension type _WebStorage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void removeItem(String key);
}

extension type _Location._(JSObject _) implements JSObject {
  external String get href;
}

extension type _History._(JSObject _) implements JSObject {
  external void replaceState(JSAny? data, String title, String url);
}

String? readStoredAuthCallback() => _sessionStorage.getItem(_storageKey);

void clearStoredAuthCallback() {
  _sessionStorage.removeItem(_storageKey);
}

void clearAuthParamsFromAddressBar() {
  final current = Uri.tryParse(_location.href);
  if (current == null) return;
  final cleaned = current.replace(query: '', fragment: '').toString();
  _history.replaceState(null, '', cleaned);
}
