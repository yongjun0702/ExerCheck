// Only the test doubles implement the FlutterFire interfaces. Production code
// uses the SDK's own queries and snapshots.
// ignore_for_file: subtype_of_sealed_class

import 'package:check_bike/data/user_records.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:check_bike/widget/weight_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

typedef Data = Map<String, dynamic>;

class _Db extends Fake implements FirebaseFirestore {
  final requests = <String>[];
  @override
  CollectionReference<Data> collection(String path) =>
      _Collection(path, requests);
}

class _Doc extends Fake implements DocumentReference<Data> {
  _Doc(this.path, this.log);
  @override
  final String path;
  final List<String> log;
  @override
  Future<void> set(Data data, [SetOptions? options]) async {
    expect(options?.merge, isTrue);
    expect(data['date'], isA<Timestamp>());
    expect(data.keys, unorderedEquals(['date', 'weight']));
    log.add("$path@${data['weight']}");
  }

  @override
  CollectionReference<Data> collection(String collectionPath) =>
      _Collection('$path/$collectionPath', log);
}

class _Collection extends Fake implements CollectionReference<Data> {
  _Collection(this.path, this.log);
  @override
  final String path;
  final List<String> log;
  @override
  DocumentReference<Data> doc([String? path]) =>
      _Doc('${this.path}/$path', log);
  @override
  Query<Data> orderBy(Object field, {bool descending = false}) {
    expect(field, 'date');
    expect(descending, isTrue);
    return _Query(path, log);
  }
}

class _Query extends Fake implements Query<Data> {
  _Query(this.path, this.log, {this.pageLimit, this.after});
  final String path;
  final List<String> log;
  final int? pageLimit;
  final DocumentSnapshot? after;
  @override
  Query<Data> limit(int limit) {
    return _Query(path, log, pageLimit: limit, after: after);
  }

  @override
  Query<Data> startAfterDocument(DocumentSnapshot documentSnapshot) {
    return _Query(path, log, pageLimit: pageLimit, after: documentSnapshot);
  }

  @override
  Future<QuerySnapshot<Data>> get([GetOptions? options]) async {
    expect(options?.source, Source.server);
    expect(pageLimit, 7);
    log.add('$path/${after?.id}');
    final first = after == null ? 0 : (after as _Weight).index + 1;
    return _Result([
      for (int i = first; i < first + pageLimit! && i < 24; i++) _Weight(i)
    ]);
  }
}

class _Weight extends Fake implements QueryDocumentSnapshot<Data> {
  _Weight(this.index);
  final int index;
  @override
  String get id => '2026-01-${(31 - index).toString().padLeft(2, '0')}';
  @override
  Data data() => {
        'date': Timestamp.fromDate(DateTime(2026, 1, 31 - index)),
        'weight': index.isEven ? 60 : 59.5,
      };
}

class _Result extends Fake implements QuerySnapshot<Data> {
  _Result(this.docs);
  @override
  final List<QueryDocumentSnapshot<Data>> docs;
  @override
  SnapshotMetadata get metadata => _Metadata();
}

class _Metadata extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => false;
}

void main() {
  testWidgets(
      'graph and list share one Firestore request per swipe over 24 records',
      (tester) async {
    final db = _Db();
    final records = UserRecords('example', db);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(
        home: WeightScreen(
      loadLatest: records.latestWeights,
      save: records.saveWeight,
      remove: records.deleteWeight,
    )));
    await tester.pumpAndSettle();
    const pages = [0, 1, 2, 3, 2, 1, 0];
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) {
        await tester.drag(find.byType(PageView),
            Offset(pages[i] > pages[i - 1] ? 226 : -226, 0));
        await tester.pumpAndSettle();
      }
      final page = pages[i];
      final cursor = page == 0 ? null : _Weight(page * 7 - 1).id;
      expect(db.requests.length, i + 1);
      expect(db.requests.last, 'weights/example/records/$cursor');
      expect(find.byType(ListTile), findsNWidgets(page == 3 ? 3 : 7));
      for (var j = 0; j < 24; j++) {
        final day = (31 - j).toString().padLeft(2, '0');
        final inside = j ~/ 7 == page ? findsOneWidget : findsNothing;
        expect(find.text('01/$day'), inside);
        expect(find.text('2026년 01월 $day일'), inside);
      }
      if (page == 3) {
        await tester.drag(find.byType(PageView), const Offset(226, 0));
        await tester.pumpAndSettle();
        expect(db.requests.length, i + 1);
      }
      expect(tester.takeException(), isNull);
    }
  });

  test('same-day saves merge into the signed-in account’s daily document',
      () async {
    final db = _Db();
    final records = UserRecords('example', db);
    final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await records.saveWeight(65.1);
    await records.saveWeight(65.3);
    expect(db.requests, [
      'weights/example/records/$day@65.1',
      'weights/example/records/$day@65.3'
    ]);
  });
  test(
      'authenticated Firestore paths, descending limit and last-document cursors',
      () async {
    final db = _Db();
    final records = UserRecords('example', db);
    expect(records.sessions.path, 'exercises/example/sessions');
    final latest = await records.latestWeights();
    expect(db.requests, ['weights/example/records/null']);
    expect(latest.records.first.date.day, 25);
    expect(latest.records.last.date.day, 31);
    final middle = await latest.loadOlder!();
    final previous = await middle.loadOlder!();
    final oldest = await previous.loadOlder!();
    expect(db.requests, [
      'weights/example/records/null',
      'weights/example/records/2026-01-25',
      'weights/example/records/2026-01-18',
      'weights/example/records/2026-01-11',
    ]);
    expect(oldest.loadOlder, isNull);
    expect(
        [oldest, previous, middle, latest]
            .expand((p) => p.records)
            .map((r) => r.date.day),
        List.generate(24, (i) => 8 + i));
  });
}
