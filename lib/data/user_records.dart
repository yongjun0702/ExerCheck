import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'exercise_history.dart';
import 'weight_page.dart';

/// Constructed only after Firebase Auth resolves the current account.
class UserRecords {
  UserRecords(this.uid, FirebaseFirestore db)
      : sessions = db.collection('exercises').doc(uid).collection('sessions'),
        _weights = db.collection('weights').doc(uid).collection('records');

  final String uid;
  final CollectionReference<Map<String, dynamic>> sessions;
  final CollectionReference<Map<String, dynamic>> _weights;

  Stream<ExerciseHistory> watchHistory() => sessions.snapshots().map(
        (snapshot) => ExerciseHistory.fromDocuments({
          for (final doc in snapshot.docs) doc.id: doc.data(),
        }),
      );

  Future<WeightPage> latestWeights() => _page(null);

  Future<WeightPage> _page(
      DocumentSnapshot<Map<String, dynamic>>? after) async {
    var query =
        _weights.orderBy('date', descending: true).limit(WeightPage.size);
    if (after != null) query = query.startAfterDocument(after);
    final result = await query.get(const GetOptions(source: Source.server));
    if (result.metadata.isFromCache) {
      // A partial offline cache cannot establish a reliable paging boundary.
      throw StateError('서버에 연결할 수 없습니다.');
    }
    final docs = result.docs;
    final records = docs.reversed.map((doc) {
      final data = doc.data();
      final date = (data['date'] as Timestamp).toDate();
      return WeightRecord(
          DateTime.tryParse(doc.id) ?? date, (data['weight'] as num).toDouble(),
          id: doc.id);
    }).toList();
    final cursor = docs.length == WeightPage.size ? docs.last : null;
    return WeightPage(records,
        loadOlder: cursor == null ? null : () => _page(cursor));
  }

  Future<void> deleteWeight(WeightRecord record) => _weights
      .doc(record.id ?? DateFormat('yyyy-MM-dd').format(record.date))
      .delete();

  Future<void> saveWeight(double kg) {
    final now = DateTime.now();
    return _weights.doc(DateFormat('yyyy-MM-dd').format(now)).set(
      {'date': Timestamp.fromDate(now), 'weight': kg},
      SetOptions(merge: true),
    );
  }
}
