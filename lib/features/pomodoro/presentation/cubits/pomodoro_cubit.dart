import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:my_study_home/features/pomodoro/presentation/cubits/pomodoro_state.dart';

class PomodoroCubit extends Cubit<PomodoroState> {
  PomodoroCubit() : super(PomodoroState.initial());

  Timer? _timer;
  DateTime? _startTime;

  void startTimer({int durationInSeconds = 1500}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _startTime = DateTime.now();

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('currentSession')
        .doc('live')
        .set({
          'isRunning': true,
          'startTime': _startTime!.toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

    emit(
      state.copyWith(
        isRunning: true,
        remaining: durationInSeconds,
        totalDuration: durationInSeconds,
      ),
    );

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }

      final now = DateTime.now();
      final elapsed = now.difference(_startTime!).inSeconds;
      final newRemaining = state.totalDuration - elapsed;

      final earnedCoins = (elapsed ~/ 60) * 2;

      if (newRemaining <= 0) {
        stopTimer(save: true);
      } else {
        emit(state.copyWith(remaining: newRemaining, earnedCoins: earnedCoins));
      }
    });
  }

  Future<int> stopTimer({bool save = false}) async {
    _timer?.cancel();
    _timer = null;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 0;

    final now = DateTime.now();
    final totalDuration = state.totalDuration;
    final remaining = state.remaining;

    if (totalDuration == null || remaining == null) return 0;

    final studySeconds = (state.totalDuration - state.remaining);
    final earnedCoins = (studySeconds > 0) ? (studySeconds ~/ 60) * 2 : 0;

    if (save) {
      if (_startTime == null) return 0;

      if (studySeconds > 60) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('sessions')
            .add({
              'startTime': Timestamp.fromDate(_startTime!),
              'endTime': Timestamp.fromDate(now),
              'duration': studySeconds,
              'earnedCoins': earnedCoins,
              'createdAt': FieldValue.serverTimestamp(),
            });
      }
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('currentSession')
        .doc('live')
        .delete();

    if (!isClosed) emit(PomodoroState.initial());

    return earnedCoins;
  }

  void resetTimer() => stopTimer(save: false);

  void startCustomTimer(int minutes) =>
      startTimer(durationInSeconds: minutes * 60);

  @override
  Future<void> close() {
    _timer?.cancel();
    _timer = null;
    return super.close();
  }
}
