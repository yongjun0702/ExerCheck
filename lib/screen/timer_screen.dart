import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/color.dart';
import '../data/exercise_history.dart';
import '../data/user_records.dart';
import '../main.dart';
import '../widget/custom_button_widget.dart';

class TimerPage extends StatefulWidget {
  final UserRecords records;
  final DateTime Function() now;
  const TimerPage({required this.records, this.now = DateTime.now, super.key});

  static String sessionKey(String uid) => 'running_exercise_$uid';

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  DateTime? _startTime;
  Timer? _timer;
  Duration _elapsedTime = Duration.zero;
  bool _isLoading = true;
  int _goalMinutes = 10;
  bool _goalSet = false;
  double _progress = 0.0;
  String? _exerciseId;
  bool _notificationSent = false;
  bool _restoreFailed = false;
  bool get _isRunning => _exerciseId != null;
  String get _key => TimerPage.sessionKey(widget.records.uid);
  final _local = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initializeTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initializeTimer() async {
    setState(() {
      _isLoading = true;
      _restoreFailed = false;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final id = prefs.getString(_key);
      if (id == null) return;
      final doc = await widget.records.sessions
          .doc(id)
          .get(const GetOptions(source: Source.server));
      if (!mounted) return;
      final data = doc.data();
      if (data == null || data['end_time'] != null) {
        await prefs.remove(_key);
        return;
      }
      final start = (data['started_at'] as Timestamp).toDate();
      final goal = data['goal_minutes'] as int;
      _exerciseId = id;
      _startTime = start;
      _goalMinutes = goal;
      _goalSet = true;
      _notificationSent = widget.now().difference(start).inMinutes >= goal;
      _startTicker();
    } catch (_) {
      _restoreFailed = true;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleStartExercise() async {
    if (_isLoading || _isRunning || !_goalSet) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final now = widget.now();
      final doc = widget.records.sessions.doc();
      // Store only the document ID locally. An interrupted start can then be
      // checked against the server before resuming or starting a second timer.
      if (!await prefs.setString(_key, doc.id)) throw StateError('저장 실패');
      await doc.set({
        'start_time': exerciseTimeFormat.format(now),
        'started_at': Timestamp.fromDate(now),
        'goal_minutes': _goalMinutes,
      });
      if (!mounted) return;
      _startTime = now;
      _exerciseId = doc.id;
      _startTicker();
    } catch (_) {
      if (mounted) {
        _restoreFailed = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('운동 시작 여부를 확인하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startTicker() {
    _timer?.cancel();
    void tick() {
      if (!mounted) return;
      final elapsed = widget.now().difference(_startTime!);
      setState(() {
        _elapsedTime = elapsed.isNegative ? Duration.zero : elapsed;
        _progress =
            (_elapsedTime.inSeconds / (_goalMinutes * 60)).clamp(0.0, 1.0);
      });
      if (!_notificationSent && _progress >= 1.0) {
        _notificationSent = true;
        if (!kIsWeb && _elapsedTime < reviewAfter) _sendNotification();
      }
    }

    tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _stopExercise() async {
    if (_isLoading || !_isRunning) return;
    final start = _startTime!;
    final elapsed = widget.now().difference(start);
    if (elapsed.inSeconds < 1) return;
    setState(() => _isLoading = true);
    try {
      final duration = elapsed < reviewAfter
          ? elapsed
          : await showDialog<Duration>(
              useRootNavigator: false,
              context: context,
              builder: (_) => DurationReview(elapsed: elapsed),
            );
      if (duration == null || !mounted) return;
      final doc = widget.records.sessions.doc(_exerciseId!);
      final prefs = await SharedPreferences.getInstance();
      final saved = await doc.firestore.runTransaction((tx) async {
        final data = (await tx.get(doc)).data();
        if (data == null || data['end_time'] != null) return false;
        tx.update(doc, {
          'end_time': exerciseTimeFormat.format(start.add(duration)),
          'duration': formatDuration(duration),
          'is_goal_achieved': duration.inMinutes >= _goalMinutes,
          if (elapsed >= reviewAfter) 'duration_reviewed': true,
        });
        return true;
      });
      _timer?.cancel();
      if (prefs.getString(_key) == doc.id) await prefs.remove(_key);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved ? '운동 기록을 저장했어요.' : '이미 종료되었거나 삭제된 기록입니다.'),
      ));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('운동을 저장하지 못했어요. 다시 종료해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendNotification() async {
    NotificationDetails details = const NotificationDetails(
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      android: AndroidNotificationDetails(
        "show_test",
        "show_test",
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await _local.show(
      0,
      "오늘도 목표를 달성했어요!",
      "목표를 달성해도 계속 진행할게요.",
      details,
      payload: "tyger://",
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CheckBikeColor.background,
      appBar: AppBar(
        title:
            const Text("운동 타이머", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: CheckBikeColor.background,
        scrolledUnderElevation: 0,
      ),
      body: _restoreFailed
          ? Center(
              child: TextButton(
              onPressed: _initializeTimer,
              child: const Text('진행 중인 운동 확인 다시 시도'),
            ))
          : SingleChildScrollView(
              child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28.0, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: ratio.height * 20),
                  _isRunning
                      ? Text(
                          "운동 기록이\n시작되었습니다!",
                          style: TextStyle(
                              fontSize: ratio.height * 30,
                              fontWeight: FontWeight.bold),
                        )
                      : Text(
                          "목표를 설정하고\n운동을 시작해보세요!",
                          style: TextStyle(
                              fontSize: ratio.height * 30,
                              fontWeight: FontWeight.bold),
                        ),
                  SizedBox(height: ratio.height * 20),
                  DropdownButton<int>(
                    value: _goalSet ? _goalMinutes : null,
                    items:
                        [1, 3, 5, 10, 15, 20, 30, 40, 50, 60].map((int value) {
                      return DropdownMenuItem<int>(
                        value: value,
                        child: Text("$value분"),
                      );
                    }).toList(),
                    onChanged: _isRunning || _isLoading
                        ? null
                        : (int? newValue) {
                            setState(() {
                              _goalMinutes = newValue!;
                              _goalSet = true;
                            });
                          },
                    hint: const Text("목표 설정"),
                  ),
                  SizedBox(height: ratio.height * 70),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              _isLoading
                                  ? SizedBox(
                                      width: ratio.width * 45,
                                      height: ratio.height * 45,
                                      child: const CircularProgressIndicator(
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  CheckBikeColor.mainBlue),
                                          strokeWidth: 5),
                                    )
                                  : FractionallySizedBox(
                                      widthFactor: .81,
                                      child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            formatDuration(_elapsedTime),
                                            style: TextStyle(
                                                fontSize: ratio.height * 30,
                                                color: CheckBikeColor.mainBlue,
                                                fontWeight: FontWeight.bold),
                                          ))),
                              SizedBox(height: ratio.height * 30),
                              SizedBox(
                                width: ratio.width * 270,
                                height: ratio.width * 270,
                                child: CircularProgressIndicator(
                                  value: _progress,
                                  backgroundColor: Colors.grey[300],
                                  color: CheckBikeColor.mainBlue,
                                  strokeWidth: 25,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: ratio.height * 90),
                          CustomButton(
                            width: 150,
                            height: 48,
                            text: _isRunning ? "운동 종료" : "운동 시작",
                            func: _goalSet && !_isLoading
                                ? (_isRunning
                                    ? _stopExercise
                                    : _handleStartExercise)
                                : null,
                            buttonCount: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )),
    );
  }
}

class DurationReview extends StatefulWidget {
  const DurationReview({required this.elapsed, super.key});
  final Duration elapsed;

  @override
  State<DurationReview> createState() => _DurationReviewState();
}

class _DurationReviewState extends State<DurationReview> {
  int? _minutes;

  @override
  Widget build(BuildContext context) {
    final maxMinutes = widget.elapsed.inMinutes.clamp(1, 1439);
    final valid = _minutes != null && _minutes! > 0 && _minutes! <= maxMinutes;
    return AlertDialog(
      title: const Text('운동 시간을 확인해 주세요'),
      content: SingleChildScrollView(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              '타이머가 ${formatDuration(widget.elapsed)} 동안 켜져 있었어요. 실제로 운동한 시간만 입력해 주세요.'),
          const SizedBox(height: 14),
          TextField(
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: '분',
              hintText: '1~$maxMinutes',
            ),
            onChanged: (value) =>
                setState(() => _minutes = int.tryParse(value.trim())),
          ),
        ],
      )),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('계속 운동')),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(context, Duration(minutes: _minutes!))
              : null,
          child: const Text('저장'),
        ),
      ],
    );
  }
}
