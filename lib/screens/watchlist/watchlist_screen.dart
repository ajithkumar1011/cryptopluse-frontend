import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/coin_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../widgets/coin_card.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/loading_widget.dart';

class WatchlistScreen extends StatelessWidget {
  final VoidCallback onNavigateToMarkets;

  const WatchlistScreen({
    super.key,
    required this.onNavigateToMarkets,
  });

  @override
  Widget build(BuildContext context) {
    final watchlistProvider = context.watch<WatchlistProvider>();
    final coinProvider = context.watch<CoinProvider>();
    final savedCoins = watchlistProvider.getWatchlistCoins(coinProvider.allCoins);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await coinProvider.fetchCoins(refresh: true);
          await watchlistProvider.syncWithMarketCoins(coinProvider.allCoins);
        },
        child: _buildBody(context, watchlistProvider, savedCoins),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WatchlistProvider watchlistProvider,
    List<dynamic> savedCoins,
  ) {
    if (watchlistProvider.isLoading && savedCoins.isEmpty) {
      return ListView(
        padding: AppSpacing.screenPadding,
        children: const [LoadingWidget(itemCount: 4)],
      );
    }

    if (watchlistProvider.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          EmptyStateWidget(
            icon: Icons.star_border_rounded,
            title: 'Your watchlist is empty',
            message: 'Save your favorite cryptocurrencies to track their prices and 24-hour performance.',
            actionLabel: 'Browse Markets',
            onAction: onNavigateToMarkets,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screenPadding,
      itemCount: savedCoins.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final coin = savedCoins[index];
        return CoinCard(
          coin: coin,
          showRank: false,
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
          trailing: IconButton(
            tooltip: 'Remove from watchlist',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () async {
              await watchlistProvider.removeCoin(coin.id);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text('Removed ${coin.name} from your watchlist'),
                  ),
                );
            },
          ),
        );
      },
    );
  }
}
