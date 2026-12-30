// ignore_for_file: subtype_of_sealed_class

import 'package:check_bike/data/exercise_history.dart';
import 'package:check_bike/data/user_records.dart';
import 'package:check_bike/main.dart' as app;
import 'package:check_bike/screen/timer_screen.dart';
import 'package:check_bike/screen/welcome_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Data = Map<String, dynamic>;

class _Snapshot extends Fake implements DocumentSnapshot<Data> {
  _Snapshot(this.value);
  final Data value;
  @override
  Data data() => value;
}

class _Session extends Fake implements DocumentReference<Data> {
  _Session(this.firestore);
  @override
  final _Database firestore;
  @override
  String get id => 'test-session';
  final value = <String, dynamic>{};
  @override
  Future<void> set(Data data, [SetOptions? options]) async =>
      value.addAll(data);
  @override
  Future<DocumentSnapshot<Data>> get([GetOptions? options]) async =>
      _Snapshot(value);
}

class _Database extends Fake implements FirebaseFirestore {
  late final session = _Session(this);
  @override
  Future<T> runTransaction<T>(TransactionHandler<T> transactionHandler,
          {Duration timeout = const Duration(seconds: 30),
          int maxAttempts = 5}) =>
      transactionHandler(_Transaction(session));
}

class _Transaction extends Fake implements Transaction {
  _Transaction(this.doc);
  final _Session doc;
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
      DocumentReference<T> reference) async {
    expect(reference, same(doc));
    return _Snapshot(doc.value) as DocumentSnapshot<T>;
  }

  @override
  Transaction update(DocumentReference reference, Data data) {
    expect(reference, same(doc));
    doc.value.addAll(data);
    return this;
  }
}

class _Sessions extends Fake implements CollectionReference<Data> {
  _Sessions(this._doc);
  final _Session _doc;
  @override
  DocumentReference<Data> doc([String? path]) {
    expect(path, anyOf(isNull, _doc.id));
    return _doc;
  }
}

class _Records extends Fake implements UserRecords {
  @override
  String get uid => 'fixture';
  @override
  final _Sessions sessions = _Sessions(_Database().session);
}

void main() {
  testWidgets('sign-in requires both consents, reading a policy is not consent',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: WelcomeScreen(signingIn: false, onSignIn: () => calls++)));
    Future<void> press(String text) async {
      final target = find.text(text);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(find.text('시작하기'), 150);
    await press('시작하기');
    for (final title in ['서비스 이용약관', '개인정보처리방침']) {
      await press(title);
      await press('확인');
    }
    await press('구글 계정으로 로그인');
    expect(calls, 0);
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    await press('구글 계정으로 로그인');
    expect(calls, 0);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await press('구글 계정으로 로그인');
    expect(calls, 1);
  });

  for (final seconds in [14399, 14400, 14401]) {
    testWidgets(
        'timer stops at $seconds seconds and reviews only at 4h or later',
        (tester) async {
      app.ratio = const Size(0.9, 0.9);
      final records = _Records();
      final doc = records.sessions._doc;
      final key = TimerPage.sessionKey(records.uid);
      SharedPreferences.setMockInitialValues({key: doc.id});
      final start = DateTime(2026, 12, 30, 21);
      final elapsed = Duration(seconds: seconds);
      doc.value.addAll({
        'started_at': Timestamp.fromDate(start),
        'start_time': exerciseTimeFormat.format(start),
        'goal_minutes': 30,
      });
      await tester.pumpWidget(MaterialApp(
          home: TimerPage(
        records: records,
        now: () => start.add(elapsed),
      )));
      await tester.pumpAndSettle();
      Future<void> stop() async {
        await tester.ensureVisible(find.text('운동 종료'));
        await tester.tap(find.text('운동 종료'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await stop();
      if (seconds < 14400) {
        expect(find.byType(DurationReview), findsNothing);
        expect(doc.value['duration'], '3시간 59분 59초');
        expect(doc.value['duration_reviewed'], isNull);
      } else {
        expect(find.byType(DurationReview), findsOneWidget);
        expect(doc.value['end_time'], isNull);
        await tester.tap(find.text('계속 운동'));
        await tester.pumpAndSettle();
        expect(doc.value['end_time'], isNull);
        await stop();
        await tester.enterText(find.byType(TextField), '241');
        await tester.pump();
        expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
            isNull);
        await tester.enterText(find.byType(TextField), '22');
        await tester.pump();
        await tester.tap(find.text('저장'));
        await tester.pumpAndSettle();
        expect(doc.value['end_time'],
            exerciseTimeFormat.format(start.add(const Duration(minutes: 22))));
        expect(doc.value['duration'], '22분 00초');
        expect(doc.value['duration_reviewed'], true);
        expect(doc.value['is_goal_achieved'], false);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'start, resume, review forgotten timer and save only the reviewed duration',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.ratio = const Size(0.9, 0.9);
    final records = _Records();
    final doc = records.sessions._doc;
    final key = TimerPage.sessionKey(records.uid);
    final prefs = await SharedPreferences.getInstance();
    Future<void> openTimer() async {
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => TimerPage(records: records))),
                      child: const Text('open'))))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    await openTimer();
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20분').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('운동 시작'));
    await tester.tap(find.text('운동 시작'));
    await tester.pumpAndSettle();
    expect(prefs.getString(key), doc.id);
    expect(doc.value['goal_minutes'], 20);
    expect(Exercise.completed(doc.id, doc.value), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    final start = DateTime.now().subtract(const Duration(hours: 25));
    doc.value.addAll({
      'started_at': Timestamp.fromDate(start),
      'start_time': exerciseTimeFormat.format(start)
    });
    await openTimer();
    await tester.ensureVisible(find.text('운동 종료'));
    await tester.tap(find.text('운동 종료'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(doc.value['end_time'], isNull);
    await tester.enterText(find.byType(TextField), '21');
    await tester.pump();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(prefs.getString(key), isNull);
    expect(doc.value['duration_reviewed'], isTrue);
    expect(doc.value['is_goal_achieved'], isTrue);
    expect(Exercise.completed(doc.id, doc.value)?.duration,
        const Duration(minutes: 21));
  });
}
