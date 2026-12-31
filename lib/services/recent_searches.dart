import 'local_cache.dart';


class RecentSearches {
  static const maxItems = 5;
  static const _key = 'recent_searches';

  Future<List<String>> load() async {
    final cached = await LocalCache.readUserData(_key);
    final items = cached?.data['items'];
    if (items is! List) return [];
    return items.whereType<String>().toList();
  }

  Future<List<String>> add(String query) async {
    final text = query.trim();
    final current = await load();
    if (text.isEmpty) return current;

    final updated = [
      text,
      ...current.where((s) => s.toLowerCase() != text.toLowerCase()),
    ].take(maxItems).toList();

    await LocalCache.saveUserData(_key, {'items': updated});
    return updated;
  }
}