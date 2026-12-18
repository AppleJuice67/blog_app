/// Remembers, for as long as the app is running, which one-time things have
/// already happened. (The web version lasts for the browser tab's session.)
final Set<String> _seen = {};

/// True the first time it is asked for [key] in a session, false afterwards.
bool firstTimeThisSession(String key) => _seen.add(key);
