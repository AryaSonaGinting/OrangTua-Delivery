import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrderService {
  final CollectionReference<Map<String, dynamic>> _col =
  FirebaseFirestore.instance.collection('orders');

  Future<void> saveOrder({
    required int id,
    required String restaurantName,
    required String status,
    required int total,
    required String address,
    required String payment,
    required String customerName,
    required String phone,
    required List<Map<String, dynamic>> items,
  }) async {
    await _col.doc(id.toString()).set({
      'id': id,
      'userId': FirebaseAuth.instance.currentUser?.uid,
      'customerName': customerName,
      'phone': phone,
      'address': address,
      'payment': payment,
      'restaurantName': restaurantName,
      'status': status,
      'total': total,
      'items': items,
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw Exception(
        'Koneksi ke Firestore timeout. Periksa internet emulator.',
      ),
    );
  }

  Future<void> updateStatus(int id, String status) async {
    await _col.doc(id.toString()).update({'status': status}).timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw Exception(
        'Koneksi ke Firestore timeout. Periksa internet emulator.',
      ),
    );
  }
}