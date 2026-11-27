import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Experience { buyer, seller }

enum Category {
  pottery('Pottery', 'मिट्टी के बर्तन'),
  textiles('Textiles', 'कपड़े'),
  decor('Home decor', 'घर की सजावट');

  const Category(this.en, this.hi);
  final String en, hi;
}

class Product {
  const Product(
    this.id,
    this.en,
    this.hi,
    this.price,
    this.category,
    this.photo,
    this.ratio, {
    this.shop = 'Lakshmi Pottery',
  });

  final String id, en, hi, photo, shop;
  final int price;
  final Category category;
  final double ratio;
}

const catalog = [
  Product(
    'diyas',
    'Clay diya set',
    'मिट्टी के दीये',
    249,
    Category.pottery,
    'diyas',
    0.89,
  ),
  Product(
    'textile',
    'Woven sari',
    'बुनी हुई साड़ी',
    1249,
    Category.textiles,
    'textile',
    0.72,
    shop: 'Thread & Loom',
  ),
  Product(
    'vases',
    'Studio ceramic vase',
    'सिरेमिक फूलदान',
    799,
    Category.pottery,
    'vases',
    0.76,
  ),
  Product(
    'basket',
    'Woven basket',
    'बुनी हुई टोकरी',
    649,
    Category.decor,
    'basket',
    1.05,
    shop: 'Kora Studio',
  ),
];

class DemoOrder {
  const DemoOrder(this.product, this.placedAt);
  final Product product;
  final DateTime placedAt;
}

class MarketStore extends ChangeNotifier {
  MarketStore(this._prefs)
    : hindi = _prefs.getBool('hindi') ?? false,
      experience = Experience.values.asNameMap()[_prefs.getString('mode')],
      _saved = {...?_prefs.getStringList('saved')} {
    for (final entry in _prefs.getStringList('orders') ?? const <String>[]) {
      final record = jsonDecode(entry) as Map<String, dynamic>;
      final product = catalog
          .where((item) => item.id == record['id'])
          .firstOrNull;
      final date = DateTime.tryParse(record['date'] as String);
      if (product != null && date != null) {
        _orders.add(DemoOrder(product, date));
      }
    }
  }

  static const sellerName = 'Lakshmi Pottery';
  final SharedPreferences _prefs;
  final Set<String> _saved;
  final _orders = <DemoOrder>[];
  bool hindi;
  Experience? experience;

  String t(String en, String hi) => hindi ? hi : en;
  String title(Product item) => t(item.en, item.hi);
  bool isSaved(Product item) => _saved.contains(item.id);
  List<DemoOrder> get sellerOrders => _orders.reversed
      .where((order) => order.product.shop == sellerName)
      .toList();

  List<DemoOrder> ordersOn(DateTime date) => sellerOrders.where((order) {
    final day = order.placedAt.toLocal();
    return day.year == date.year &&
        day.month == date.month &&
        day.day == date.day;
  }).toList();

  void setLanguage(bool value) {
    hindi = value;
    _prefs.setBool('hindi', value);
    notifyListeners();
  }

  void switchTo(Experience value) {
    experience = value;
    _prefs.setString('mode', value.name);
    notifyListeners();
  }

  void toggleSaved(Product item) {
    if (!_saved.remove(item.id)) _saved.add(item.id);
    _prefs.setStringList('saved', _saved.toList());
    notifyListeners();
  }

  Future<void> checkout(Product item, {DateTime? now}) async {
    final order = DemoOrder(item, now ?? DateTime.now());
    final records = [..._orders, order]
        .map(
          (order) => jsonEncode({
            'id': order.product.id,
            'date': order.placedAt.toUtc().toIso8601String(),
          }),
        )
        .toList();
    if (!await _prefs.setStringList('orders', records)) {
      throw StateError('Unable to save demo order');
    }
    _orders.add(order);
    notifyListeners();
  }
}

String rupees(int amount) {
  final digits = amount.toString();
  if (digits.length <= 3) return '₹$digits';
  final tail = digits.substring(digits.length - 3);
  final head = digits.substring(0, digits.length - 3);
  final formattedHead = head.replaceAllMapped(
    RegExp(r'\d(?=(\d{2})+$)'),
    (match) => '${match[0]},',
  );
  return '₹$formattedHead,$tail';
}
