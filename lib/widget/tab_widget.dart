import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/color.dart';
import '../data/exercise_history.dart';
import '../data/user_records.dart';
import '../screen/calendar_screen.dart';
import '../screen/home_screen.dart';

class RootTab extends StatefulWidget {
  const RootTab({required this.records, super.key});
  final UserRecords records;

  @override
  State<RootTab> createState() => _RootTabState();
}

class _RootTabState extends State<RootTab> {
  int _index = 0;
  late Stream<ExerciseHistory> _history = widget.records.watchHistory();

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _initializeNotifications();
  }

  Future<void> _initializeNotifications() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    await FlutterLocalNotificationsPlugin().initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestSoundPermission: false,
          requestBadgePermission: false,
          requestAlertPermission: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<ExerciseHistory>(
        stream: _history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: TextButton(
              onPressed: () =>
                  setState(() => _history = widget.records.watchHistory()),
              child: const Text('운동 기록을 불러오지 못했어요. 다시 시도'),
            ));
          }
          final history = snapshot.data;
          if (history == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return IndexedStack(index: _index, children: [
            HomeScreen(records: widget.records, history: history),
            CalendarScreen(records: widget.records, history: history),
          ]);
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: CheckBikeColor.mainBlue,
        unselectedItemColor: CheckBikeColor.grey,
        backgroundColor: Colors.white,
        onTap: (index) => setState(() => _index = index),
        currentIndex: _index,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_filled, size: 30), label: '홈'),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_circle, size: 30), label: '기록'),
        ],
      ),
    );
  }
}
