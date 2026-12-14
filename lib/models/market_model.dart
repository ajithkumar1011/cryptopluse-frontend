enum MarketSortOption {
  marketCapDesc('Market Cap'),
  priceDesc('Price'),
  change24hDesc('24h Change'),
  volumeDesc('Volume'),
  rankAsc('Rank');

  final String label;
  const MarketSortOption(this.label);
}

enum MarketFilterOption {
  all('All'),
  gainers('Gainers'),
  losers('Losers'),
  topTen('Top 10');

  final String label;
  const MarketFilterOption(this.label);
}

class SearchCoinModel {
  final String id;
  final String name;
  final String symbol;
  final String? apiSymbol;
  final int? marketCapRank;
  final String? thumb;
  final String? large;

  const SearchCoinModel({
    required this.id,
    required this.name,
    required this.symbol,
    this.apiSymbol,
    this.marketCapRank,
    this.thumb,
    this.large,
  });

  factory SearchCoinModel.fromJson(Map<String, dynamic> json) {
    return SearchCoinModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Unknown',
      symbol: ((json['symbol'] as String?) ?? '').toUpperCase(),
      apiSymbol: json['apiSymbol'] as String?,
      marketCapRank: (json['marketCapRank'] as num?)?.toInt(),
      thumb: json['thumb'] as String?,
      large: json['large'] as String?,
    );
  }

  String? get bestImage => large ?? thumb;
}

class SearchResultModel {
  final String query;
  final int totalResults;
  final List<SearchCoinModel> coins;

  const SearchResultModel({
    required this.query,
    required this.totalResults,
    required this.coins,
  });

  factory SearchResultModel.fromJson(Map<String, dynamic> json) {
    final rawCoins = json['coins'] as List<dynamic>? ?? const [];
    return SearchResultModel(
      query: (json['query'] as String?) ?? '',
      totalResults: (json['totalResults'] as num?)?.toInt() ?? rawCoins.length,
      coins: rawCoins
          .whereType<Map<String, dynamic>>()
          .map(SearchCoinModel.fromJson)
          .toList(),
    );
  }
}

class BinanceTickerModel {
  final String symbol;
  final double? price;
  final double? priceChange;
  final double? priceChangePercent;
  final double? highPrice;
  final double? lowPrice;
  final double? volume;

  const BinanceTickerModel({
    required this.symbol,
    this.price,
    this.priceChange,
    this.priceChangePercent,
    this.highPrice,
    this.lowPrice,
    this.volume,
  });

  factory BinanceTickerModel.fromJson(Map<String, dynamic> json) {
    return BinanceTickerModel(
      symbol: (json['symbol'] as String?) ?? '',
      price: (json['price'] as num?)?.toDouble(),
      priceChange: (json['priceChange'] as num?)?.toDouble(),
      priceChangePercent: (json['priceChangePercent'] as num?)?.toDouble(),
      highPrice: (json['highPrice'] as num?)?.toDouble(),
      lowPrice: (json['lowPrice'] as num?)?.toDouble(),
      volume: (json['volume'] as num?)?.toDouble(),
    );
  }
}
