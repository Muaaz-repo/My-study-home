import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CurrencyState {
  final int coins;
  CurrencyState(this.coins);
}

class CurrencyCubit extends Cubit<CurrencyState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String? uid = FirebaseAuth.instance.currentUser?.uid;
  Stream<DocumentSnapshot>? _userDocStream;

  CurrencyCubit() : super(CurrencyState(0)) {
    if (uid != null) {
      _userDocStream = _firestore.collection('users').doc(uid).snapshots();
      _userDocStream!.listen((snapshot) {
        if (snapshot.exists) {
          final data = snapshot.data() as Map<String, dynamic>;
          emit(CurrencyState(data['coins'] ?? 0));
        }
      });
    }
  }

  // Future<void> addCoins(int amount) async {
  //   if (uid == null) return;
  //   final docRef = _firestore.collection('users').doc(uid);

  //   await _firestore.runTransaction((transaction) async {
  //     final snapshot = await transaction.get(docRef);
  //     final data = snapshot.data();
  //     final currentCoins = data != null ? (data['coins'] ?? 0) : 0;
  //     transaction.update(docRef, {'coins': currentCoins + amount});
  //   });
  // }

  Future<void> subtractCoins(int amount) async {
    if (uid == null) return;
    final docRef = _firestore.collection('users').doc(uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      final data = snapshot.data();
      final currentCoins = data != null ? (data['coins'] ?? 0) : 0;
      if (currentCoins >= amount) {
        transaction.update(docRef, {'coins': currentCoins - amount});
      } else {
        throw Exception('Not enough coins');
      }
    });
  }
}
