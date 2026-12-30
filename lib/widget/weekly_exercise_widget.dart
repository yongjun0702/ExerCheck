import 'package:check_bike/config/color.dart';
import 'package:flutter/material.dart';

class ExerciseWidget extends StatelessWidget {
  const ExerciseWidget({required this.days, super.key});
  final Map<DateTime, bool> days;

  List<DateTime> getRecent7Days() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday % 7));
    return List.generate(7, (index) {
      return startOfWeek.add(Duration(days: index));
    });
  }

  String getWeekday(DateTime date) {
    // Korean weekday names
    final weekdayNames = ['일', '월', '화', '수', '목', '금', '토'];
    return weekdayNames[date.weekday % 7];
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final recent7Days = getRecent7Days();
    return LayoutBuilder(builder: (context, bounds) {
      final itemWidth = bounds.maxWidth / 7;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: recent7Days.map((date) {
            final isGoalAchieved =
                days[DateTime(date.year, date.month, date.day)] ?? false;
            final isToday = date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 20),
              width: itemWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Container(
                      width: itemWidth * 0.6,
                      height: itemWidth * 0.6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isGoalAchieved
                            ? CheckBikeColor.mainBlue
                            : Colors.transparent,
                        border: Border.all(color: CheckBikeColor.mainBlue),
                      ),
                      child: isGoalAchieved
                          ? const Center(
                              child: Icon(Icons.check, color: Colors.white))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    getWeekday(date),
                    style: TextStyle(
                      fontSize: isToday ? 18 : 15,
                      color: isToday
                          ? CheckBikeColor.mainBlue
                          : CheckBikeColor.subBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );
    });
  }
}
