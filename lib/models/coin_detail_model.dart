double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

Map<String, double> _toDoubleMap(dynamic raw) {
  if (raw is! Map) return const {};
  final result = <String, double>{};
  raw.forEach((key, value) {
    final parsed = _toDouble(value);
    if (parsed != null) {
      result[key.toString()] = parsed;
    }
  });
  return result;
}

class CoinDetailModel {
  final String id;
  final String symbol;
  final String name;
  final List<String> categories;
  final String description;
  final String? imageLarge;
  final String? imageSmall;
  final String? imageThumb;
  final int? marketCapRank;
  final String? genesisDate;
  final List<String> homepageLinks;
  final CoinMarketData marketData;
  final DateTime? lastUpdated;

  const CoinDetailModel({
    required this.id,
    required this.symbol,
    required this.name,
    this.categories = const [],
    this.description = '',
    this.imageLarge,
    this.imageSmall,
    this.imageThumb,
    this.marketCapRank,
    this.genesisDate,
    this.homepageLinks = const [],
    required this.marketData,
    this.lastUpdated,
  });

  factory CoinDetailModel.fromJson(Map<String, dynamic> json) {
    final image = json['image'] is Map<String, dynamic>
        ? json['image'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final links = json['links'] is Map<String, dynamic>
        ? json['links'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final marketDataJson = json['marketData'] is Map<String, dynamic>
        ? json['marketData'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final updatedRaw = json['lastUpdated'] as String?;

    return CoinDetailModel(
      id: (json['id'] as String?) ?? '',
      symbol: ((json['symbol'] as String?) ?? '').toUpperCase(),
      name: (json['name'] as String?) ?? 'Unknown',
      categories: (json['categories'] as List<dynamic>?)
              ?.whereType<String>()
              .where((c) => c.trim().isNotEmpty)
              .toList() ??
          const [],
      description: _stripHtml((json['description'] as String?) ?? ''),
      imageLarge: image['large'] as String?,
      imageSmall: image['small'] as String?,
      imageThumb: image['thumb'] as String?,
      marketCapRank: (json['marketCapRank'] as num?)?.toInt(),
      genesisDate: json['genesisDate'] as String?,
      homepageLinks: (links['homepage'] as List<dynamic>?)
              ?.whereType<String>()
              .where((u) => u.trim().isNotEmpty)
              .toList() ??
          const [],
      marketData: CoinMarketData.fromJson(marketDataJson),
      lastUpdated: updatedRaw != null ? DateTime.tryParse(updatedRaw) : null,
    );
  }

  String? get bestImage => imageLarge ?? imageSmall ?? imageThumb;

  static String _stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .trim();
  }
}

class CoinMarketData {
  final Map<String, double> currentPrice;
  final Map<String, double> marketCap;
  final Map<String, double> fullyDilutedValuation;
  final Map<String, double> totalVolume;
  final Map<String, double> high24h;
  final Map<String, double> low24h;
  final double? priceChange24h;
  final double? priceChangePercentage24h;
  final double? priceChangePercentage7d;
  final double? priceChangePercentage30d;
  final double? priceChangePercentage1y;
  final double? circulatingSupply;
  final double? totalSupply;
  final double? maxSupply;
  final Map<String, double> ath;
  final Map<String, double> atl;
  final List<double> sparkline7d;

  const CoinMarketData({
    this.currentPrice = const {},
    this.marketCap = const {},
    this.fullyDilutedValuation = const {},
    this.totalVolume = const {},
    this.high24h = const {},
    this.low24h = const {},
    this.priceChange24h,
    this.priceChangePercentage24h,
    this.priceChangePercentage7d,
    this.priceChangePercentage30d,
    this.priceChangePercentage1y,
    this.circulatingSupply,
    this.totalSupply,
    this.maxSupply,
    this.ath = const {},
    this.atl = const {},
    this.sparkline7d = const [],
  });

  factory CoinMarketData.fromJson(Map<String, dynamic> json) {
    final rawSparkline = json['sparkline7d'] as List<dynamic>? ?? const [];
    return CoinMarketData(
      currentPrice: _toDoubleMap(json['currentPrice']),
      marketCap: _toDoubleMap(json['marketCap']),
      fullyDilutedValuation: _toDoubleMap(json['fullyDilutedValuation']),
      totalVolume: _toDoubleMap(json['totalVolume']),
      high24h: _toDoubleMap(json['high24h']),
      low24h: _toDoubleMap(json['low24h']),
      priceChange24h: _toDouble(json['priceChange24h']),
      priceChangePercentage24h: _toDouble(json['priceChangePercentage24h']),
      priceChangePercentage7d: _toDouble(json['priceChangePercentage7d']),
      priceChangePercentage30d: _toDouble(json['priceChangePercentage30d']),
      priceChangePercentage1y: _toDouble(json['priceChangePercentage1y']),
      circulatingSupply: _toDouble(json['circulatingSupply']),
      totalSupply: _toDouble(json['totalSupply']),
      maxSupply: _toDouble(json['maxSupply']),
      ath: _toDoubleMap(json['ath']),
      atl: _toDoubleMap(json['atl']),
      sparkline7d: rawSparkline.map(_toDouble).whereType<double>().toList(),
    );
  }

  double? get usdPrice => currentPrice['usd'];
  double? get usdMarketCap => marketCap['usd'];
  double? get usdFdv => fullyDilutedValuation['usd'];
  double? get usdVolume => totalVolume['usd'];
  double? get usdHigh24h => high24h['usd'];
  double? get usdLow24h => low24h['usd'];
  double? get usdAth => ath['usd'];
  double? get usdAtl => atl['usd'];
}
