class ChartPoint {
  final int timestamp;
  final double value;

  const ChartPoint({
    required this.timestamp,
    required this.value,
  });

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(timestamp);
}

class ChartModel {
  final String coinId;
  final String vsCurrency;
  final int days;
  final List<ChartPoint> prices;
  final List<ChartPoint> marketCaps;
  final List<ChartPoint> totalVolumes;

  const ChartModel({
    required this.coinId,
    required this.vsCurrency,
    required this.days,
    required this.prices,
    this.marketCaps = const [],
    this.totalVolumes = const [],
  });

  factory ChartModel.fromJson(Map<String, dynamic> json) {
    List<ChartPoint> parseSeries(dynamic raw, String valueKey) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map((point) {
            final ts = (point['timestamp'] as num?)?.toInt();
            final val = (point[valueKey] as num?)?.toDouble();
            if (ts == null || val == null) return null;
            return ChartPoint(timestamp: ts, value: val);
          })
          .whereType<ChartPoint>()
          .toList();
    }

    return ChartModel(
      coinId: (json['coinId'] as String?) ?? '',
      vsCurrency: (json['vsCurrency'] as String?) ?? 'usd',
      days: (json['days'] as num?)?.toInt() ?? 7,
      prices: parseSeries(json['prices'], 'price'),
      marketCaps: parseSeries(json['marketCaps'], 'marketCap'),
      totalVolumes: parseSeries(json['totalVolumes'], 'volume'),
    );
  }

  bool get isEmpty => prices.isEmpty;

  double? get priceChangePercentage {
    if (prices.length < 2) return null;
    final first = prices.first.value;
    final last = prices.last.value;
    if (first == 0) return null;
    return ((last - first) / first) * 100;
  }
}
