import 'package:cloud_firestore/cloud_firestore.dart';

import '../../catalog/data/clothing_item.dart';

class FavoriteService {
  FavoriteService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchFavorites(String userId) {
    return _firestore
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .snapshots();
  }

  Future<void> addFavorite({
    required String userId,
    required ClothingItem item,
  }) async {
    final docRef = _firestore.collection('favorites').doc('${userId}_${item.id}');
    final snapshot = await docRef.get();
    final currentPriority = snapshot.data()?['prioritario'] == true;

    await docRef.set({
      'userId': userId,
      'roupaId': item.id,
      'nome': item.name,
      'tipo': item.type,
      'tamanho': item.size,
      'preco': item.price,
      'createdAt': snapshot.exists
          ? (snapshot.data()?['createdAt'] ?? FieldValue.serverTimestamp())
          : FieldValue.serverTimestamp(),
      'prioritario': currentPriority,
    }, SetOptions(merge: true));
  }

  Future<void> removeFavorite({
    required String userId,
    required String clothingId,
  }) async {
    await _firestore.collection('favorites').doc('${userId}_$clothingId').delete();
  }

  Future<void> updatePriority({
    required String userId,
    required String clothingId,
    required bool prioritario,
  }) async {
    await _firestore.collection('favorites').doc('${userId}_$clothingId').update({
      'prioritario': prioritario,
    });
  }
}
