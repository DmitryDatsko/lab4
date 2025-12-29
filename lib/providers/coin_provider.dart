import 'dart:async';

import 'package:flutter/material.dart';

import '../models/coin_model.dart';
import '../services/api_service.dart';

class CoinProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Coin> _coins = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String _lastUpdated = "Загрузка...";
  Timer? _timer;

  // ЗАХИСТ: ТІЛЬКИ КОЖНІ 30 СЕКУНД!
  DateTime? _lastRequestTime;
  static const int _requestIntervalSeconds = 30;
  int _secondsUntilNextUpdate = 0;

  // УЛЮБЛЕНІ МОНЕТИ
  Set<String> _favoriteCoinIds = {};

  // GETTERS
  List<Coin> get coins => _coins;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String get lastUpdated => _lastUpdated;
  int get secondsUntilNextUpdate => _secondsUntilNextUpdate;
  Set<String> get favoriteCoinIds => _favoriteCoinIds;
  List<Coin> get favoriteCoins =>
      _coins.where((coin) => _favoriteCoinIds.contains(coin.id)).toList();

  CoinProvider() {
    _fetchInitialData();
    _startAutoUpdate();
  }

  // ЗАПУСКАЄМО АВТООНОВЛЕННЯ КОЖНІ 30 СЕКУНД
  void _startAutoUpdate() {
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshData());
  }

  // ПЕРШЕ ЗАВАНТАЖЕННЯ
  Future<void> _fetchInitialData() async {
    try {
      print(">>> [PROVIDER] 🚀 Початкове завантаження...");
      _isLoading = true;
      notifyListeners();

      _coins = await _apiService.fetchCoins();
      _lastRequestTime = DateTime.now();

      final now = DateTime.now();
      _lastUpdated =
          "${now.hour}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

      _isLoading = false;
      notifyListeners();

      print(">>> [PROVIDER] ✅ Дані завантажено успішно");
      _startCountdown();
    } catch (e) {
      print(">>> [PROVIDER] ❌ Помилка: $e");
      _isLoading = false;
      notifyListeners();
    }
  }

  // АВТООНОВЛЕННЯ (кожні 30 сек)
  Future<void> _refreshData() async {
    try {
      print(">>> [PROVIDER] 🔄 Автооновлення даних...");
      _isRefreshing = true;
      notifyListeners();

      final newCoins = await _apiService.fetchCoins();
      _lastRequestTime = DateTime.now();

      final now = DateTime.now();
      _coins = newCoins;
      _lastUpdated =
          "${now.hour}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";

      _isRefreshing = false;
      _secondsUntilNextUpdate = _requestIntervalSeconds;
      notifyListeners();

      print(">>> [PROVIDER] ✅ Дані оновлено успішно");
    } catch (e) {
      print(">>> [PROVIDER] ❌ Помилка оновлення: $e");
      _isRefreshing = false;
      notifyListeners();
    }
  }

  // ЗВОРОТНІЙ ВІДЛІК ДО НАСТУПНОГО ОНОВЛЕННЯ
  void _startCountdown() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_lastRequestTime == null) {
        timer.cancel();
        return;
      }

      final elapsed = DateTime.now().difference(_lastRequestTime!).inSeconds;
      _secondsUntilNextUpdate = _requestIntervalSeconds - elapsed;

      if (_secondsUntilNextUpdate < 0) {
        _secondsUntilNextUpdate = 0;
      }

      notifyListeners();
    });
  }

  // РУЧНЕ ОНОВЛЕННЯ
  Future<void> manualRefresh() async {
    if (_lastRequestTime == null) {
      await _refreshData();
      return;
    }

    final secondsSinceLastRequest = DateTime.now()
        .difference(_lastRequestTime!)
        .inSeconds;

    if (secondsSinceLastRequest < _requestIntervalSeconds) {
      final secondsToWait = _requestIntervalSeconds - secondsSinceLastRequest;
      print(">>> [PROVIDER] ⏳ Зачекайте ще $secondsToWait секунд");
      throw Exception("Наступне оновлення через $secondsToWait сек");
    }

    await _refreshData();
  }

  // ДОДАТИ/ВИДАЛИТИ З УЛЮБЛЕНИХ
  void toggleFavorite(String coinId) {
    if (_favoriteCoinIds.contains(coinId)) {
      _favoriteCoinIds.remove(coinId);
      print(">>> [PROVIDER] 💔 Видалено з улюблених: $coinId");
    } else {
      _favoriteCoinIds.add(coinId);
      print(">>> [PROVIDER] ❤️ Додано в улюблені: $coinId");
    }
    notifyListeners();
  }

  // ПЕРЕВІРИТИ ЧИ МОНЕТА В УЛЮБЛЕНИХ
  bool isFavorite(String coinId) {
    return _favoriteCoinIds.contains(coinId);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
