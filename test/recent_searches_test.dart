import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/services/recent_searches.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('searches are restored, newest first', () async {
    await RecentSearches().add('dune');
    await RecentSearches().add('orwell');

    expect(await RecentSearches().load(), ['orwell', 'dune']);
  });

  test('duplicates and empty searches are not added', () async {
    final searches = RecentSearches();
    await searches.add('Dune');
    await searches.add('orwell');
    await searches.add(' dune ');
    await searches.add('   ');

    expect(await searches.load(), ['dune', 'orwell']);
  });

  test('only the last 5 searches are kept', () async {
    final searches = RecentSearches();
    for (var i = 1; i <= 6; i++) {
      await searches.add('book $i');
    }

    expect(
      await searches.load(),
      ['book 6', 'book 5', 'book 4', 'book 3', 'book 2'],
    );
  });
}