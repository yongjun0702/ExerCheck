import 'package:check_bike/config/color.dart';
import 'package:check_bike/data/user_records.dart';
import 'package:check_bike/data/exercise_history.dart';
import 'package:flutter/material.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({required this.records, required this.history, super.key});

  final UserRecords records;
  final ExerciseHistory history;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _sortOrder = '최신순'; // 초기 정렬 순서
  late final _records = widget.history.records.toList();
  final _deleting = <String>{};

  Widget _timestamp(String label, String value) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('$label: $value',
            style: const TextStyle(fontSize: 15, color: CheckBikeColor.grey3)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CheckBikeColor.background,
      appBar: AppBar(
        title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text("운동 기록 목록",
                style: TextStyle(fontWeight: FontWeight.bold))),
        backgroundColor: CheckBikeColor.background,
        scrolledUnderElevation: 0,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 5),
            child: DropdownButton<String>(
              value: _sortOrder,
              items: ['최신순', '오래된순'].map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value,
                      style: const TextStyle(color: CheckBikeColor.grey3)),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _sortOrder = newValue!;
                });
              },
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _records.isEmpty
          ? const Center(child: Text('기록이 없습니다.'))
          : Padding(
              padding: const EdgeInsets.only(top: 30),
              child: ListView.builder(
                itemCount: _records.length,
                itemBuilder: (context, index) {
                  final record = _records[_sortOrder == '최신순'
                      ? index
                      : _records.length - index - 1];
                  final startTime = exerciseTimeFormat.format(record.start);
                  final endTime = exerciseTimeFormat.format(record.end);
                  final duration = formatDuration(record.duration);
                  final isGoalAchieved = record.achieved;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 20),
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
                          )
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 20, horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("운동 기록 ${index + 1}",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: CheckBikeColor.grey3,
                                    )),
                                IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: _deleting.contains(record.id)
                                        ? null
                                        : () => _deleteRecord(record)),
                              ],
                            ),
                            _timestamp('시작 시간', startTime),
                            _timestamp('종료 시간', endTime),
                            const Divider(),
                            Text("운동 시간: $duration",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: CheckBikeColor.mainBlue,
                                )),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  isGoalAchieved
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  color: isGoalAchieved
                                      ? Colors.green
                                      : Colors.red,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  isGoalAchieved ? "달성 성공" : "달성 실패",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: isGoalAchieved
                                        ? Colors.green
                                        : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Future<void> _deleteRecord(Exercise record) async {
    final confirmed = await showDialog<bool>(
      useRootNavigator: false,
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('기록 삭제'),
        content: const Text('기록을 삭제하시겠습니까?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog), child: const Text('취소')),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('삭제')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting.add(record.id));
    try {
      await widget.records.sessions.doc(record.id).delete();
      if (mounted) setState(() => _records.remove(record));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('기록을 삭제하지 못했어요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(record.id));
    }
  }
}
