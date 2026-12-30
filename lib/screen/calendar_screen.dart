import 'package:check_bike/config/color.dart';
import 'package:check_bike/main.dart';
import 'package:check_bike/screen/stats_screen.dart';
import 'package:check_bike/data/user_records.dart';
import 'package:check_bike/data/exercise_history.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen(
      {required this.records, required this.history, super.key});

  final UserRecords records;
  final ExerciseHistory history;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  Map<DateTime, bool> get _exerciseData => widget.history.days;
  late DateTime _focusedDay;
  DateTime _firstDay =
      DateTime.utc(DateTime.now().year, DateTime.now().month - 2, 1);
  DateTime _lastDay = DateTime.now();
  String _selectedRange = '3개월';

  final Map<String, Duration> _dateRanges = {
    '1개월': const Duration(days: 30),
    '3개월': const Duration(days: 90),
    '6개월': const Duration(days: 180),
    '1년': const Duration(days: 365),
  };

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
  }

  void _updateCalendarRange(String selectedRange) {
    setState(() {
      _selectedRange = selectedRange;
      final now = DateTime.now();
      _firstDay = DateTime(now.year, now.month, now.day)
          .subtract(_dateRanges[selectedRange]!);
      _lastDay = DateTime(now.year, now.month, now.day);
      _focusedDay = _lastDay;
    });
  }

  Widget _day(DateTime day, {bool today = false, bool disabled = false}) {
    final achieved = _exerciseData[DateTime(day.year, day.month, day.day)];
    return Container(
      decoration: today
          ? BoxDecoration(
              border: Border.all(color: CheckBikeColor.mainBlue),
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('${day.day}',
            style: TextStyle(
              color: disabled ? CheckBikeColor.grey2 : CheckBikeColor.grey3,
            )),
        SizedBox(
            height: 20,
            child: achieved == null
                ? null
                : Icon(
                    achieved ? Icons.check_circle : Icons.cancel,
                    size: 18,
                    color: achieved ? Colors.green : Colors.red,
                  )),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CheckBikeColor.background,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: ratio.height * 110),
              Row(
                children: [
                  Text(
                    "캘린더 범위 선택",
                    style: TextStyle(
                        fontSize: ratio.height * 20,
                        fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: ratio.width * 15),
                  DropdownButton<String>(
                    value: _selectedRange,
                    items: _dateRanges.keys.map((String key) {
                      return DropdownMenuItem<String>(
                        value: key,
                        child: Text(key),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      if (newValue != null) {
                        _updateCalendarRange(newValue);
                      }
                    },
                  ),
                ],
              ),
              SizedBox(height: ratio.height * 15),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(bottom: 10),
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
                child: TableCalendar(
                  locale: 'ko_KR',
                  firstDay: _firstDay,
                  lastDay: _lastDay,
                  focusedDay: _focusedDay,
                  rowHeight: 54,
                  calendarStyle: const CalendarStyle(outsideDaysVisible: false),
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (_, day, __) => _day(day),
                    todayBuilder: (_, day, __) => _day(day, today: true),
                    disabledBuilder: (_, day, __) => _day(day, disabled: true),
                  ),
                  headerStyle: HeaderStyle(
                    titleTextFormatter: (date, locale) =>
                        DateFormat('yyyy년 M월').format(date),
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    dowTextFormatter: (date, locale) =>
                        DateFormat.E(locale).format(date)[0],
                    weekendStyle: const TextStyle(
                        color: Colors.red, fontWeight: FontWeight.bold),
                    weekdayStyle: const TextStyle(
                        color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SizedBox(height: ratio.height * 20),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StatsScreen(
                          records: widget.records, history: widget.history),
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
            ],
          ),
        ),
      ),
    );
  }
}
