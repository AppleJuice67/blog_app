import 'package:blog_app/utils/story_blocks.dart';
import 'package:flutter_test/flutter_test.dart';

String paras(int n, {int length = 40}) =>
    List.generate(n, (i) => 'P$i ${'x' * length}.').join('\n\n');

List<PieceKind> kinds(List<StoryPiece> p) => [for (final x in p) x.kind];

void main() {
  test('markers are never shown as text', () {
    final blocks = parseStoryBlocks('One.\n[photo 2]\nTwo.\n\n[Photos]');
    expect(blocks.map((b) => b.text), ['One.', 'Two.']);
    expect(isPhotoMarker('[photo 3 side]'), isTrue);
    expect(isPhotoMarker('[photo] me'), isFalse);
  });

  test('no photos: text only', () {
    expect(kinds(planStory(paras(3), 0)), [
      PieceKind.text,
      PieceKind.text,
      PieceKind.text,
    ]);
  });

  test('one photo goes wide after the first paragraph', () {
    expect(kinds(planStory(paras(4), 1)), [
      PieceKind.text,
      PieceKind.wide,
      PieceKind.text,
      PieceKind.text,
      PieceKind.text,
    ]);
  });

  test('two photos: wide first, the second beside a later paragraph', () {
    final plan = planStory(paras(6, length: 200), 2);
    expect(plan[1], const StoryPiece.photos(PieceKind.wide, [0]));
    final side = plan.where((p) => p.kind == PieceKind.side).single;
    expect(side.photos, [1]);
    expect(side.block!.text, startsWith('P3'));
    // Every paragraph still appears exactly once.
    expect(plan.where((p) => p.block != null).length, 6);
  });

  test('three or more: wide first, then a mosaic of the rest mid-story', () {
    final plan = planStory(paras(6), 5);
    expect(plan[1].kind, PieceKind.wide);
    final mosaic = plan.where((p) => p.kind == PieceKind.mosaic).single;
    expect(mosaic.photos, [1, 2, 3, 4]);
    expect(plan.indexOf(mosaic), greaterThan(2));
  });

  test('short stories put photos at the end', () {
    expect(kinds(planStory('Just one.', 3)), [
      PieceKind.text,
      PieceKind.mosaic,
    ]);
  });

  test('markers place photos where the author wants', () {
    final plan = planStory(
      'Intro.\n\n[photo 3]\n\nMiddle.\n\n[photo 1 side]\nBeside me.\n\n[photos]\n\nEnd.',
      4,
    );
    expect(kinds(plan), [
      PieceKind.text,
      PieceKind.wide,
      PieceKind.text,
      PieceKind.side,
      PieceKind.mosaic,
      PieceKind.text,
    ]);
    expect(plan[1].photos, [2]);
    expect(plan[3].photos, [0]);
    expect(plan[3].block!.text, 'Beside me.');
    expect(plan[4].photos, [1, 3]);
  });

  test(
    'photos not placed by markers go at the end; bad numbers are ignored',
    () {
      final plan = planStory('A.\n\n[photo 9]\n\n[photo 2]\n\nB.', 3);
      expect(kinds(plan), [
        PieceKind.text,
        PieceKind.wide,
        PieceKind.text,
        PieceKind.mosaic,
      ]);
      expect(plan.last.photos, [0, 2]);
    },
  );

  test('removing a photo keeps every other line on the same picture', () {
    const text = 'A.\n[photo 1]\nB.\n[photo 2 side]\nC.\n[photo 3]\n[photos]';
    expect(
      remapPhotoMarkers(text, (n) => afterRemoving(n, 2)),
      'A.\n[photo 1]\nB.\nC.\n[photo 2]\n[photos]',
    );
  });

  test('making photo 3 the cover renumbers the lines to match', () {
    const text = '[photo 1]\nx\n[photo 3 side]\ny\n[photo 4]';
    expect(
      remapPhotoMarkers(text, (n) => afterMovingToFront(n, 3)),
      '[photo 2]\nx\n[photo 1 side]\ny\n[photo 4]',
    );
  });
}
