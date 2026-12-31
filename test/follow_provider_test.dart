import 'package:flutter_test/flutter_test.dart';
import 'package:library_hub/providers/follow_provider.dart';
import 'package:library_hub/services/follow_service.dart';

class _FakeFollow extends Fake implements FollowService {
  @override
  Future<Set<String>> fetchFollowedIds(String uid) async {
    if (uid == 'B') throw Exception('offline');
    return {'1042'};
  }
}

void main() {
  test('previous user list is cleared when the new load fails', () async {
    var uid = 'A';
    final provider = FollowProvider(_FakeFollow(), currentUid: () => uid);
    await provider.load();
    expect(provider.isFollowing('1042'), isTrue);

    uid = 'B';
    await provider.load();

    expect(provider.isFollowing('1042'), isFalse);
  });
}