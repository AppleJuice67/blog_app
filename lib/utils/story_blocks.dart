/// A story is plain text. It is read as blocks so the page can style it:
///  - a line starting with `## ` is a sub-heading,
///  - a run of lines starting with `> ` is a quote,
///  - anything else is a paragraph (paragraphs are split by blank lines).
/// A story with none of these markers is simply a list of paragraphs.
enum StoryBlockType { paragraph, heading, quote }

class StoryBlock {
  const StoryBlock(this.type, this.text);

  final StoryBlockType type;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is StoryBlock && other.type == type && other.text == text;

  @override
  int get hashCode => Object.hash(type, text);

  @override
  String toString() => 'StoryBlock($type, $text)';
}

List<StoryBlock> parseStoryBlocks(String content) {
  final blocks = <StoryBlock>[];
  final buffer = <String>[];
  StoryBlockType? current;

  void flush() {
    if (buffer.isEmpty) return;
    final text = buffer.join('\n').trim();
    if (text.isNotEmpty) blocks.add(StoryBlock(current!, text));
    buffer.clear();
    current = null;
  }

  for (final raw in content.replaceAll('\r\n', '\n').split('\n')) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
    } else if (line.startsWith('## ')) {
      flush();
      final text = line.substring(3).trim();
      if (text.isNotEmpty) blocks.add(StoryBlock(StoryBlockType.heading, text));
    } else if (line.startsWith('> ') || line == '>') {
      if (current != StoryBlockType.quote) flush();
      current = StoryBlockType.quote;
      buffer.add(line.length > 2 ? line.substring(2) : '');
    } else {
      if (current != StoryBlockType.paragraph) flush();
      current = StoryBlockType.paragraph;
      buffer.add(line);
    }
  }
  flush();
  return blocks;
}

/// Where photos go among the text blocks.
/// Returns the number of blocks to show before the photos; the rest come after.
///  - no photos: not used
///  - short stories (fewer than 3 blocks): photos go at the end
///  - otherwise: after the first paragraph for one photo, and after the middle
///    of the text for several
int photoSlot(List<StoryBlock> blocks, int photoCount) {
  if (photoCount <= 0 || blocks.length < 3) return blocks.length;
  if (photoCount == 1) {
    final firstParagraph = blocks.indexWhere(
      (b) => b.type == StoryBlockType.paragraph,
    );
    return firstParagraph < 0 ? blocks.length : firstParagraph + 1;
  }
  final mid = (blocks.length / 2).ceil();
  // Never leave a heading stranded at the bottom of the first part.
  var slot = mid;
  while (slot > 1 && blocks[slot - 1].type == StoryBlockType.heading) {
    slot--;
  }
  return slot;
}
