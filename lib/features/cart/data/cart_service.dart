import 'package:cloud_firestore/cloud_firestore.dart';

import '../../catalog/data/clothing_item.dart';

class CartService {
  CartService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCartItems(String userId) {
    return _firestore
        .collection('cart_items')
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  Future<void> addToCart({
    required String userId,
    required ClothingItem item,
  }) async {
    final docRef = _firestore.collection('cart_items').doc('${userId}_${item.id}');
    final snapshot = await docRef.get();
    final currentQuantity = _parseQuantity(snapshot.data()?['quantidade']);

    await docRef.set({
      'userId': userId,
      'roupaId': item.id,
      'nome': item.name,
      'tipo': item.type,
      'tamanho': item.size,
      'preco': item.price,
      'quantidade': currentQuantity + 1,
      'createdAt': snapshot.exists
          ? (snapshot.data()?['createdAt'] ?? FieldValue.serverTimestamp())
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateQuantity({
    required String userId,
    required String clothingId,
    required int quantity,
  }) async {
    await _firestore.collection('cart_items').doc('${userId}_$clothingId').update({
      'quantidade': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFromCart({
    required String userId,
    required String clothingId,
  }) async {
    await _firestore.collection('cart_items').doc('${userId}_$clothingId').delete();
  }

  int _parseQuantity(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
