import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/coin_model.dart';
import '../providers/coin_provider.dart';
import '../services/api_service.dart';

class DetailsScreen extends StatefulWidget {
  final String coinId;
  const DetailsScreen({super.key, required this.coinId});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final ApiService apiService = ApiService();
  String selectedPeriod = '7';
  Future<List<double>>? _chartDataFuture;

  @override
  void initState() {
    super.initState();
    // Завантажуємо дані графіка з невеликою затримкою
    _loadChartData();
  }

  void _loadChartData() {
    // Затримка щоб уникнути одночасних запитів
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          final coinProvider = Provider.of<CoinProvider>(
            context,
            listen: false,
          );
          final coin = coinProvider.coins.firstWhere(
            (c) => c.id == widget.coinId,
            orElse: () => coinProvider.coins.first,
          );
          _chartDataFuture = apiService.fetchChartData(coin.id, selectedPeriod);
        });
      }
    });
  }
  // Видаляємо локальний isFavorite, бо тепер він в Provider

  @override
  Widget build(BuildContext context) {
    final coinProvider = Provider.of<CoinProvider>(context);
    final coin = coinProvider.coins.firstWhere(
      (c) => c.id == widget.coinId,
      orElse: () => coinProvider.coins.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.network(coin.imageUrl, width: 24, height: 24),
            const SizedBox(width: 8),
            Text(coin.name),
          ],
        ),
        actions: [
          // КНОПКА "УЛЮБЛЕНЕ" - СИНХРОНІЗОВАНА З PROVIDER
          IconButton(
            icon: Icon(
              coinProvider.isFavorite(coin.id)
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: coinProvider.isFavorite(coin.id)
                  ? Colors.red
                  : Colors.grey,
            ),
            onPressed: () {
              coinProvider.toggleFavorite(coin.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    coinProvider.isFavorite(coin.id)
                        ? '❤️ ${coin.symbol} додано в улюблене'
                        : '💔 ${coin.symbol} видалено з улюбленого',
                  ),
                  duration: const Duration(seconds: 1),
                  backgroundColor: coinProvider.isFavorite(coin.id)
                      ? Colors.red
                      : Colors.grey,
                ),
              );
            },
          ),
          // КНОПКА ВИБОРУ ПЕРІОДУ
          IconButton(
            icon: const Icon(Icons.calendar_today, color: Color(0xFFFFB11A)),
            onPressed: () => _showPeriodDialog(),
          ),
          // КНОПКА "ПОДІЛИТИСЯ"
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareCoinInfo(coin),
          ),
        ],
      ),
      body: _chartDataFuture == null
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFB11A)),
            )
          : FutureBuilder<List<double>>(
              future: _chartDataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFB11A)),
                  );
                }

                if (snapshot.hasError ||
                    !snapshot.hasData ||
                    snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Помилка завантаження графіка',
                          style: TextStyle(color: Colors.red, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.hasError
                              ? 'Деталі: ${snapshot.error}'
                              : 'Дані відсутні',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFB11A),
                          ),
                          onPressed: () {
                            setState(() {
                              _chartDataFuture = null;
                            });
                            _loadChartData();
                          },
                          child: const Text(
                            'Спробувати ще раз',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ЦІНА ТА ЗМІНА
                        Center(
                          child: Column(
                            children: [
                              Text(
                                '\$${coin.currentPrice.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      (coin.priceChange24h >= 0
                                              ? Colors.green
                                              : Colors.red)
                                          .withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${coin.priceChange24h >= 0 ? '+' : ''}${coin.priceChange24h.toStringAsFixed(2)}%',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: coin.priceChange24h >= 0
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ІНФОРМАЦІЙНІ КАРТКИ
                        _buildInfoCards(coin),
                        const SizedBox(height: 20),

                        // ЗАГОЛОВОК ГРАФІКА
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Графік ціни',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Період: $selectedPeriod дн.',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ГРАФІК
                        Container(
                          height: 250,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1D23),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: LineChart(
                            LineChartData(
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (value) => FlLine(
                                  color: Colors.grey.withOpacity(0.1),
                                  strokeWidth: 1,
                                ),
                              ),
                              titlesData: const FlTitlesData(show: false),
                              borderData: FlBorderData(show: false),
                              lineTouchData: LineTouchData(
                                touchTooltipData: LineTouchTooltipData(
                                  getTooltipItems: (touchedSpots) {
                                    return touchedSpots.map((spot) {
                                      return LineTooltipItem(
                                        '\$${spot.y.toStringAsFixed(2)}',
                                        const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      );
                                    }).toList();
                                  },
                                ),
                              ),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: snapshot.data!.asMap().entries.map((
                                    e,
                                  ) {
                                    return FlSpot(e.key.toDouble(), e.value);
                                  }).toList(),
                                  isCurved: true,
                                  color: const Color(0xFFFFB11A),
                                  barWidth: 3,
                                  dotData: const FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(
                                          0xFFFFB11A,
                                        ).withOpacity(0.3),
                                        const Color(
                                          0xFFFFB11A,
                                        ).withOpacity(0.0),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // СТАТИСТИКА
                        _buildStatisticsSection(coin, snapshot.data!),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  // ІНФОРМАЦІЙНІ КАРТКИ
  Widget _buildInfoCards(Coin coin) {
    return Row(
      children: [
        Expanded(
          child: _buildInfoCard('Символ', coin.symbol, Icons.tag, Colors.blue),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildInfoCard(
            'ID монети',
            coin.id,
            Icons.fingerprint,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$label скопійовано: $value'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D23),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // СТАТИСТИКА ГРАФІКА
  Widget _buildStatisticsSection(Coin coin, List<double> prices) {
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    final avgPrice = prices.reduce((a, b) => a + b) / prices.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D23),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Статистика за період',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildStatRow(
            'Мін. ціна',
            '\$${minPrice.toStringAsFixed(2)}',
            Colors.red,
          ),
          const SizedBox(height: 8),
          _buildStatRow(
            'Макс. ціна',
            '\$${maxPrice.toStringAsFixed(2)}',
            Colors.green,
          ),
          const SizedBox(height: 8),
          _buildStatRow(
            'Сер. ціна',
            '\$${avgPrice.toStringAsFixed(2)}',
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  // ДІАЛОГ ВИБОРУ ПЕРІОДУ
  void _showPeriodDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D23),
        title: const Text("Виберіть період"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPeriodOption('1', '1 день'),
            _buildPeriodOption('7', '7 днів'),
            _buildPeriodOption('30', '30 днів'),
            _buildPeriodOption('90', '3 місяці'),
            _buildPeriodOption('365', '1 рік'),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodOption(String days, String label) {
    final isSelected = selectedPeriod == days;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: Color(0xFFFFB11A))
          : null,
      tileColor: isSelected ? const Color(0xFFFFB11A).withOpacity(0.1) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: () => _updatePeriod(days),
    );
  }

  void _updatePeriod(String p) {
    setState(() {
      selectedPeriod = p;
      _chartDataFuture = null; // Скидаємо старі дані
    });
    Navigator.pop(context);
    _loadChartData(); // Завантажуємо нові дані
  }

  // "ПОДІЛИТИСЯ" ІНФОРМАЦІЄЮ
  void _shareCoinInfo(Coin coin) {
    final info =
        '''
🪙 ${coin.name} (${coin.symbol})
💰 Ціна: \$${coin.currentPrice.toStringAsFixed(2)}
📊 Зміна за 24г: ${coin.priceChange24h >= 0 ? '+' : ''}${coin.priceChange24h.toStringAsFixed(2)}%
    ''';

    Clipboard.setData(ClipboardData(text: info));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Інформацію скопійовано в буфер обміну!'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
