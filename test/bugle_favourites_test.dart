import 'package:blog_app/widgets/bugle/bugle_favourites.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final posts = [
    {'id': 5, 'title': 'A'},
    {'id': 4, 'title': 'B'},
    {'id': 2, 'title': 'C'},
    {'id': 1, 'title': 'D'},
  ];

  test('ranks by hearts, keeps page order on ties, skips zero', () {
    final top = rankFavourites(posts, {5: 2, 4: 7, 2: 2, 1: 0});
    expect(top.map((e) => e.$1['id']), [4, 5, 2]);
    expect(top.map((e) => e.$2), [7, 2, 2]);
  });

  test('shows at most three and nothing without hearts', () {
    expect(rankFavourites(posts, {5: 1, 4: 1, 2: 1, 1: 1}), hasLength(3));
    expect(rankFavourites(posts, {}), isEmpty);
  });
}
