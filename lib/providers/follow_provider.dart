import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/follow_service.dart';

class FollowProvider extends ChangeNotifier{
  FollowProvider(this._service);

  final FollowService _service;
  Set<String> _ids = {};

  // HASAN AUTHU YAPINCA SURADAKI DEMO-USER'I DEGISTIRMEN GEREKECEK TODO
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'demo-user';

  bool isFollowing(String bookId) => _ids.contains(bookId);

  Future<void> load() async{
    try{
      _ids = await _service.fetchFollowedIds(_uid);
      notifyListeners();
    } catch(_){

    }
  }

  Future<bool> toggle(String bookId) async{
    try{
      if (isFollowing(bookId)){
        await _service.unfollow(_uid, bookId);
        _ids.remove(bookId);
      } else{
        await _service.follow(_uid, bookId);
        _ids.add(bookId);
      }
      notifyListeners();
      return true;
    } catch(_){
      return false;
    }
  }


}