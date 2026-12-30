import 'package:intl/intl.dart';

final exerciseTimeFormat = DateFormat('yyyy년 M월 d일 H시 m분');
const reviewAfter = Duration(hours: 4);

String formatDuration(Duration time) {
  String two(int n) => n.toString().padLeft(2, '0');
  final seconds = time.inSeconds.remainder(60);
  final minutes = time.inMinutes.remainder(60);
  if (time.inHours > 0) {
    return '${time.inHours}시간 ${two(minutes)}분 ${two(seconds)}초';
  }
  if (minutes > 0) return '$minutes분 ${two(seconds)}초';
  return '$seconds초';
}

class Exercise {
  Exercise(this.id, this.start, this.end, this.duration, this.achieved);

  final String id;
  final DateTime start;
  final DateTime end;
  final Duration duration;
  final bool achieved;

  static final _elapsed = RegExp(r'^(?:(\d+)시간\s*)?(?:(\d+)분\s*)?(?:(\d+)초)?$');

  static Exercise? completed(String id, Map<String, dynamic> data) {
    final start = data['start_time'];
    final end = data['end_time'];
    final elapsed = data['duration'];
    if (start is! String || end is! String || elapsed is! String) return null;
    final match = _elapsed.firstMatch(elapsed.trim());
    if (match == null) return null;
    final duration = Duration(
      hours: int.tryParse(match[1] ?? '') ?? 0,
      minutes: int.tryParse(match[2] ?? '') ?? 0,
      seconds: int.tryParse(match[3] ?? '') ?? 0,
    );
    if (duration <= Duration.zero || duration.inDays > 0) return null;
    try {
      final from = exerciseTimeFormat.parseStrict(start);
      final to = exerciseTimeFormat.parseStrict(end);
      // Time labels omit seconds, while duration includes them.
      if (to.isBefore(from) ||
          (to.difference(from) - duration).abs() >=
              const Duration(minutes: 1)) {
        return null;
      }
      return Exercise(id, from, to, duration, data['is_goal_achieved'] == true);
    } on FormatException {
      return null;
    }
  }
}

class ExerciseHistory {
  final List<Exercise> records = [];
  final Map<DateTime, bool> days = {};
  final Set<String> openIds = {};
  int achieved = 0;
  Duration total = Duration.zero;
  int streak = 0;

  ExerciseHistory.fromDocuments(Map<String, Map<String, dynamic>> docs,
      {DateTime? now}) {
    for (final entry in docs.entries) {
      if (entry.value['end_time'] == null &&
          entry.value['start_time'] is String) {
        openIds.add(entry.key);
      }
      final record = Exercise.completed(entry.key, entry.value);
      if (record == null) continue;
      records.add(record);
      total += record.duration;
      if (record.achieved) achieved++;
      final start = record.start;
      final day = DateTime(start.year, start.month, start.day);
      days[day] = record.achieved || days[day] == true;
    }
    records.sort((a, b) => b.end.compareTo(a.end));
    final today = now ?? DateTime.now();
    var date = DateTime(today.year, today.month, today.day);
    if (!days.containsKey(date)) {
      date = DateTime(date.year, date.month, date.day - 1);
    }
    while (days.containsKey(date)) {
      streak++;
      date = DateTime(date.year, date.month, date.day - 1);
    }
  }
}
