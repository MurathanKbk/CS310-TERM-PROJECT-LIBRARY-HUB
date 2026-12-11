import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/follow_service.dart';

class FollowProvider extends ChangeNotifier{
  FollowProvider(this._service);

  final FollowService _service;
  Set<String> _ids = {};

  // Signed-in user's id; null when nobody is logged in (set by Firebase Auth).
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  bool isFollowing(String bookId) => _ids.contains(bookId);

  Future<void> load() async{
    final uid = _uid;
    if (uid == null) {
      _ids = {};
      notifyListeners();
      return;
    }
    try{
      _ids = await _service.fetchFollowedIds(uid);
      notifyListeners();
    } catch(_){

    }
  }

  Future<bool> toggle(String bookId) async{
    final uid = _uid;
    if (uid == null) return false;
    try{
      if (isFollowing(bookId)){
        await _service.unfollow(uid, bookId);
        _ids.remove(bookId);
      } else{
        await _service.follow(uid, bookId);
        _ids.add(bookId);
      }
      notifyListeners();
      return true;
    } catch(_){
      return false;
    }
  }


}