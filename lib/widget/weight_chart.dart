import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/color.dart';
import '../data/weight_page.dart';

const _blue = Color(0xff608ef9);
const _paper = Color(0xfff3f4f6);
const _ink = Color(0xff5c5c5c);
final _day = DateFormat('yyyy년 MM월 dd일');
final _kg = NumberFormat('0.0##');

class WeightScreen extends StatelessWidget {
  const WeightScreen({
    required this.loadLatest,
    required this.save,
    required this.remove,
    this.back,
    super.key,
  });
  final VoidCallback? back;
  final LoadWeights loadLatest;
  final Future<void> Function(double) save;
  final Future<void> Function(WeightRecord) remove;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: back == null ? null : BackButton(onPressed: back),
          title: const Text('몸무게 변화 그래프',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        ),
        body: SafeArea(
            child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          child:
              WeightChart(loadLatest: loadLatest, save: save, remove: remove),
        )),
      );
}

class WeightChart extends StatefulWidget {
  const WeightChart(
      {required this.loadLatest, required this.save, this.remove, super.key});

  final LoadWeights loadLatest;
  final Future<void> Function(double) save;
  final Future<void> Function(WeightRecord)? remove;

  @override
  State<WeightChart> createState() => _WeightChartState();
}

class _WeightChartState extends State<WeightChart> {
  final _controller = PageController(keepPage: false);
  // Each entry holds just the cursor for the start of that page. Going back
  // runs the same bounded server query and discards later, possibly stale cursors.
  final _queries = <LoadWeights>[];
  WeightPage? _current;
  WeightRecord? _latest;
  double _change = 0;
  int _index = 0;
  int? _retry;
  bool _busy = false;
  bool _saving = false;
  bool _end = false;

  @override
  void initState() {
    super.initState();
    _queries.add(widget.loadLatest);
    _read(0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _read(int target) async {
    if (_busy || target < 0 || target >= _queries.length) return;
    setState(() {
      _busy = true;
      _retry = null;
    });
    try {
      final page = await _queries[target]();
      if (!mounted) return;
      if (page.records.isEmpty && target > _index) {
        // An exact multiple of the limit needs at most one empty end probe.
        _controller.jumpToPage(_index);
        setState(() => _end = true);
        return;
      }
      setState(() {
        _current = page;
        _index = target;
        _end = page.loadOlder == null;
        _queries.removeRange(target + 1, _queries.length);
        if (!_end) _queries.add(page.loadOlder!);
        if (target == 0) {
          _latest = page.records.lastOrNull;
          _change = _latest == null ? 0 : page.records.first.kg - _latest!.kg;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _retry = target);
        if (_controller.hasClients) _controller.jumpToPage(_index);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _move(int target) {
    if (_busy ||
        _saving ||
        !_controller.hasClients ||
        _controller.position.isScrollingNotifier.value) {
      return;
    }
    _controller.animateToPage(target,
        duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
  }

  Future<void> _write(Future<void> Function() action) async {
    if (_saving || _busy) return;
    setState(() => _saving = true);
    try {
      await action();
      if (!mounted) return;
      if (_controller.hasClients) _controller.jumpToPage(0);
      setState(() {
        _index = 0;
        _current = null;
        _latest = null;
        _end = false;
        _queries
          ..clear()
          ..add(widget.loadLatest);
      });
      await _read(0);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('몸무게 변경에 실패했어요. 다시 시도해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(WeightRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialog) => AlertDialog(
        title: const Text('몸무게 기록 삭제'),
        content: Text(
            '${_day.format(record.date)} ${_kg.format(record.kg)} kg 기록을 삭제할까요?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog), child: const Text('취소')),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('삭제')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _write(() => widget.remove!(record));
    }
  }

  Future<void> _record() async {
    double? number;
    final kg = await showDialog<double>(
      useRootNavigator: false,
      context: context,
      builder: (dialog) => StatefulBuilder(builder: (context, update) {
        return AlertDialog(
          title: const Text('오늘의 몸무게'),
          scrollable: true,
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(hintText: '0.0', suffixText: 'kg'),
              onChanged: (value) {
                final kg = double.tryParse(value.trim().replaceAll(',', '.'));
                update(() => number =
                    kg != null && kg.isFinite && kg > 0 && kg < 1000
                        ? kg
                        : null);
              },
            ),
            const SizedBox(height: 12),
            const Text('오늘 입력한 기록이 있으면 새 값으로 바뀝니다.',
                style: TextStyle(fontSize: 13, color: CheckBikeColor.grey3)),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('취소')),
            FilledButton(
              onPressed:
                  number == null ? null : () => Navigator.pop(dialog, number),
              child: const Text('저장'),
            ),
          ],
        );
      }),
    );
    if (kg == null || !mounted) return;
    await _write(() => widget.save(kg));
  }

  Widget _panel(Widget child) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final items = _current?.records ?? const <WeightRecord>[];
    final hasData = items.isNotEmpty;
    final locked = _busy || _saving;
    final date = DateFormat('yy.MM.dd');
    final today =
        _latest != null && DateUtils.isSameDay(_latest!.date, DateTime.now());
    final range = !hasData
        ? ''
        : items.length == 1
            ? date.format(items.first.date)
            : '${date.format(items.first.date)} – ${date.format(items.last.date)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _panel(Column(children: [
        if (hasData)
          Row(children: [
            IconButton(
                tooltip: '이전 기록',
                color: _blue,
                onPressed: locked || _end ? null : () => _move(_index + 1),
                icon: const Icon(Icons.chevron_left)),
            Expanded(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(range,
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)))),
            IconButton(
                tooltip: '최근 기록',
                color: _blue,
                onPressed:
                    locked || _index == 0 ? null : () => _move(_index - 1),
                icon: const Icon(Icons.chevron_right)),
          ]),
        SizedBox(
          height: 206,
          child: !hasData
              ? Center(
                  child: _busy
                      ? const CircularProgressIndicator()
                      : _retry != null
                          ? const SizedBox.shrink()
                          : const Text('첫 몸무게를 기록해 보세요.'))
              : ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: {
                        ...ScrollConfiguration.of(context).dragDevices,
                        PointerDeviceKind.mouse
                      }),
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: (event) {
                      // Wait for the swipe to settle. A canceled drag or building a
                      // neighboring widget must never trigger a database request.
                      if (event.depth == 0 &&
                          !locked &&
                          _controller.hasClients) {
                        final target = _controller.page!.round();
                        if (target != _index) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted &&
                                !_saving &&
                                target != _index &&
                                _controller.hasClients &&
                                _controller.page!.round() == target) {
                              _read(target);
                            }
                          });
                        }
                      }
                      return false;
                    },
                    child: PageView.builder(
                      controller: _controller,
                      reverse: true,
                      physics:
                          locked ? const NeverScrollableScrollPhysics() : null,
                      itemCount: _index + (_end ? 1 : 2),
                      itemBuilder: (_, i) => i == _index
                          ? _Plot(items)
                          : const Center(child: CircularProgressIndicator()),
                    ),
                  ),
                ),
        ),
        if (_retry != null)
          TextButton.icon(
              onPressed: locked
                  ? null
                  : () {
                      final target = _retry!;
                      if (target == _index) {
                        _read(target);
                      } else {
                        _move(target);
                      }
                    },
              icon: const Icon(Icons.refresh),
              label: const Text('불러오지 못했어요. 다시 시도')),
      ])),
      const SizedBox(height: 10),
      _panel(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                _metric('현재 몸무게', _latest?.kg, _ink),
                const SizedBox(height: 4),
                _metric(_change < 0 ? '최근 증가 무게' : '최근 감량 무게',
                    _latest == null ? null : _change.abs(), _blue),
              ])),
          const SizedBox(width: 6),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(72, 32),
                textStyle: const TextStyle(
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.bold,
                    fontSize: 18)),
            onPressed: locked ? null : _record,
            child: Text(_saving
                ? '저장 중'
                : today
                    ? '수정'
                    : '기록하기'),
          ),
        ]),
      )),
      if (hasData) ...[
        const SizedBox(height: 28),
        const Text('몸무게 입력 기록', style: TextStyle(fontSize: 12, color: _ink)),
        const SizedBox(height: 10),
        _panel(Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Column(children: [
            for (final item in items)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 20, right: 12),
                title: Text(_day.format(item.date),
                    style: const TextStyle(color: _ink, fontSize: 15)),
                subtitle: Text('${_kg.format(item.kg)} kg',
                    style: const TextStyle(
                        color: _blue,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                trailing: widget.remove == null
                    ? null
                    : IconButton(
                        tooltip: '${_day.format(item.date)} 삭제',
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: locked ? null : () => _delete(item),
                      ),
              ),
          ]),
        )),
      ],
    ]);
  }

  Widget _metric(String title, double? value, Color color) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(TextSpan(
            text: '$title: ',
            style: const TextStyle(fontSize: 16, color: _ink),
            children: [
              TextSpan(
                  text: value == null ? '—' : '${_kg.format(value)} kg',
                  style: TextStyle(
                      fontSize: 18, color: color, fontWeight: FontWeight.bold))
            ])),
      );
}

class _Plot extends StatelessWidget {
  const _Plot(this.records);

  final List<WeightRecord> records;

  @override
  Widget build(BuildContext context) {
    final values = records.map((r) => r.kg);
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final span = math.max(0.5, high - low);
    final mid = (high + low) / 2;
    final date = DateFormat('MM/dd');
    final kg = NumberFormat('0.0##');
    return LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth / records.length;
      final points = [
        for (int i = 0; i < records.length; i++)
          Offset((i + .5) * width, 77 - (records[i].kg - mid) / span * 82),
      ];
      double labelTop(int index) {
        final y = points[index].dy;
        final previous = index > 0 ? points[index - 1].dy : y;
        final next = index + 1 < points.length ? points[index + 1].dy : y;
        // Put valley labels below the line to keep the segments visible.
        return y > (previous + next) / 2 ? y + 8 : y - 28;
      }

      return Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _Trend(points))),
        for (int i = 0; i < records.length; i++)
          Positioned(
            left: width * i,
            width: width,
            top: labelTop(i),
            bottom: 21,
            child: Semantics(
              label:
                  '${DateFormat('yyyy년 M월 d일').format(records[i].date)} ${kg.format(records[i].kg)} kg',
              excludeSemantics: true,
              child: Column(children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ColoredBox(
                      color: Colors.white,
                      child: Text(kg.format(records[i].kg),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: _blue))),
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Transform.rotate(
                      angle: math.pi / 3,
                      child: Text(date.format(records[i].date),
                          style: const TextStyle(
                              fontSize: 12, color: CheckBikeColor.grey3))),
                ),
              ]),
            ),
          ),
      ]);
    });
  }
}

class _Trend extends CustomPainter {
  const _Trend(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = _blue
      ..strokeWidth = 2.25;
    final guide = Paint()..color = const Color(0xffe1e1e1);
    canvas.drawLine(
        Offset(points.first.dx, 149), Offset(points.last.dx, 149), guide);
    for (final p in points) {
      canvas.drawLine(Offset(p.dx, 6), Offset(p.dx, 149), guide);
    }
    for (int i = 1; i < points.length; i++) {
      canvas.drawLine(points[i - 1], points[i], line);
    }
    for (final point in points) {
      canvas.drawCircle(point, 4.5, line);
      canvas.drawCircle(point, 2.6, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_Trend oldDelegate) => oldDelegate.points != points;
}
