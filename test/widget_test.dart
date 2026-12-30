import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:check_bike/data/exercise_history.dart';
import 'package:check_bike/data/weight_page.dart';
import 'package:check_bike/screen/timer_screen.dart';
import 'package:check_bike/widget/weight_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget chart(LoadWeights load, {Future<void> Function(double)? save}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 264,
          child: SingleChildScrollView(
              child: WeightChart(loadLatest: load, save: save ?? (_) async {})),
        ),
      ),
    ),
  );
}

WeightPage page(int day, {int length = 7, LoadWeights? older}) {
  return WeightPage(
    List.generate(length,
        (i) => WeightRecord(DateTime(2026, 1, day + i), 60.0 + (i % 2) * 0.2)),
    loadOlder: older,
  );
}

Future<void> navigate(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

void main() {
  test('only complete, consistent sessions count, once per day for streaks',
      () {
    Map<String, dynamic> entry(int d, bool goal) => {
          'start_time': '2026년 1월 $d일 9시 1분',
          'end_time': '2026년 1월 $d일 9시 11분',
          'duration': '10분 15초',
          'is_goal_achieved': goal,
        };
    final history = ExerciseHistory.fromDocuments({
      'active': {'start_time': '2026년 1월 4일 13시 4분'},
      'broken': {...entry(3, true), 'end_time': '잘못된 시각'},
      'backwards': {...entry(3, true), 'end_time': '2026년 1월 3일 8시 51분'},
      'forgotten': {
        ...entry(3, true),
        'duration': '48시간 10분 15초',
        'end_time': '2026년 1월 5일 9시 11분'
      },
      'invalid': {...entry(3, true), 'duration': '0초'},
      'mismatch': {...entry(3, true), 'duration': '8시간 10분 15초'},
      'first': entry(1, true),
      'second': entry(2, true),
      'third': entry(2, false),
    }, now: DateTime(2026, 1, 3));
    expect(history.openIds, {'active'});
    expect(history.records.length, 3);
    expect(history.achieved, 2);
    expect(history.total, const Duration(minutes: 30, seconds: 45));
    expect(history.days[DateTime(2026, 1, 2)], isTrue);
    expect(history.days.length, 2);
    expect(history.streak, 2);
    expect(ExerciseHistory.fromDocuments({}).streak, 0);
  });

  test('seconds, padded dates and midnight crossing are preserved', () {
    final item = Exercise.completed('id', {
      'start_time': '2026년 01월 09일 23시 59분',
      'end_time': '2026년 1월 10일 0시 0분',
      'duration': '2초',
    });
    expect(item?.duration.inSeconds, 2);
    expect(formatDuration(const Duration(hours: 2, seconds: 5)), '2시간 00분 05초');
  });

  testWidgets('one bounded query per settled swipe in either direction',
      (tester) async {
    final requests = <int>[];
    Future<WeightPage> load(int n) async {
      requests.add(n);
      return page(15 - 7 * n,
          length: n == 2 ? 1 : 7, older: n == 2 ? null : () => load(n + 1));
    }

    await tester.pumpWidget(chart(() => load(0)));
    await tester.pumpAndSettle();
    expect(requests, [0]);
    expect(find.text('01/21'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(36, 0));
    await tester.pumpAndSettle();
    expect(requests, [0]);
    await tester.drag(find.byType(PageView), const Offset(210, 0));
    await tester.pumpAndSettle();
    expect(requests, [0, 1]);
    expect(find.text('01/08'), findsOneWidget);
    await navigate(tester, '이전 기록');
    expect(requests, [0, 1, 2]);
    expect(find.text('01/01'), findsOneWidget);
    await navigate(tester, '이전 기록');
    await navigate(tester, '최근 기록');
    await tester.drag(find.byType(PageView), const Offset(-210, 0),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('01/21'), findsOneWidget);
    await navigate(tester, '이전 기록');
    expect(requests, [0, 1, 2, 1, 0, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'duplicate requests suppressed and empty last page closes the boundary',
      (tester) async {
    int calls = 0;
    final response = Completer<WeightPage>();
    await tester.pumpWidget(chart(() async => page(1, older: () {
          calls++;
          return response.future;
        })));
    await tester.pumpAndSettle();
    for (final action in ['이전 기록', '최근 기록', '이전 기록']) {
      await tester.tap(find.byTooltip(action));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(calls, 1);
    response.complete(const WeightPage([]));
    await tester.pumpAndSettle();
    expect(find.text('01/07'), findsOneWidget);
    await navigate(tester, '이전 기록');
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('previous page can retry without reading recent data again',
      (tester) async {
    int latest = 0, attempts = 0;
    await tester.pumpWidget(chart(() async {
      latest++;
      return page(8, older: () async {
        if (++attempts == 1) throw StateError('network');
        return page(1);
      });
    }));
    await tester.pumpAndSettle();
    await navigate(tester, '이전 기록');
    await tester.tap(find.textContaining('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('01/01'), findsOneWidget);
    expect([latest, attempts], [1, 2]);
  });

  testWidgets('first weight validates, saves and reads only the newest page',
      (tester) async {
    double? result;
    int reads = 0;
    await tester.pumpWidget(chart(() async {
      reads++;
      return result == null
          ? const WeightPage([])
          : WeightPage([WeightRecord(DateTime(2026), result!)]);
    }, save: (kg) async {
      result = kg;
    }));
    await tester.pumpAndSettle();
    expect(find.text('첫 몸무게를 기록해 보세요.'), findsOneWidget);
    await tester.tap(find.text('기록하기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '-1');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "저장")).onPressed,
        isNull);
    await tester.enterText(find.byType(TextField), '61.8');
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(result, 61.8);
    expect(reads, 2);
    expect(find.text('61.8'), findsOneWidget);
  });

  testWidgets('long timer requires a plausible duration', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: DurationReview(elapsed: Duration(hours: 55))));
    for (final invalid in ['', '0', '1440', '-2']) {
      await tester.enterText(find.byType(TextField), invalid);
      await tester.pump();
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
    }
    await tester.enterText(find.byType(TextField), '17');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
  });
}
