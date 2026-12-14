double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final cleaned = value.replaceAll(RegExp(r'[^0-9.\-]'), '');
    return double.tryParse(cleaned);
  }
  return null;
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

class CoinModel {
  final String id;
  final String symbol;
  final String name;
  final String? image;
  final double? currentPrice;
  final double? marketCap;
  final int? marketCapRank;
  final double? totalVolume;
  final double? high24h;
  final double? low24h;
  final double? priceChange24h;
  final double? priceChangePercentage24h;
  final double? priceChangePercentage1h;
  final double? priceChangePercentage7d;
  final double? circulatingSupply;
  final double? totalSupply;
  final double? maxSupply;
  final double? ath;
  final double? atl;
  final DateTime? lastUpdated;

  const CoinModel({
    required this.id,
    required this.symbol,
    required this.name,
    this.image,
    this.currentPrice,
    this.marketCap,
    this.marketCapRank,
    this.totalVolume,
    this.high24h,
    this.low24h,
    this.priceChange24h,
    this.priceChangePercentage24h,
    this.priceChangePercentage1h,
    this.priceChangePercentage7d,
    this.circulatingSupply,
    this.totalSupply,
    this.maxSupply,
    this.ath,
    this.atl,
    this.lastUpdated,
  });

  factory CoinModel.fromJson(Map<String, dynamic> json) {
    final updatedRaw = json['last_updated'] as String?;
    return CoinModel(
      id: (json['id'] as String?) ?? '',
      symbol: ((json['symbol'] as String?) ?? '').toUpperCase(),
      name: (json['name'] as String?) ?? 'Unknown',
      image: json['image'] as String?,
      currentPrice: _toDouble(json['current_price']),
      marketCap: _toDouble(json['market_cap']),
      marketCapRank: _toInt(json['market_cap_rank']),
      totalVolume: _toDouble(json['total_volume']),
      high24h: _toDouble(json['high_24h']),
      low24h: _toDouble(json['low_24h']),
      priceChange24h: _toDouble(json['price_change_24h']),
      priceChangePercentage24h: _toDouble(json['price_change_percentage_24h']),
      priceChangePercentage1h: _toDouble(json['price_change_percentage_1h_in_currency']),
      priceChangePercentage7d: _toDouble(json['price_change_percentage_7d_in_currency']),
      circulatingSupply: _toDouble(json['circulating_supply']),
      totalSupply: _toDouble(json['total_supply']),
      maxSupply: _toDouble(json['max_supply']),
      ath: _toDouble(json['ath']),
      atl: _toDouble(json['atl']),
      lastUpdated: updatedRaw != null ? DateTime.tryParse(updatedRaw) : null,
    );
  }

  bool get isPositive24h => (priceChangePercentage24h ?? 0) >= 0;
}
