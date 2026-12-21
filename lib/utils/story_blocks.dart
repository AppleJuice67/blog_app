/// A story is plain text. It is read as blocks so the page can style it:
///  - a line starting with `## ` is a sub-heading,
///  - a run of lines starting with `> ` is a quote,
///  - anything else is a paragraph (paragraphs are split by blank lines).
/// Photo markers such as `[photo 2]` are layout hints, never text, so they
/// are left out here; see [planStory].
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
    } else if (isPhotoMarker(line)) {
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

// ------------------------------------------------------------ Photo layout

/// `[photo 2]`, `[photo 2 side]` or `[photos]` on a line of its own.
final _photoMarker = RegExp(
  r'^\[\s*(?:photos|photo\s*(\d+)(\s+side)?)\s*\]$',
  caseSensitive: false,
);

bool isPhotoMarker(String line) => _photoMarker.hasMatch(line.trim());

/// Whether the author placed any photo by hand.
bool hasPhotoMarkers(String content) => content.split('\n').any(isPhotoMarker);

/// Photos (0-based) placed by a numbered `[photo N]` line.
Set<int> placedPhotos(String content) => {
  for (final line in content.split('\n'))
    if (_photoMarker.firstMatch(line.trim())?.group(1) case final n?)
      int.parse(n) - 1,
};

/// How a piece of the story is shown.
///  - [text]: a heading, quote or paragraph.
///  - [wide]: one photo, wider than the text.
///  - [side]: one photo next to a paragraph ([StoryPiece.block]).
///  - [mosaic]: several photos in one block.
enum PieceKind { text, wide, side, mosaic }

class StoryPiece {
  const StoryPiece.text(StoryBlock this.block)
    : kind = PieceKind.text,
      photos = const [];
  const StoryPiece.photos(this.kind, this.photos, {this.block});

  final PieceKind kind;

  /// Photo positions (0-based) in the story's photo list.
  final List<int> photos;
  final StoryBlock? block;

  @override
  bool operator ==(Object other) =>
      other is StoryPiece &&
      other.kind == kind &&
      other.block == block &&
      other.photos.length == photos.length &&
      Iterable.generate(
        photos.length,
      ).every((i) => other.photos[i] == photos[i]);

  @override
  int get hashCode => Object.hash(kind, block, Object.hashAll(photos));

  @override
  String toString() => 'StoryPiece($kind, $photos, $block)';
}

class _Marker {
  const _Marker({required this.index, required this.side});

  /// -1 for `[photos]`.
  final int index;
  final bool side;
}

StoryPiece _group(List<int> photos) => photos.length == 1
    ? StoryPiece.photos(PieceKind.wide, photos)
    : StoryPiece.photos(PieceKind.mosaic, photos);

/// Lays out a story's text and photos.
///
/// With no markers in the text, photos are placed for you:
///  - 1 photo: wide, after the first paragraph,
///  - 2 photos: the first wide, the second beside a later paragraph,
///  - 3 or more: the first wide, the rest as a mosaic mid-story.
///
/// With markers, the author decides: `[photo 2]` puts photo 2 there (wide),
/// `[photo 2 side]` puts it beside the next paragraph, and `[photos]` puts a
/// mosaic of every photo not placed by number. Photos left over go at the end.
///
/// Photos in [skip] are shown elsewhere by the caller (the Bugle's lead
/// photo), so they are left out of `[photos]` and of the leftovers.
List<StoryPiece> planStory(
  String content,
  int photoCount, {
  Set<int> skip = const {},
}) {
  final entries = <Object>[];
  final buffer = <String>[];
  void flush() {
    if (buffer.isEmpty) return;
    entries.addAll(parseStoryBlocks(buffer.join('\n')));
    buffer.clear();
  }

  for (final line in content.replaceAll('\r\n', '\n').split('\n')) {
    final match = _photoMarker.firstMatch(line.trim());
    if (match == null) {
      buffer.add(line);
      continue;
    }
    flush();
    final number = match.group(1);
    entries.add(
      _Marker(
        index: number == null ? -1 : int.parse(number) - 1,
        side: match.group(2) != null,
      ),
    );
  }
  flush();

  final blocks = entries.whereType<StoryBlock>().toList();
  if (photoCount <= 0) return [for (final b in blocks) StoryPiece.text(b)];
  if (!entries.any((e) => e is _Marker)) return _autoPlan(blocks, photoCount);
  return _markedPlan(entries, photoCount, skip);
}

List<StoryPiece> _markedPlan(
  List<Object> entries,
  int photoCount,
  Set<int> skip,
) {
  final markers = entries.whereType<_Marker>();
  final numbered = {
    for (final m in markers)
      if (m.index >= 0 && m.index < photoCount) m.index,
  };
  final rest = [
    for (var i = 0; i < photoCount; i++)
      if (!numbered.contains(i) && !skip.contains(i)) i,
  ];
  final pieces = <StoryPiece>[];
  final placed = <int>{};
  var restPlaced = false;

  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    if (e is StoryBlock) {
      pieces.add(StoryPiece.text(e));
      continue;
    }
    final m = e as _Marker;
    if (m.index < 0) {
      if (!restPlaced && rest.isNotEmpty) pieces.add(_group(rest));
      restPlaced = true;
      continue;
    }
    if (m.index >= photoCount || !placed.add(m.index)) continue;
    final next = i + 1 < entries.length ? entries[i + 1] : null;
    if (m.side && next is StoryBlock && next.type == StoryBlockType.paragraph) {
      pieces.add(StoryPiece.photos(PieceKind.side, [m.index], block: next));
      i++;
    } else {
      pieces.add(StoryPiece.photos(PieceKind.wide, [m.index]));
    }
  }
  if (!restPlaced && rest.isNotEmpty) pieces.add(_group(rest));
  return pieces;
}

List<StoryPiece> _autoPlan(List<StoryBlock> blocks, int photoCount) {
  final all = List.generate(photoCount, (i) => i);
  final firstParagraph = blocks.indexWhere(
    (b) => b.type == StoryBlockType.paragraph,
  );
  if (blocks.length < 3 || firstParagraph < 0) {
    return [for (final b in blocks) StoryPiece.text(b), _group(all)];
  }

  // Photos to add after the block at each index.
  final after = <int, StoryPiece>{
    firstParagraph: StoryPiece.photos(PieceKind.wide, [0]),
  };
  var sideAt = -1;
  StoryPiece? atEnd;

  if (photoCount == 2) {
    final candidates = [
      for (var i = firstParagraph + 2; i < blocks.length; i++)
        if (blocks[i].type == StoryBlockType.paragraph) i,
    ];
    if (candidates.isEmpty) {
      atEnd = StoryPiece.photos(PieceKind.wide, [1]);
    } else {
      final mid = blocks.length ~/ 2;
      sideAt = candidates.firstWhere(
        (i) => i >= mid && blocks[i].text.length >= 160,
        orElse: () => candidates.reduce(
          (a, b) => blocks[b].text.length > blocks[a].text.length ? b : a,
        ),
      );
    }
  } else if (photoCount > 2) {
    var slot = photoSlot(blocks, photoCount);
    if (slot <= firstParagraph + 1) slot = firstParagraph + 2;
    final mosaic = StoryPiece.photos(PieceKind.mosaic, all.sublist(1));
    if (slot >= blocks.length) {
      atEnd = mosaic;
    } else {
      after[slot - 1] = mosaic;
    }
  }

  return [
    for (var i = 0; i < blocks.length; i++) ...[
      if (i == sideAt)
        StoryPiece.photos(PieceKind.side, [1], block: blocks[i])
      else
        StoryPiece.text(blocks[i]),
      ?after[i],
    ],
    ?atEnd,
  ];
}

/// Rewrites `[photo N]` lines after photos are removed or reordered, so each
/// line still points at the same picture. [map] gets the old number (1-based)
/// and returns the new one, or null when that photo is gone (its line is
/// dropped). `[photos]` lines are left as they are.
String remapPhotoMarkers(String content, int? Function(int number) map) {
  final out = <String>[];
  for (final line in content.split('\n')) {
    final match = _photoMarker.firstMatch(line.trim());
    final number = match?.group(1);
    if (number == null) {
      out.add(line);
      continue;
    }
    final next = map(int.parse(number));
    if (next == null) continue;
    out.add('[photo $next${match!.group(2) != null ? ' side' : ''}]');
  }
  return out.join('\n');
}

/// New number for photo [number] after photo [removed] is taken out.
int? afterRemoving(int number, int removed) => number == removed
    ? null
    : number > removed
    ? number - 1
    : number;

/// New number for photo [number] after photo [moved] becomes the first one.
int afterMovingToFront(int number, int moved) => number == moved
    ? 1
    : number < moved
    ? number + 1
    : number;
