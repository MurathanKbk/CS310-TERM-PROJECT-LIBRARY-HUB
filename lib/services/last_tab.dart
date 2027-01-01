import 'local_cache.dart';

class LastTab {
  const LastTab(this.uid);
  final String uid;

  Future<int> load(int tabCount) async {
    try {
      final saved = await LocalCache.readUserData('tab.$uid');
      final index = saved?.data['index'];
      if (index is int && index >= 0 && index < tabCount) return index;
    } catch (_) {
      // The app can still open Home if preferences are unavailable.
    }
    return 0;
  }

  Future<void> save(int index) async {
    try {
      await LocalCache.saveUserData('tab.$uid', {'index': index});
    } catch (_) {
      // Navigation still works if the device cannot save the selection.
    }
  }
}
