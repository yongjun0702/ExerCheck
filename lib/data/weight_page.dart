class WeightRecord {
  const WeightRecord(this.date, this.kg, {this.id});

  final DateTime date;
  final double kg;
  final String? id;
}

typedef LoadWeights = Future<WeightPage> Function();

class WeightPage {
  const WeightPage(this.records, {this.loadOlder});

  static const size = 7;

  /// Display order is oldest to newest within a page.
  final List<WeightRecord> records;

  /// Captures the last document of this query, including its ID for tied dates.
  final LoadWeights? loadOlder;
}
