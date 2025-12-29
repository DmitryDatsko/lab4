class Coin {
  final String id;
  final String name;
  final String symbol;
  final String imageUrl;
  final double currentPrice;
  final double priceChange24h;

  Coin({
    required this.id,
    required this.name,
    required this.symbol,
    required this.imageUrl,
    required this.currentPrice,
    required this.priceChange24h,
  });

  // Фабричний метод для перетворення JSON в об'єкт Dart
  factory Coin.fromJson(Map<String, dynamic> json) {
    return Coin(
      id: json['id'],
      name: json['name'],
      symbol: json['symbol'].toUpperCase(),
      imageUrl: json['image'],
      currentPrice: json['current_price'].toDouble(),
      priceChange24h: json['price_change_percentage_24h'].toDouble(),
    );
  }
}
