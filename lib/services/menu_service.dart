import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/menu.dart';

class MenuService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Duration _timeout = Duration(seconds: 15);

  // =========================================================
  // MEMBACA MENU DALAM BENTUK MAP
  // =========================================================

  Stream<List<Map<String, dynamic>>> getMenus() {
    return _db.collection('menus').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'documentId': doc.id,
          ...doc.data(),
        };
      }).toList();
    });
  }

  // =========================================================
  // MEMBACA MENU DAN MENGUBAH KE MODEL MENU
  // =========================================================

  Stream<List<Menu>> getMenuModels() {
    return _db.collection('menus').snapshots().map((snapshot) {
      final result = <Menu>[];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();

          // ID menu dari field database.
          // Jika field id tidak tersedia, ambil dari document ID.
          final rawId = data['id'];

          final id =
          rawId is num ? rawId.toInt() : _extractIdFromDocument(doc.id);

          if (id == null) {
            debugPrint(
              'Dokumen menu dilewati karena ID tidak valid: ${doc.id}',
            );
            continue;
          }

          // Mendukung restaurantIds maupun restaurantId lama.
          final rawRestaurantIds = data['restaurantIds'];

          List<int> restaurantIds;

          if (rawRestaurantIds is List) {
            restaurantIds = rawRestaurantIds
                .where((e) => e is num)
                .map((e) => (e as num).toInt())
                .toList();
          } else if (data['restaurantId'] is num) {
            restaurantIds = [
              (data['restaurantId'] as num).toInt(),
            ];
          } else {
            restaurantIds = [];
          }

          final name = data['name']?.toString() ?? '';

          final rawPrice = data['price'];
          final price = rawPrice is num ? rawPrice.toInt() : 0;

          final description = data['description']?.toString() ?? '';

          result.add(
            Menu(
              id: id,
              restaurantIds: restaurantIds,
              name: name,
              price: price,
              description: description,
            ),
          );
        } catch (e) {
          debugPrint('Gagal membaca dokumen menu ${doc.id}: $e');
        }
      }

      // Urutkan menu berdasarkan ID.
      result.sort((a, b) => a.id.compareTo(b.id));

      return result;
    });
  }

  // =========================================================
  // MENGAMBIL ID DARI DOCUMENT ID
  // Contoh: menu_001 menjadi 1
  // =========================================================

  int? _extractIdFromDocument(String documentId) {
    final match = RegExp(r'(\d+)$').firstMatch(documentId);

    if (match == null) return null;

    return int.tryParse(match.group(1)!);
  }

  // =========================================================
  // MENYIMPAN / MEMPERBARUI MENU
  // =========================================================

  Future<void> saveMenu(Menu menu) async {
    final documentId = 'menu_${menu.id.toString().padLeft(3, '0')}';

    try {
      await _db
          .collection('menus')
          .doc(documentId)
          .set(
        {
          'id': menu.id,
          'restaurantIds': menu.restaurantIds,
          'name': menu.name,
          'price': menu.price,
          'description': menu.description,
          'isAvailable': true,
        },
        SetOptions(merge: true),
      )
          .timeout(
        _timeout,
        onTimeout: () => throw Exception(
          'Koneksi ke Firestore timeout. Periksa internet emulator.',
        ),
      );

      debugPrint('Menu ${menu.name} berhasil disimpan: $documentId');
    } catch (e) {
      debugPrint('GAGAL simpan menu $documentId: $e');
      rethrow;
    }
  }

  // =========================================================
  // MENGHAPUS MENU
  // =========================================================

  Future<void> deleteMenu(int id) async {
    final documentId = 'menu_${id.toString().padLeft(3, '0')}';

    try {
      await _db.collection('menus').doc(documentId).delete().timeout(
        _timeout,
        onTimeout: () => throw Exception(
          'Koneksi ke Firestore timeout. Periksa internet emulator.',
        ),
      );

      debugPrint('Menu $documentId berhasil dihapus.');
    } catch (e) {
      debugPrint('GAGAL hapus menu $documentId: $e');
      rethrow;
    }
  }
}