import 'package:flutter/material.dart';
import '../services/menu_service.dart';

class FirestoreTestPage extends StatelessWidget {
  FirestoreTestPage({super.key});

  final MenuService _menuService = MenuService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tes Firestore Menu'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _menuService.getMenus(),
        builder: (context, snapshot) {
          // Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Error
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Terjadi error:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          // Data kosong
          final menus = snapshot.data ?? [];

          if (menus.isEmpty) {
            return const Center(
              child: Text('Belum ada data menu di Firestore.'),
            );
          }

          // Menampilkan data menu
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: menus.length,
            itemBuilder: (context, index) {
              final menu = menus[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.restaurant),
                  title: Text(
                    menu['name']?.toString() ?? 'Tanpa nama',
                  ),
                  subtitle: Text(
                    '${menu['category'] ?? 'Tanpa kategori'}\n'
                        '${menu['description'] ?? 'Tidak ada deskripsi'}',
                  ),
                  trailing: Text(
                    'Rp ${menu['price'] ?? 0}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}