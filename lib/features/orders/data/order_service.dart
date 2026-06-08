import 'package:cloud_firestore/cloud_firestore.dart';

import '../../catalog/data/clothing_item.dart';
import 'delivery_address.dart';

class OrderService {
  OrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOrders(String userId) {
    return _firestore
        .collection('pedidos')
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  Future<void> createOrder({
    required String userId,
    required List<ClothingItem> selectedItems,
    required DeliveryAddress deliveryAddress,
  }) async {
    final totalItems = selectedItems.length;
    final totalPrice = selectedItems.fold<double>(
      0,
      (runningTotal, item) => runningTotal + item.price,
    );

    await _firestore.runTransaction((transaction) async {
      for (final item in selectedItems) {
        final clothingRef = _firestore.collection('roupas').doc(item.id);
        final clothingSnapshot = await transaction.get(clothingRef);
        final currentQuantity = _parseQuantity(
          clothingSnapshot.data()?['quantidade'],
        );

        if (currentQuantity <= 0) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'out-of-stock',
            message: '${item.name} nao possui mais unidades disponiveis.',
          );
        }

        transaction.update(clothingRef, {
          'quantidade': currentQuantity - 1,
        });
      }

      final orderRef = _firestore.collection('pedidos').doc();
      transaction.set(orderRef, {
        'userId': userId,
        'status': 'aberto',
        'totalItems': totalItems,
        'totalPrice': totalPrice,
        'createdAt': FieldValue.serverTimestamp(),
        'items': selectedItems.map((item) => item.toOrderMap()).toList(),
        'deliveryAddress': deliveryAddress.toMap(),
      });
    });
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
