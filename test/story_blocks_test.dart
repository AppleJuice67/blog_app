import 'package:blog_app/utils/story_blocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plain text becomes paragraphs split by blank lines', () {
    final blocks = parseStoryBlocks('One.\n\nTwo\nline two.\n\n\nThree.');
    expect(blocks, [
      const StoryBlock(StoryBlockType.paragraph, 'One.'),
      const StoryBlock(StoryBlockType.paragraph, 'Two\nline two.'),
      const StoryBlock(StoryBlockType.paragraph, 'Three.'),
    ]);
  });

  test('## starts a heading and > starts a quote', () {
    final blocks = parseStoryBlocks(
      'Intro.\n## What changed\nBody text.\n\n> First line\n> second line\n\nEnd.',
    );
    expect(blocks.map((b) => b.type), [
      StoryBlockType.paragraph,
      StoryBlockType.heading,
      StoryBlockType.paragraph,
      StoryBlockType.quote,
      StoryBlockType.paragraph,
    ]);
    expect(blocks[1].text, 'What changed');
    expect(blocks[3].text, 'First line\nsecond line');
  });

  test('empty and whitespace-only content gives no blocks', () {
    expect(parseStoryBlocks(''), isEmpty);
    expect(parseStoryBlocks('  \n\n  '), isEmpty);
  });

  test('a lone ## or # without a space is plain text', () {
    final blocks = parseStoryBlocks('##\n\n#hashtag');
    expect(blocks.every((b) => b.type == StoryBlockType.paragraph), isTrue);
  });

  List<StoryBlock> paras(int n) => [
    for (var i = 0; i < n; i++) StoryBlock(StoryBlockType.paragraph, 'p$i'),
  ];

  test('photo slot: short stories put photos at the end', () {
    expect(photoSlot(paras(2), 1), 2);
    expect(photoSlot(paras(2), 4), 2);
  });

  test('photo slot: one photo after the first paragraph', () {
    expect(photoSlot(paras(5), 1), 1);
    final withHeading = [
      const StoryBlock(StoryBlockType.heading, 'H'),
      ...paras(3),
    ];
    expect(photoSlot(withHeading, 1), 2);
  });

  test('photo slot: several photos after the middle, never after a heading', () {
    expect(photoSlot(paras(6), 3), 3);
    final blocks = [
      ...paras(2),
      const StoryBlock(StoryBlockType.heading, 'H'),
      ...paras(3),
    ];
    // middle would be 3 (after the heading); it backs up to 2.
    expect(photoSlot(blocks, 3), 2);
  });
}
