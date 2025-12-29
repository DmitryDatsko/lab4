import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/coin_provider.dart';
import 'details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isSearching = false;
  String searchQuery = "";
  final TextEditingController searchController = TextEditingController();
  bool showOnlyFavorites = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coinProvider = Provider.of<CoinProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Поиск монеты (напр. BTC)...",
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value.toLowerCase();
                  });
                },
              )
            : const Text(
                'Рынки',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(25),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Обновлено: ${coinProvider.lastUpdated}",
                  style: const TextStyle(
                    color: Color(0xFFFFB11A),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                if (coinProvider.isRefreshing)
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFFFB11A),
                    ),
                  )
                else if (coinProvider.secondsUntilNextUpdate > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "⏱ ${coinProvider.secondsUntilNextUpdate}с",
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (isSearching) {
                  isSearching = false;
                  searchQuery = "";
                  searchController.clear();
                } else {
                  isSearching = true;
                }
              });
            },
          ),
          // КНОПКА ФІЛЬТРУ УЛЮБЛЕНИХ
          Stack(
            children: [
              IconButton(
                icon: Icon(
                  showOnlyFavorites ? Icons.favorite : Icons.favorite_border,
                  color: showOnlyFavorites ? Colors.red : Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    showOnlyFavorites = !showOnlyFavorites;
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        showOnlyFavorites
                            ? '❤️ Показано тільки улюблені'
                            : '📋 Показано всі монети',
                      ),
                      duration: const Duration(seconds: 1),
                      backgroundColor: showOnlyFavorites
                          ? Colors.red
                          : Colors.grey,
                    ),
                  );
                },
              ),
              // БЕЙДЖ З КІЛЬКІСТЮ
              if (coinProvider.favoriteCoinIds.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${coinProvider.favoriteCoinIds.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // КНОПКА РУЧНОГО ОНОВЛЕННЯ
          IconButton(
            icon: coinProvider.isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    Icons.refresh,
                    color: coinProvider.secondsUntilNextUpdate == 0
                        ? Colors.white
                        : Colors.grey,
                  ),
            onPressed: coinProvider.isRefreshing
                ? null
                : () async {
                    try {
                      await coinProvider.manualRefresh();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Дані оновлено!'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(
                                  Icons.timer,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    e.toString().replaceAll('Exception: ', ''),
                                  ),
                                ),
                              ],
                            ),
                            backgroundColor: Colors.orange,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    }
                  },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: coinProvider.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFB11A)),
            )
          : RefreshIndicator(
              color: const Color(0xFFFFB11A),
              onRefresh: () async {
                try {
                  await coinProvider.manualRefresh();
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceAll('Exception: ', ''),
                        ),
                        backgroundColor: Colors.orange,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                }
              },
              child: _buildCoinList(coinProvider),
            ),
    );
  }

  Widget _buildCoinList(CoinProvider coinProvider) {
    // ФІЛЬТРУЄМО ЗА УЛЮБЛЕНИМИ
    final coinsToShow = showOnlyFavorites
        ? coinProvider.favoriteCoins
        : coinProvider.coins;

    // ФІЛЬТРУЄМО ЗА ПОШУКОМ
    final filteredCoins = coinsToShow.where((coin) {
      return coin.name.toLowerCase().contains(searchQuery) ||
          coin.symbol.toLowerCase().contains(searchQuery);
    }).toList();

    if (filteredCoins.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              showOnlyFavorites ? Icons.favorite_border : Icons.search_off,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              showOnlyFavorites
                  ? "Немає улюблених монет\nДодайте монети в улюблені ❤️"
                  : "Ничего не найдено",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: filteredCoins.length,
      separatorBuilder: (context, index) =>
          const Divider(color: Color(0xFF2B2F36)),
      itemBuilder: (context, index) {
        final coin = filteredCoins[index];

        return ListTile(
          leading: Image.network(
            coin.imageUrl,
            width: 32,
            height: 32,
            errorBuilder: (c, e, s) =>
                const Icon(Icons.monetization_on, size: 32),
          ),
          title: Text(
            coin.symbol,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          subtitle: Text(
            coin.name,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          trailing: SizedBox(
            width: 140,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // ЦІНА ТА ЗМІНА
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${coin.currentPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${coin.priceChange24h >= 0 ? '+' : ''}${coin.priceChange24h.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: coin.priceChange24h >= 0
                              ? Colors.green
                              : Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // КНОПКА УЛЮБЛЕНЕ
                IconButton(
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    coinProvider.isFavorite(coin.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: coinProvider.isFavorite(coin.id)
                        ? Colors.red
                        : Colors.grey,
                    size: 22,
                  ),
                  onPressed: () {
                    coinProvider.toggleFavorite(coin.id);
                  },
                ),
              ],
            ),
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailsScreen(coinId: coin.id),
            ),
          ),
        );
      },
    );
  }
}
