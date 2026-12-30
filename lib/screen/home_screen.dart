import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:check_bike/config/color.dart';
import 'package:check_bike/main.dart';
import 'package:check_bike/data/user_records.dart';
import 'package:check_bike/data/exercise_history.dart';
import 'package:check_bike/widget/weight_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:check_bike/screen/stats_screen.dart';
import 'package:check_bike/screen/timer_screen.dart';
import 'package:check_bike/widget/card_widget.dart';
import 'package:check_bike/widget/weekly_exercise_widget.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.records, required this.history, super.key});

  final UserRecords records;
  final ExerciseHistory history;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _localSession;

  bool get _isExerciseOngoing => widget.history.openIds.contains(_localSession);

  @override
  void initState() {
    super.initState();
    _checkOngoingExercise();
  }

  Future<void> _checkOngoingExercise() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _localSession =
        prefs.getString(TimerPage.sessionKey(widget.records.uid)));
  }

  void _navigateToTimerPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TimerPage(records: widget.records),
      ),
    ).then((_) => _checkOngoingExercise());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CheckBikeColor.background,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: CheckBikeColor.background,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            "ExerCheck",
            style: TextStyle(
              color: CheckBikeColor.darkgrey,
              fontSize: 23 * ratio.height,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: '로그아웃',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Container(
          color: CheckBikeColor.background,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Center(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: ratio.height * 35),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            SizedBox(
                              height: ratio.height * 100,
                              child: DefaultTextStyle(
                                style: TextStyle(
                                    fontFamily: "Pretendard",
                                    fontSize: ratio.height * 35,
                                    color: CheckBikeColor.mainBlue,
                                    fontWeight: FontWeight.bold),
                                child: AnimatedTextKit(
                                  repeatForever: true,
                                  pause: const Duration(milliseconds: 500),
                                  animatedTexts: [
                                    ColorizeAnimatedText(
                                      '오늘도 운동을\n시작해볼까요?',
                                      textStyle: TextStyle(
                                          fontSize: ratio.height * 35),
                                      colors: [
                                        CheckBikeColor.mainBlue,
                                        CheckBikeColor.subBlue2,
                                        CheckBikeColor.mainBlue
                                      ],
                                      speed: const Duration(milliseconds: 200),
                                    ),
                                  ],
                                  onTap: () {},
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: ratio.height * 45),
                        Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withAlpha(77),
                                  blurRadius: 8.0,
                                  spreadRadius: 0.0,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ExerciseWidget(days: widget.history.days)),
                        SizedBox(height: ratio.height * 15),
                        GestureDetector(
                          onTap: () {
                            _navigateToTimerPage();
                          },
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withAlpha(77),
                                  blurRadius: 8.0,
                                  spreadRadius: 0.0,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 20, horizontal: 20),
                              child: Row(
                                children: [
                                  Text(
                                    _isExerciseOngoing ? "운동 종료" : "운동 시작",
                                    style: TextStyle(
                                      fontSize: ratio.height * 20,
                                      fontWeight: FontWeight.bold,
                                      color: CheckBikeColor.mainBlue,
                                    ),
                                  ),
                                  const Spacer(),
                                  Image.asset("assets/img/navigation.png"),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: ratio.height * 15),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 6),
                            title: const Text('몸무게 변화 보기',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: CheckBikeColor.mainBlue,
                                    fontSize: 19)),
                            trailing: Image.asset("assets/img/navigation.png"),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => WeightScreen(
                                  loadLatest: widget.records.latestWeights,
                                  save: widget.records.saveWeight,
                                  remove: widget.records.deleteWeight,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: ratio.height * 35),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "자세한 운동 현황은?",
                        style: TextStyle(
                          fontSize: ratio.height * 20,
                          fontWeight: FontWeight.bold,
                          color: CheckBikeColor.darkgrey,
                        ),
                      ),
                      SizedBox(height: ratio.height * 10),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withAlpha(77),
                              blurRadius: 8.0,
                              spreadRadius: 0.0,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 20, horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const WidgetSpan(
                                      child: Icon(Icons.info_outlined,
                                          color: CheckBikeColor.mainBlue,
                                          size: 20),
                                    ),
                                    TextSpan(
                                        text: ' 운동 횟수\n',
                                        style: TextStyle(
                                            fontSize: ratio.height * 16,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.grey3)),
                                    WidgetSpan(
                                      child: SizedBox(
                                        height: ratio.height * 40,
                                      ),
                                    ),
                                    TextSpan(
                                        text: '운동을 총',
                                        style: TextStyle(
                                            fontSize: ratio.height * 20,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.grey3)),
                                    TextSpan(
                                        text:
                                            ' ${widget.history.records.length}번',
                                        style: TextStyle(
                                            fontSize: ratio.height * 20,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.mainBlue)),
                                    TextSpan(
                                        text: '\n목표를',
                                        style: TextStyle(
                                            fontSize: ratio.height * 20,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.grey3)),
                                    TextSpan(
                                        text: ' ${widget.history.achieved}번',
                                        style: TextStyle(
                                            fontSize: ratio.height * 20,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.mainBlue)),
                                    TextSpan(
                                        text: ' 달성했어요',
                                        style: TextStyle(
                                            fontSize: ratio.height * 20,
                                            fontWeight: FontWeight.bold,
                                            color: CheckBikeColor.grey3)),
                                  ],
                                ),
                              ),
                              _isExerciseOngoing
                                  ? Text(
                                      '\n현재 운동이 진행 중입니다!',
                                      style: TextStyle(
                                        fontSize: ratio.height * 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                      ),
                                    )
                                  : Container()
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: ratio.height * 15),
                      BuildCard(
                        title: '총 운동 시간',
                        value: formatDuration(widget.history.total),
                        content: '동안 했어요',
                      ),
                      SizedBox(height: ratio.height * 15),
                      BuildCard(
                        title: '연속 일수',
                        value: '${widget.history.streak}일',
                        content: '연속 운동중이에요',
                      ),
                      SizedBox(height: ratio.height * 15),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => StatsScreen(
                                  records: widget.records,
                                  history: widget.history),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withAlpha(77),
                                blurRadius: 8.0,
                                spreadRadius: 0.0,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 20, horizontal: 20),
                            child: Row(
                              children: [
                                Text(
                                  "기록 자세히 보기",
                                  style: TextStyle(
                                    fontSize: ratio.height * 20,
                                    fontWeight: FontWeight.bold,
                                    color: CheckBikeColor.mainBlue,
                                  ),
                                ),
                                const Spacer(),
                                Image.asset("assets/img/navigation.png"),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: ratio.height * 20)
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
