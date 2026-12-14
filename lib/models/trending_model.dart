double? _parseFlexibleDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(cleaned);
  }
  return null;
}

class TrendingCoinModel {
  final String id;
  final int? coinId;
  final String name;
  final String symbol;
  final int? marketCapRank;
  final String? thumb;
  final String? small;
  final String? large;
  final double? priceBtc;
  final double? priceUsd;
  final double? priceChangePercentage24h;

  const TrendingCoinModel({
    required this.id,
    this.coinId,
    required this.name,
    required this.symbol,
    this.marketCapRank,
    this.thumb,
    this.small,
    this.large,
    this.priceBtc,
    this.priceUsd,
    this.priceChangePercentage24h,
  });

  factory TrendingCoinModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final changeMap = data['price_change_percentage_24h'];
    double? change24h;
    if (changeMap is Map) {
      change24h = _parseFlexibleDouble(changeMap['usd']);
    }

    return TrendingCoinModel(
      id: (json['id'] as String?) ?? '',
      coinId: (json['coinId'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? 'Unknown',
      symbol: ((json['symbol'] as String?) ?? '').toUpperCase(),
      marketCapRank: (json['marketCapRank'] as num?)?.toInt(),
      thumb: json['thumb'] as String?,
      small: json['small'] as String?,
      large: json['large'] as String?,
      priceBtc: _parseFlexibleDouble(json['priceBtc']),
      priceUsd: _parseFlexibleDouble(data['price']),
      priceChangePercentage24h: change24h,
    );
  }

  String? get bestImage => large ?? small ?? thumb;
}
