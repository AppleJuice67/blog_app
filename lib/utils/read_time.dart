int readMinutes(String content) {
  final words = content
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .length;
  final minutes = (words / 200).ceil();
  return minutes < 1 ? 1 : minutes;
}
