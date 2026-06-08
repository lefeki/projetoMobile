import 'package:cloud_firestore/cloud_firestore.dart';

class ClothingItem {
  ClothingItem({
    required this.id,
    required this.name,
    required this.type,
    required this.size,
    required this.condition,
    required this.price,
    required this.quantity,
  });

  final String id;
  final String name;
  final String type;
  final String size;
  final String condition;
  final double price;
  final int quantity;

  factory ClothingItem.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return ClothingItem(
      id: doc.id,
      name: (data['nome'] ?? '').toString(),
      type: (data['tipo'] ?? '').toString(),
      size: (data['tamanho'] ?? '').toString(),
      condition: (data['estado'] ?? '').toString(),
      price: _parsePrice(data['preco'] ?? data['preço']),
      quantity: _parseQuantity(data['quantidade']),
    );
  }

  Map<String, dynamic> toOrderMap() {
    return {
      'roupaId': id,
      'nome': name,
      'tipo': type,
      'tamanho': size,
      'estado': condition,
      'preco': price,
      'quantidade': 1,
    };
  }

  static double _parsePrice(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _parseQuantity(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
