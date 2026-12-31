import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/follow_service.dart';


enum FollowResult { saved, queued, failed }

class FollowProvider extends ChangeNotifier {
  FollowProvider(this._service, {String? Function()? currentUid})
      : _currentUid =
      currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid);

  final FollowService _service;
  final String? Function() _currentUid;

  Set<String> _ids = {};
  String? _loadedUid;
  final Set<String> _busy = {};

  bool isFollowing(String bookId) => _ids.contains(bookId);
  bool isBusy(String bookId) => _busy.contains(bookId);

  Future<void> load() async {
    final uid = _currentUid();
    if (uid != _loadedUid) {
      _loadedUid = uid;
      _ids = {};
      _busy.clear();
      notifyListeners();
    }
    if (uid == null) return;

    try {
      final ids = await _service.fetchFollowedIds(uid);
      if (uid != _currentUid()) return;
      _ids = ids;
      notifyListeners();
    } catch (_) {
    }
  }


  Future<FollowResult?> toggle(String bookId) async {
    final uid = _currentUid();
    if (uid == null) return FollowResult.failed;
    if (!_busy.add(bookId)) return null;
    final wasFollowing = isFollowing(bookId);
    notifyListeners();

    var result = FollowResult.saved;
    try {
      if (wasFollowing) {
        await _service.unfollow(uid, bookId);
      } else {
        await _service.follow(uid, bookId);
      }
    } on TimeoutException {
      result = FollowResult.queued;
    } catch (_) {
      result = FollowResult.failed;
    }

    if (uid != _currentUid()) return null;
    _busy.remove(bookId);
    if (result != FollowResult.failed) {
      _ids = wasFollowing
          ? _ids.difference({bookId})
          : {..._ids, bookId};
    }
    notifyListeners();
    return result;
  }
}