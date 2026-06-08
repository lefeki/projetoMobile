import 'package:cloud_firestore/cloud_firestore.dart';

import 'clothing_item.dart';

class ClothingRepository {
  ClothingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<ClothingItem>> watchClothes() {
    return _firestore.collection('roupas').snapshots().map(
      (snapshot) => snapshot.docs
          .map(ClothingItem.fromDocument)
          .where((item) => item.quantity > 0)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    );
  }
}
