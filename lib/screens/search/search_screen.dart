import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/number_formatter.dart';
import '../../providers/coin_provider.dart';
import '../../providers/search_provider.dart';
import '../../widgets/coin_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/market_summary_card.dart';
import '../../widgets/search_bar_widget.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final searchProvider = context.read<SearchProvider>();
      searchProvider.loadRecentSearches();
      _controller.text = searchProvider.query;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectRecent(String term) {
    _controller.text = term;
    _controller.selection = TextSelection.fromPosition(TextPosition(offset: term.length));
    context.read<SearchProvider>().executeSearch(term, saveToHistory: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchProvider = context.watch<SearchProvider>();
    final coinProvider = context.watch<CoinProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Cryptocurrencies'),
        actions: [
          if (searchProvider.sourceLabel != null && searchProvider.query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: DataSourceBadge(
                  label: searchProvider.sourceLabel!,
                  isMock: searchProvider.isMock,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SearchBarWidget(
              controller: _controller,
              autofocus: true,
              onChanged: searchProvider.onQueryChanged,
              onSubmitted: (value) =>
                  searchProvider.executeSearch(value, saveToHistory: true),
              onClear: searchProvider.clearQuery,
            ),
          ),
          Expanded(
            child: _buildBody(context, theme, searchProvider, coinProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    SearchProvider searchProvider,
    CoinProvider coinProvider,
  ) {
    if (searchProvider.query.trim().isEmpty) {
      if (searchProvider.recentSearches.isEmpty) {
        return const EmptyStateWidget(
          icon: Icons.search_rounded,
          title: 'Search CryptoPulse',
          message: 'Enter a cryptocurrency name or ticker symbol such as Bitcoin, ETH, or SOL.',
        );
      }

      return ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent Searches', style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: searchProvider.clearHistory,
                child: const Text('Clear History'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: searchProvider.recentSearches.map((term) {
              return ActionChip(
                avatar: const Icon(Icons.history_rounded, size: 16),
                label: Text(term),
                onPressed: () => _selectRecent(term),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (searchProvider.isLoading) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: const [
          LoadingWidget(itemCount: 5, message: 'Searching coins...'),
        ],
      );
    }

    if (searchProvider.error != null) {
      return AppErrorWidget(
        message: searchProvider.error!,
        onRetry: () => searchProvider.executeSearch(searchProvider.query),
      );
    }

    if (searchProvider.results.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.search_off_rounded,
        title: 'No results found',
        message: 'No cryptocurrencies matched "${searchProvider.query}".',
        actionLabel: 'Clear Search',
        onAction: () {
          _controller.clear();
          searchProvider.clearQuery();
        },
      );
    }

    return ListView.separated(
      padding: AppSpacing.screenPadding,
      itemCount: searchProvider.results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = searchProvider.results[index];
        final cachedCoin = coinProvider.findCoinById(item.id);

        return Card(
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
            ),
            leading: CoinLogoAvatar(
              imageUrl: item.bestImage,
              symbol: item.symbol,
            ),
            title: Text(item.name, style: theme.textTheme.titleMedium),
            subtitle: Text(
              '${item.symbol} • ${NumberFormatter.formatRank(item.marketCapRank)}',
              style: AppTextStyles.caption.copyWith(
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            trailing: cachedCoin?.currentPrice != null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyFormatter.formatPrice(cachedCoin!.currentPrice),
                        style: AppTextStyles.priceMedium.copyWith(
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                      if (cachedCoin.priceChangePercentage24h != null)
                        PriceChangeBadge(
                          percentage: cachedCoin.priceChangePercentage24h,
                          compact: true,
                        ),
                    ],
                  )
                : const Icon(Icons.chevron_right_rounded),
            onTap: () {
              searchProvider.recordSearchSelection(item.name);
              Navigator.of(context).pushNamed(
                AppRoutes.coinDetails,
                arguments: CoinDetailsArgs(
                  coinId: item.id,
                  name: item.name,
                  symbol: item.symbol,
                  imageUrl: item.bestImage,
                  initialCoin: cachedCoin,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
