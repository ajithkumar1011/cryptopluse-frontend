double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

Map<String, double> _toDoubleMap(dynamic raw) {
  if (raw is! Map) return const {};
  final map = <String, double>{};
  raw.forEach((key, value) {
    final parsed = _toDouble(value);
    if (parsed != null) {
      map[key.toString()] = parsed;
    }
  });
  return map;
}

class GlobalMarketModel {
  final int activeCryptocurrencies;
  final int markets;
  final double? totalMarketCapUsd;
  final double? totalVolumeUsd;
  final double? bitcoinDominance;
  final double? ethereumDominance;
  final double? marketCapChangePercentage24hUsd;
  final Map<String, double> marketCapPercentage;
  final int? updatedAt;

  const GlobalMarketModel({
    required this.activeCryptocurrencies,
    required this.markets,
    this.totalMarketCapUsd,
    this.totalVolumeUsd,
    this.bitcoinDominance,
    this.ethereumDominance,
    this.marketCapChangePercentage24hUsd,
    this.marketCapPercentage = const {},
    this.updatedAt,
  });

  factory GlobalMarketModel.fromJson(Map<String, dynamic> json) {
    final totalMarketCapMap = _toDoubleMap(json['totalMarketCap']);
    final totalVolumeMap = _toDoubleMap(json['totalVolume']);
    final percentageMap = _toDoubleMap(json['marketCapPercentage']);

    return GlobalMarketModel(
      activeCryptocurrencies: (json['activeCryptocurrencies'] as num?)?.toInt() ?? 0,
      markets: (json['markets'] as num?)?.toInt() ?? 0,
      totalMarketCapUsd: _toDouble(json['totalMarketCapUsd']) ?? totalMarketCapMap['usd'],
      totalVolumeUsd: _toDouble(json['totalVolumeUsd']) ?? totalVolumeMap['usd'],
      bitcoinDominance: _toDouble(json['bitcoinDominance']) ?? percentageMap['btc'],
      ethereumDominance: _toDouble(json['ethereumDominance']) ?? percentageMap['eth'],
      marketCapChangePercentage24hUsd: _toDouble(json['marketCapChangePercentage24hUsd']),
      marketCapPercentage: percentageMap,
      updatedAt: (json['updatedAt'] as num?)?.toInt(),
    );
  }
}
