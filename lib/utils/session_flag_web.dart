import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// True the first time it is asked for [key] in this browser tab's session,
/// false afterwards, even across reloads of the page. A new tab or window
/// starts a new session. If the browser blocks storage, it answers false, so
/// nobody is shown an animation over and over.
bool firstTimeThisSession(String key) {
  try {
    final storage = globalContext['sessionStorage'] as JSObject;
    final name = 'rl-notes-$key'.toJS;
    final saved = storage.callMethod<JSAny?>('getItem'.toJS, name);
    if (saved != null) return false;
    storage.callMethod<JSAny?>('setItem'.toJS, name, '1'.toJS);
    return true;
  } catch (_) {
    return false;
  }
}
