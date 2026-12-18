/// A story can sit in up to two categories, for example Projects and Ideas.
/// They are stored together in the story's single `category` text, separated
/// by a comma ("Projects, Ideas"), so stories saved with one category before
/// keep working unchanged.
const int kMaxCategories = 2;

/// The separate category names inside the stored text.
List<String> splitCategories(String? raw) {
  if (raw == null) return const [];
  final seen = <String>[];
  for (final part in raw.split(',')) {
    final name = part.trim();
    if (name.isNotEmpty && !seen.contains(name)) seen.add(name);
  }
  return seen;
}

/// The text to store for [names]: at most [kMaxCategories], or null for none.
String? joinCategories(Iterable<String> names) {
  final list = names.take(kMaxCategories).toList();
  return list.isEmpty ? null : list.join(', ');
}

/// How a story's categories read on the page, e.g. "Projects · Ideas".
String? displayCategories(String? raw) {
  final list = splitCategories(raw);
  return list.isEmpty ? null : list.join(' · ');
}
