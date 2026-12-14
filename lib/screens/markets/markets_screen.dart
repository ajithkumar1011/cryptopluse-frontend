import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/market_model.dart';
import '../../providers/coin_provider.dart';
import '../../widgets/coin_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_widget.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/market_summary_card.dart';
import '../../widgets/search_bar_widget.dart';

class MarketsScreen extends StatefulWidget {
  const MarketsScreen({super.key});

  @override
  State<MarketsScreen> createState() => _MarketsScreenState();
}

class _MarketsScreenState extends State<MarketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final threshold = _scrollController.position.maxScrollExtent - 220;
    if (_scrollController.position.pixels >= threshold) {
      final coinProvider = context.read<CoinProvider>();
      if (!coinProvider.hasActiveFilters) {
        coinProvider.loadMoreCoins();
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    setState(() => _isSearching = value.trim().isNotEmpty);

    _debounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      context.read<CoinProvider>().setMarketsSearchQuery(value);
      setState(() => _isSearching = false);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    context.read<CoinProvider>().setMarketsSearchQuery('');
    setState(() => _isSearching = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coinProvider = context.watch<CoinProvider>();
    final coins = coinProvider.filteredAndSortedCoins;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: [
          if (coinProvider.sourceLabel != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: DataSourceBadge(
                  label: coinProvider.sourceLabel!,
                  isMock: coinProvider.isMockData,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                SearchBarWidget(
                  controller: _searchController,
                  hintText: 'Filter markets by coin name or symbol',
                  onChanged: _onSearchChanged,
                  onClear: _clearSearch,
                ),
                if (_isSearching) ...[
                  const SizedBox(height: 6),
                  const LinearProgressIndicator(minHeight: 2),
                ],
                const SizedBox(height: 10),

                // Filter chips + Reset button
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ...MarketFilterOption.values.map((filter) {
                        final selected = coinProvider.filterOption == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(filter.label),
                            selected: selected,
                            onSelected: (_) => coinProvider.setFilterOption(filter),
                          ),
                        );
                      }),
                      if (coinProvider.hasActiveFilters)
                        ActionChip(
                          avatar: const Icon(Icons.restart_alt_rounded, size: 16),
                          label: const Text('Reset'),
                          onPressed: () {
                            _clearSearch();
                            coinProvider.resetFilters();
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Sort chips
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            'Sort:',
                            style: AppTextStyles.caption.copyWith(
                              color: theme.textTheme.bodyMedium?.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      ...MarketSortOption.values.map((sort) {
                        final selected = coinProvider.sortOption == sort;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(sort.label),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => coinProvider.setSortOption(sort),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () => coinProvider.fetchCoins(refresh: true),
              child: _buildBody(context, coinProvider, coins),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CoinProvider coinProvider,
    List<dynamic> coins,
  ) {
    if (coinProvider.isLoading && coinProvider.allCoins.isEmpty) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: const [LoadingWidget(itemCount: 8)],
      );
    }

    if (coinProvider.error != null && coinProvider.allCoins.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          AppErrorWidget(
            message: coinProvider.error!,
            onRetry: () => coinProvider.fetchCoins(refresh: true),
          ),
        ],
      );
    }

    if (coins.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          EmptyStateWidget(
            icon: Icons.filter_list_off_rounded,
            title: 'No matching coins',
            message: coinProvider.hasActiveFilters
                ? 'Try clearing your search query or resetting filters.'
                : 'No market data is available right now.',
            actionLabel: coinProvider.hasActiveFilters ? 'Reset Filters' : 'Refresh',
            onAction: () {
              if (coinProvider.hasActiveFilters) {
                _clearSearch();
                coinProvider.resetFilters();
              } else {
                coinProvider.fetchCoins(refresh: true);
              }
            },
          ),
        ],
      );
    }

    final showLoadMoreFooter = !coinProvider.hasActiveFilters &&
        (coinProvider.isLoadingMore || coinProvider.hasMore);

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      itemCount: coins.length + (showLoadMoreFooter ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= coins.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: coinProvider.isLoadingMore
                  ? const CircularProgressIndicator()
                  : OutlinedButton(
                      onPressed: coinProvider.loadMoreCoins,
                      child: const Text('Load More Coins'),
                    ),
            ),
          );
        }

        final coin = coins[index];
        return CoinCard(
          coin: coin,
          onTap: () => Navigator.of(context).pushNamed(
            AppRoutes.coinDetails,
            arguments: CoinDetailsArgs(
              coinId: coin.id,
              name: coin.name,
              symbol: coin.symbol,
              imageUrl: coin.image,
              initialCoin: coin,
            ),
          ),
        );
      },
    );
  }
}
