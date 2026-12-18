import 'session_flag_stub.dart'
    if (dart.library.js_interop) 'session_flag_web.dart';

/// Whether the page address (the part after `#`) is the home page.
bool isHomeAddress(String fragment) =>
    fragment.isEmpty || fragment == '/' || fragment.startsWith('/?');

/// The opening animation plays only when a visitor lands on the home page,
/// and only once per browser session. A story link opened directly skips it.
bool shouldPlayIntro() {
  if (!isHomeAddress(Uri.base.fragment)) return false;
  return firstTimeThisSession('intro-played');
}
