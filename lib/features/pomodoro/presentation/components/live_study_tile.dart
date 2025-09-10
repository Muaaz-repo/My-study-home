import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LiveStudyTile extends StatefulWidget {
  final String uid;
  final bool showViewProfile; // <-- NEW FLAG

  const LiveStudyTile({
    super.key,
    required this.uid,
    this.showViewProfile = false, // default to false
  });

  @override
  State<LiveStudyTile> createState() => _LiveStudyTileState();
}

class _LiveStudyTileState extends State<LiveStudyTile> {
  late StreamSubscription<DocumentSnapshot> _liveSessionSub;
  Timer? _localTimer;
  int _liveDuration = 0; // live session time in seconds
  int _baseTodaySeconds = 0; // sum of previous sessions today
  String _name = "Loading...";
  bool _isStudying = false;

  @override
  void initState() {
    super.initState();
    _fetchName();
    _loadTodaySessions();
    _listenToLiveSession();
  }

  Future<void> _fetchName() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .get();

    setState(() {
      _name = doc.data()?['name'] ?? 'Unknown';
    });
  }

  Future<void> _loadTodaySessions() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .collection('sessions')
        .where(
          'startTime',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
        )
        .get();

    int total = 0;
    for (final doc in snapshot.docs) {
      final duration = doc.data()['duration'];
      if (duration is int) total += duration;
    }

    setState(() {
      _baseTodaySeconds = total;
    });
  }

  void _listenToLiveSession() {
    _liveSessionSub = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .collection('currentSession')
        .doc('live')
        .snapshots()
        .listen((doc) {
          final data = doc.data();
          if (doc.exists && data?['isRunning'] == true) {
            final startStr = data?['startTime'];
            final startTime = DateTime.tryParse(startStr ?? "");
            if (startTime != null) {
              _startLiveTimer(startTime);
              setState(() => _isStudying = true);
            }
          } else {
            // Add finished live session time to base
            final liveSeconds = _liveDuration;
            _stopLiveTimer();
            setState(() {
              _isStudying = false;
              _baseTodaySeconds += liveSeconds;
              _liveDuration = 0;
            });
          }
        });
  }

  void _startLiveTimer(DateTime startTime) {
    _stopLiveTimer(); // clear old timer

    _localTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      final elapsed = now.difference(startTime).inSeconds;
      setState(() {
        _liveDuration = elapsed;
      });
    });
  }

  void _stopLiveTimer() {
    _localTimer?.cancel();
    _localTimer = null;
    _liveDuration = 0;
  }

  @override
  void dispose() {
    _liveSessionSub.cancel();
    _stopLiveTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSecs = _baseTodaySeconds + (_isStudying ? _liveDuration : 0);
    final hours = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final mins = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _isStudying ? Colors.green[100] : Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(radius: 20),
          const SizedBox(height: 8),
          Text(_name, style: const TextStyle(fontSize: 12)),
          Text("$hours:$mins:$secs", style: const TextStyle(fontSize: 10)),
          if (_isStudying)
            const Text(
              "📚 Live",
              style: TextStyle(fontSize: 10, color: Colors.green),
            ),

          if (widget.showViewProfile)
            Text(
              "View Profile",
              style: TextStyle(fontSize: 10, color: Colors.blue),
            ),
        ],
      ),
    );
  }
}
