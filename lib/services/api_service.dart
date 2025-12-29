import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/coin_model.dart';

class ApiService {
  // Базовий URL для списку монет
  static const String _baseUrl =
      'https://api.coingecko.com/api/v3/coins/markets?vs_currency=usd&order=market_cap_desc&per_page=50&page=1&sparkline=false';

  // Метод 1: Отримання списку монет
  Future<List<Coin>> fetchCoins() async {
    try {
      final response = await http.get(Uri.parse(_baseUrl));

      if (response.statusCode == 200) {
        List<dynamic> body = jsonDecode(response.body);
        return body.map((dynamic item) => Coin.fromJson(item)).toList();
      } else if (response.statusCode == 429) {
        // Rate limit exceeded
        throw Exception('Перевищено ліміт запитів. Зачекайте хвилину.');
      } else {
        throw Exception('Помилка сервера: ${response.statusCode}');
      }
    } catch (e) {
      print('>>> [API] Помилка fetchCoins: $e');
      throw Exception('Не вдалося завантажити список монет: $e');
    }
  }

  // Метод 2: Отримання даних для графіка
  Future<List<double>> fetchChartData(String coinId, String days) async {
    try {
      final url =
          'https://api.coingecko.com/api/v3/coins/$coinId/market_chart?vs_currency=usd&days=$days';

      print('>>> [API] Запит графіка: $url');

      final response = await http.get(Uri.parse(url));

      print('>>> [API] Статус відповіді: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Перевіряємо чи є дані
        if (data['prices'] == null || data['prices'].isEmpty) {
          throw Exception('API повернув пусті дані для графіка');
        }

        List<dynamic> prices = data['prices'];
        print('>>> [API] Отримано ${prices.length} точок даних');

        // Перетворюємо у список чисел
        return prices.map((e) => (e[1] as num).toDouble()).toList();
      } else if (response.statusCode == 429) {
        throw Exception('⏳ Перевищено ліміт запитів. Зачекайте 30 секунд.');
      } else if (response.statusCode == 404) {
        throw Exception('Монета "$coinId" не знайдена');
      } else {
        throw Exception('Помилка сервера: ${response.statusCode}');
      }
    } catch (e) {
      print('>>> [API] Помилка fetchChartData: $e');

      // Якщо це вже Exception з нашим повідомленням - прокидуємо далі
      if (e is Exception) {
        rethrow;
      }

      // Інакше створюємо нове
      throw Exception('Не вдалося завантажити графік: $e');
    }
  }
}
