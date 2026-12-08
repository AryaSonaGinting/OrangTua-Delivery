import 'package:firebase_auth/firebase_auth.dart'; // TAMBAHAN
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/restaurant_data.dart';
import '../data/menu_data.dart';
import '../models/restaurant.dart';
import '../models/menu.dart';
import '../widgets/restaurant_card.dart';
import 'order_page.dart';
import 'ai_page.dart';
import 'profile_page.dart';
import 'cart_page.dart';
import 'restaurant_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;

    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final pages = [
          app.isOwner ? const OwnerDashboard() : const HomeContent(),
          const OrdersPage(),
          const AiPage(),
          const ProfilePage(),
        ];

        return Scaffold(
          body: pages[currentIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: (i) {
              setState(() => currentIndex = i);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Pesanan',
              ),
              NavigationDestination(
                icon: Icon(Icons.smart_toy_outlined),
                selectedIcon: Icon(Icons.smart_toy),
                label: 'Asisten AI',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// HALAMAN BERANDA PEMBELI
// ============================================================

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  String selectedCategory = 'Semua';
  String query = '';

  static const categoryIcons = <String, IconData>{
    'Nasi': Icons.rice_bowl,
    'Mie': Icons.ramen_dining,
    'Ayam': Icons.lunch_dining,
    'Burger': Icons.fastfood,
    'Minuman': Icons.local_cafe,
  };

  final List<(String, IconData)> categories = [
    ('Semua', Icons.apps),
    ...restaurantCategories.map(
          (c) => (c, categoryIcons[c] ?? Icons.restaurant),
    ),
  ];

  // TAMBAHAN: sapaan memakai nama depan akun Google yang sedang login.
  String get _greeting {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? '';
    final firstName = name.trim().split(' ').first;
    return firstName.isEmpty ? 'Halo 👋' : 'Halo, $firstName 👋';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        // PERBAIKAN: sebelumnya memakai AppState.instance.allMenus
        // (getter tidak ada). Sekarang memakai daftar global `menus`
        // dari menu_data.dart, sama seperti OwnerDashboard.
        final currentMenus = menus;

        final filtered = restaurants.where((r) {
          final menuNames = currentMenus
              .where((m) => m.soldBy(r.id))
              .map((m) => m.name)
              .join(' ');

          final haystack =
          '${r.name} ${r.category} $menuNames'.toLowerCase();

          final categoryOk = selectedCategory == 'Semua' ||
              haystack.contains(selectedCategory.toLowerCase());

          final searchOk = haystack.contains(query.toLowerCase());

          return categoryOk && searchOk;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Orangtua Delivery',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              Stack(
                children: [
                  IconButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CartPage(),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_cart_outlined),
                  ),
                  if (AppState.instance.itemCount > 0)
                    Positioned(
                      right: 5,
                      top: 4,
                      child: CircleAvatar(
                        radius: 9,
                        backgroundColor: Colors.orange,
                        child: Text(
                          '${AppState.instance.itemCount}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Kode lama (dipertahankan sebagai komentar):
              // const Text(
              //   'Halo 👋',
              //   style: TextStyle(
              //     fontSize: 25,
              //     fontWeight: FontWeight.bold,
              //   ),
              // ),
              Text(
                _greeting, // TAMBAHAN
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Mau makan apa hari ini?',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 18),
              TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: InputDecoration(
                  hintText: 'Cari makanan atau restoran...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Kategori',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: categories.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoiceChip(
                        avatar: Icon(
                          c.$2,
                          size: 18,
                          color: selectedCategory == c.$1
                              ? Colors.white
                              : Colors.deepOrange,
                        ),
                        label: Text(c.$1),
                        selected: selectedCategory == c.$1,
                        onSelected: (_) {
                          setState(() {
                            selectedCategory = c.$1;
                          });
                        },
                        selectedColor: Colors.deepOrange,
                        labelStyle: TextStyle(
                          color: selectedCategory == c.$1
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Restoran untukmu',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${filtered.length} ditemukan',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Tidak ada restoran untuk pencarian ini.',
                    ),
                  ),
                )
              else
                ...filtered.map(
                      (r) => RestaurantCard(restaurant: r),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// DASHBOARD PEMILIK
// ============================================================

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Dashboard Pemilik'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editMenu(context),
          icon: const Icon(Icons.add),
          label: const Text('Tambah menu'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            // HEADER DASHBOARD
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.deepOrange,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.storefront,
                    color: Colors.white,
                    size: 34,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Kelola restoranmu',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Atur restoran, menu, dan pantau pesanan dalam satu tempat.',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // STATISTIK
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Restoran',
                    value: '${restaurants.length}',
                    icon: Icons.storefront,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    title: 'Menu',
                    value: '${menus.length}',
                    icon: Icons.restaurant_menu,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    title: 'Pesanan',
                    value: '${AppState.instance.orders.length}',
                    icon: Icons.receipt_long,
                  ),
                ),
              ],
            ),

            // KELOLA RESTORAN
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kelola restoran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _editRestaurant(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            ...restaurants.map(
                  (r) => Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE7D2),
                    child: Icon(
                      Icons.storefront,
                      color: Colors.deepOrange,
                    ),
                  ),
                  title: Text(r.name),
                  subtitle: Text(
                    '${r.category} • ${r.deliveryTime} • ⭐ ${r.rating}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Edit restoran',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editRestaurant(
                      context,
                      restaurant: r,
                    ),
                  ),
                ),
              ),
            ),

            // KELOLA MENU
            const SizedBox(height: 22),
            const Text(
              'Kelola menu',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),

            ...menus.map(
                  (m) => Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFE7D2),
                    child: Icon(
                      Icons.fastfood,
                      color: Colors.deepOrange,
                    ),
                  ),
                  title: Text(m.name),
                  subtitle: Text(
                    'Rp${_money(m.price)} • ${_restaurantNames(m.restaurantIds)}\n${m.description}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Edit menu',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editMenu(context, menu: m),
                  ),
                ),
              ),
            ),

            // PESANAN MASUK
            const SizedBox(height: 20),
            const Text(
              'Pesanan masuk',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),

            if (AppState.instance.orders.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Belum ada pesanan. Pesanan pembeli akan tampil di sini.',
                  ),
                ),
              )
            else
              ...AppState.instance.orders.map(
                    (o) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.receipt,
                      color: Colors.deepOrange,
                    ),
                    title: Text(
                      'Pesanan #${o.id.toString().substring(o.id.toString().length - 5)}',
                    ),
                    subtitle: Text(
                      '${o.status} • Rp${_money(o.total)}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        AppState.instance.updateOrderStatus(o.id, v);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'Diterima restoran',
                          child: Text('Terima pesanan'),
                        ),
                        PopupMenuItem(
                          value: 'Sedang disiapkan',
                          child: Text('Sedang disiapkan'),
                        ),
                        PopupMenuItem(
                          value: 'Selesai',
                          child: Text('Tandai selesai'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NAMA RESTORAN BERDASARKAN ID
  // ============================================================

  String _restaurantNames(List<int> ids) {
    final names = restaurants
        .where((r) => ids.contains(r.id))
        .map((r) => r.name)
        .toList();

    return names.isEmpty ? 'Belum ada restoran' : names.join(', ');
  }

  // ============================================================
  // TAMBAH / EDIT RESTORAN
  // ============================================================

  Future<void> _editRestaurant(
      BuildContext context, {
        Restaurant? restaurant,
      }) async {
    final name = TextEditingController(text: restaurant?.name ?? '');

    final time = TextEditingController(
      text: restaurant?.deliveryTime ?? '20-30 min',
    );

    final form = GlobalKey<FormState>();

    var category = restaurant?.category ?? restaurantCategories.first;

    final categoryOptions = {...restaurantCategories, category}.toList();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          restaurant == null ? 'Tambah restoran' : 'Edit restoran',
        ),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama restoran',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Nama wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                  ),
                  items: categoryOptions
                      .map(
                        (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c),
                    ),
                  )
                      .toList(),
                  onChanged: (v) {
                    category = v ?? category;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: time,
                  decoration: const InputDecoration(
                    labelText: 'Estimasi antar',
                    hintText: 'contoh: 20-30 min',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Estimasi wajib diisi';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      try {
        await AppState.instance.upsertRestaurant(
          existing: restaurant,
          name: name.text.trim(),
          category: category,
          deliveryTime: time.text.trim(),
        );
      } catch (e, stackTrace) {
        debugPrint('ERROR SIMPAN RESTORAN: $e');
        debugPrint('STACK TRACE: $stackTrace');

        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan restoran: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    }

    name.dispose();
    time.dispose();
  }

  // ============================================================
  // TAMBAH / EDIT MENU
  // ============================================================

  Future<void> _editMenu(
      BuildContext context, {
        Menu? menu,
      }) async {
    // Pastikan restoran tersedia sebelum membuat menu.
    if (restaurants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tambahkan restoran terlebih dahulu sebelum membuat menu.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final name = TextEditingController(text: menu?.name ?? '');

    final price = TextEditingController(
      text: menu == null ? '' : menu.price.toString(),
    );

    final desc = TextEditingController(
      text: menu?.description ?? '',
    );

    final form = GlobalKey<FormState>();

    final selected = <int>{
      ...(menu?.restaurantIds ?? [restaurants.first.id]),
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(menu == null ? 'Tambah menu' : 'Edit menu'),
          content: Form(
            key: form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Nama menu',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Nama wajib diisi';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga (angka)',
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');

                      if (n == null || n <= 0) {
                        return 'Harga tidak valid';
                      }

                      return null;
                    },
                  ),
                  TextFormField(
                    controller: desc,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Dijual di restoran',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...restaurants.map(
                        (r) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(r.name),
                      subtitle: Text(r.category),
                      value: selected.contains(r.id),
                      onChanged: (v) {
                        setLocal(() {
                          if (v == true) {
                            selected.add(r.id);
                          } else {
                            selected.remove(r.id);
                          }
                        });
                      },
                    ),
                  ),
                  if (selected.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Pilih minimal satu restoran',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final valid = form.currentState!.validate();

                if (valid && selected.isNotEmpty) {
                  Navigator.pop(ctx, true);
                } else {
                  setLocal(() {});
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        // Tambah atau ubah menu di daftar aplikasi.
        setState(() {
          if (menu == null) {
            final id = menus.fold<int>(
              0,
                  (max, m) => m.id > max ? m.id : max,
            ) +
                1;

            menus.add(
              Menu(
                id: id,
                restaurantIds: selected.toList(),
                name: name.text.trim(),
                price: int.parse(price.text),
                description: desc.text.trim(),
              ),
            );
          } else {
            menu.restaurantIds = selected.toList();
            menu.name = name.text.trim();
            menu.price = int.parse(price.text);
            menu.description = desc.text.trim();
          }
        });

        // Simpan lokal dan sinkronkan ke Firestore.
        await AppState.instance.saveMenus();

        if (!context.mounted) return;

        // Pesan berhasil hanya ditampilkan jika saveMenus()
        // berhasil menyelesaikan proses tanpa melempar error.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Menu berhasil disimpan dan disinkronkan.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } catch (e, stackTrace) {
        // Cetak error ke Debug Console.
        debugPrint('ERROR SIMPAN / SINKRONISASI MENU: $e');
        debugPrint('STACK TRACE: $stackTrace');

        if (!context.mounted) return;

        // Tampilkan pesan error kepada pengguna.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan atau menyinkronkan menu: $e',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 8),
          ),
        );
      }
    }

    name.dispose();
    price.dispose();
    desc.dispose();
  }

  // ============================================================
  // FORMAT HARGA
  // ============================================================

  String _money(int n) {
    return n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
    );
  }
}

// ============================================================
// STATISTIK DASHBOARD
// ============================================================

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.deepOrange),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 23,
              ),
            ),
            Text(
              title,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}