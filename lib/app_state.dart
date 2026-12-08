import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/menu.dart';
import 'models/order.dart';
import 'models/restaurant.dart';
import 'data/menu_data.dart';
import 'data/restaurant_data.dart';
import 'services/menu_service.dart';
import 'services/order_service.dart';

// ============================================================
// CART ENTRY
// ============================================================

class CartEntry {
  final Menu menu;
  int quantity;

  CartEntry({
    required this.menu,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() => {
    'id': menu.id,
    'quantity': quantity,
  };
}

// ============================================================
// APP STATE
// ============================================================

class AppState extends ChangeNotifier {
  AppState._();

  static final AppState instance = AppState._();

  final MenuService _menuService = MenuService();
  final OrderService _orderService = OrderService();

  SharedPreferences? _prefs;

  StreamSubscription<List<Menu>>? _menuSubscription;

  final List<CartEntry> cart = [];
  final List<Order> orders = [];

  String name = 'Syahid Lukman';
  String email = 'syahid@email.com';
  String phone = '';
  String address = 'Jl. Universitas No. 10, Medan';

  bool isOwner = false;

  // Status sinkronisasi menu.
  bool isSyncingMenus = false;
  bool isLoadingFirestoreMenus = true;
  String? menuSyncError;

  // ==========================================================
  // LOAD DATA
  // ==========================================================

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();

    name = _prefs!.getString('profile_name') ?? name;
    email = _prefs!.getString('profile_email') ?? email;
    phone = _prefs!.getString('profile_phone') ?? phone;
    address = _prefs!.getString('profile_address') ?? address;

    isOwner = _prefs!.getBool('is_owner') ?? false;

    // --------------------------------------------------------
    // LOAD RESTORAN LOKAL
    // --------------------------------------------------------

    final savedRestaurants = _prefs!.getString('restaurants');

    if (savedRestaurants != null) {
      try {
        final rows = jsonDecode(savedRestaurants) as List<dynamic>;

        for (final row in rows) {
          final id = (row['id'] as num).toInt();

          final existing = restaurants.where((r) => r.id == id);

          if (existing.isNotEmpty) {
            final r = existing.first;

            r.name = row['name'] as String;
            r.rating = row['rating'] as String;
            r.deliveryTime = row['deliveryTime'] as String;
            r.category = row['category'] as String;
            r.imagePath = row['imagePath'] as String;
          } else {
            restaurants.add(
              Restaurant(
                id: id,
                restaurantId: (row['restaurantId'] as num).toInt(),
                name: row['name'] as String,
                rating: row['rating'] as String,
                deliveryTime: row['deliveryTime'] as String,
                category: row['category'] as String,
                imagePath: row['imagePath'] as String,
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Gagal memuat restoran lokal: $e');
      }
    }

    // --------------------------------------------------------
    // LOAD MENU LOKAL
    // --------------------------------------------------------
    // Data lokal digunakan sebagai fallback sementara
    // menunggu data Firestore.
    // --------------------------------------------------------

    final savedMenus = _prefs!.getString('menus');

    if (savedMenus != null) {
      try {
        final rows = jsonDecode(savedMenus) as List<dynamic>;

        for (final row in rows) {
          final id = (row['id'] as num).toInt();
          final restaurantIds = _readRestaurantIds(row);

          final existing = menus.where((m) => m.id == id);

          if (existing.isNotEmpty) {
            existing.first.restaurantIds = restaurantIds;
            existing.first.name = row['name'] as String;
            existing.first.price = (row['price'] as num).toInt();
            existing.first.description = row['description'] as String? ?? '';
          } else {
            menus.add(
              Menu(
                id: id,
                restaurantIds: restaurantIds,
                name: row['name'] as String,
                price: (row['price'] as num).toInt(),
                description: row['description'] as String? ?? '',
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Gagal memuat menu lokal: $e');
      }
    }

    // --------------------------------------------------------
    // LOAD PESANAN LOKAL
    // --------------------------------------------------------

    orders.clear();

    final savedOrders = _prefs!.getString('orders');

    if (savedOrders != null) {
      try {
        final rows = jsonDecode(savedOrders) as List<dynamic>;

        orders.addAll(
          rows.map(
                (r) => Order(
              id: (r['id'] as num).toInt(),
              restaurantName: r['restaurantName'] as String,
              status: r['status'] as String,
              total: (r['total'] as num).toInt(),
            ),
          ),
        );
      } catch (e) {
        orders.clear();
        debugPrint('Gagal memuat pesanan lokal: $e');
      }
    }

    // --------------------------------------------------------
    // LOAD KERANJANG LOKAL
    // --------------------------------------------------------

    cart.clear();

    final savedCart = _prefs!.getString('cart');

    if (savedCart != null) {
      try {
        final rows = jsonDecode(savedCart) as List<dynamic>;

        for (final row in rows) {
          final id = (row['id'] as num).toInt();
          final qty = (row['quantity'] as num).toInt();

          Menu? menu;

          for (final m in allMenus) {
            if (m.id == id) {
              menu = m;
              break;
            }
          }

          if (menu != null && qty > 0) {
            cart.add(
              CartEntry(
                menu: menu,
                quantity: qty,
              ),
            );
          }
        }
      } catch (e) {
        cart.clear();
        debugPrint('Gagal memuat keranjang lokal: $e');
      }
    }

    // --------------------------------------------------------
    // MULAI LISTENER FIRESTORE
    // --------------------------------------------------------

    _listenToFirestoreMenus();

    notifyListeners();
  }

  // ==========================================================
  // FIRESTORE REAL-TIME MENU LISTENER
  // ==========================================================

  void _listenToFirestoreMenus() {
    // Hindari listener ganda.
    _menuSubscription?.cancel();

    isLoadingFirestoreMenus = true;
    menuSyncError = null;

    _menuSubscription = _menuService.getMenuModels().listen(
          (remoteMenus) async {
        try {
          // Firestore menjadi sumber utama daftar menu.
          // Snapshot kosong juga akan mengosongkan daftar menu.
          menus
            ..clear()
            ..addAll(remoteMenus);

          isLoadingFirestoreMenus = false;
          menuSyncError = null;

          // Simpan data terbaru Firestore ke penyimpanan lokal.
          await _saveMenusLocally();

          debugPrint(
            'Menu berhasil dimuat dari Firestore: '
                '${remoteMenus.length} menu.',
          );

          for (final menu in remoteMenus) {
            debugPrint(
              'Menu: ${menu.id} - ${menu.name} - ${menu.price}',
            );
          }

          notifyListeners();
        } catch (e, stackTrace) {
          menuSyncError = e.toString();

          debugPrint('ERROR MEMPROSES MENU FIRESTORE: $e');
          debugPrint('STACK TRACE: $stackTrace');

          notifyListeners();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        isLoadingFirestoreMenus = false;
        menuSyncError = error.toString();

        debugPrint('ERROR STREAM FIRESTORE MENU: $error');
        debugPrint('STACK TRACE: $stackTrace');

        // Data lokal tetap digunakan jika Firestore gagal.
        notifyListeners();
      },
    );
  }

  // ==========================================================
  // HELPER MENU
  // ==========================================================

  static List<int> _readRestaurantIds(dynamic row) {
    final ids = row['restaurantIds'];

    if (ids is List) {
      return ids.where((e) => e is num).map((e) => (e as num).toInt()).toList();
    }

    final single = row['restaurantId'];

    if (single is num) {
      return [single.toInt()];
    }

    return [];
  }

  static List<Menu> get allMenus => menus;

  // ==========================================================
  // CART
  // ==========================================================

  Future<void> _saveCart() async {
    if (_prefs == null) return;

    await _prefs!.setString(
      'cart',
      jsonEncode(cart.map((e) => e.toJson()).toList()),
    );
  }

  void addToCart(Menu menu) {
    final index = cart.indexWhere((e) => e.menu.id == menu.id);

    if (index >= 0) {
      cart[index].quantity++;
    } else {
      cart.add(CartEntry(menu: menu));
    }

    _saveCart();
    notifyListeners();
  }

  void changeQuantity(Menu menu, int delta) {
    final index = cart.indexWhere((e) => e.menu.id == menu.id);

    if (index < 0) return;

    cart[index].quantity += delta;

    if (cart[index].quantity <= 0) {
      cart.removeAt(index);
    }

    _saveCart();
    notifyListeners();
  }

  void removeFromCart(Menu menu) {
    cart.removeWhere((e) => e.menu.id == menu.id);

    _saveCart();
    notifyListeners();
  }

  int get itemCount {
    return cart.fold(0, (sum, e) => sum + e.quantity);
  }

  int get subtotal {
    return cart.fold(
      0,
          (sum, e) => sum + e.menu.price * e.quantity,
    );
  }

  int get total {
    return subtotal + (cart.isEmpty ? 0 : 8000);
  }

  // ==========================================================
  // RESTAURANT
  // ==========================================================

  Future<void> saveRestaurants() async {
    if (_prefs == null) return;

    await _prefs!.setString(
      'restaurants',
      jsonEncode(
        restaurants.map((r) {
          return {
            'id': r.id,
            'restaurantId': r.restaurantId,
            'name': r.name,
            'rating': r.rating,
            'deliveryTime': r.deliveryTime,
            'category': r.category,
            'imagePath': r.imagePath,
          };
        }).toList(),
      ),
    );
  }

  Future<void> upsertRestaurant({
    Restaurant? existing,
    required String name,
    required String category,
    required String deliveryTime,
  }) async {
    if (existing == null) {
      final id =
          restaurants.fold<int>(0, (max, r) => r.id > max ? r.id : max) + 1;

      restaurants.add(
        Restaurant(
          id: id,
          restaurantId: id,
          name: name,
          rating: 'Baru',
          deliveryTime: deliveryTime,
          category: category,
          imagePath: categoryImage(category),
        ),
      );
    } else {
      final usedDefaultImage =
          existing.imagePath == categoryImage(existing.category);

      existing.name = name;
      existing.deliveryTime = deliveryTime;
      existing.category = category;

      if (usedDefaultImage) {
        existing.imagePath = categoryImage(category);
      }
    }

    await saveRestaurants();
    notifyListeners();
  }

  // ==========================================================
  // MENU - LOCAL + FIRESTORE
  // ==========================================================

  Future<void> _saveMenusLocally() async {
    if (_prefs == null) return;

    await _prefs!.setString(
      'menus',
      jsonEncode(
        menus.map((m) {
          return {
            'id': m.id,
            'restaurantIds': m.restaurantIds,
            'name': m.name,
            'price': m.price,
            'description': m.description,
          };
        }).toList(),
      ),
    );
  }

  // Simpan menu secara lokal lalu sinkronkan ke Firestore.
  Future<void> saveMenus() async {
    await _saveMenusLocally();

    isSyncingMenus = true;
    menuSyncError = null;

    notifyListeners();

    try {
      // Loop pada SALINAN list, karena listener Firestore bisa
      // mengubah isi `menus` saat proses await berlangsung.
      final snapshot = List<Menu>.of(menus);

      for (final menu in snapshot) {
        await _menuService.saveMenu(menu);
      }

      menuSyncError = null;

      debugPrint('Semua menu berhasil disimpan ke Firestore.');
    } catch (e) {
      menuSyncError = e.toString();

      debugPrint('Gagal menyinkronkan menu ke Firestore: $e');

      // UI dapat menangkap error ini.
      rethrow;
    } finally {
      isSyncingMenus = false;
      notifyListeners();
    }
  }

  // Menghapus menu dari lokal dan Firestore.
  Future<void> deleteMenu(int id) async {
    menus.removeWhere((m) => m.id == id);

    await _saveMenusLocally();

    try {
      await _menuService.deleteMenu(id);

      menuSyncError = null;
    } catch (e) {
      menuSyncError = e.toString();

      debugPrint('Gagal menghapus menu dari Firestore: $e');

      rethrow;
    } finally {
      notifyListeners();
    }
  }

  // ==========================================================
  // PROFILE
  // ==========================================================

  Future<void> saveProfile() async {
    await _prefs?.setString('profile_name', name);
    await _prefs?.setString('profile_email', email);
    await _prefs?.setString('profile_phone', phone);
    await _prefs?.setString('profile_address', address);

    notifyListeners();
  }

  // TAMBAHAN: isi profil dari akun Google yang login.
  // - Akun baru/berbeda: nama & email diambil dari Google,
  //   telepon & alamat dikosongkan (data milik akun sebelumnya).
  // - Akun yang sama: hasil edit profil (nama, telepon, alamat)
  //   tidak ditimpa.
  Future<void> syncFromGoogle(User user) async {
    final savedUid = _prefs?.getString('profile_uid');

    if (savedUid != user.uid) {
      name = (user.displayName ?? '').trim().isNotEmpty
          ? user.displayName!.trim()
          : name;
      email = user.email ?? email;
      phone = '';
      address = '';

      await _prefs?.setString('profile_uid', user.uid);
    }

    await saveProfile(); // sudah memanggil notifyListeners()
  }

  // ==========================================================
  // OWNER
  // ==========================================================

  Future<void> setOwner(bool value) async {
    isOwner = value;

    await _prefs?.setBool('is_owner', value);

    notifyListeners();
  }

  // ==========================================================
  // ORDER
  // ==========================================================

  Future<void> _saveOrders() async {
    if (_prefs == null) return;

    await _prefs!.setString(
      'orders',
      jsonEncode(
        orders.map((o) {
          return {
            'id': o.id,
            'restaurantName': o.restaurantName,
            'status': o.status,
            'total': o.total,
          };
        }).toList(),
      ),
    );
  }

  /// Membuat pesanan: kirim ke Firestore dulu, kalau berhasil
  /// baru simpan lokal dan kosongkan keranjang.
  /// Jika Firestore gagal, exception dilempar dan keranjang tetap utuh.
  Future<void> placeOrder({String payment = 'Cash'}) async {
    if (cart.isEmpty) return;

    final id = DateTime.now().millisecondsSinceEpoch;
    final orderTotal = total;
    const restaurantName = 'Orangtua Delivery';
    const status = 'Menunggu konfirmasi';

    // Ambil data item SEBELUM cart dikosongkan.
    final items = cart
        .map(
          (e) => {
        'menuId': e.menu.id,
        'name': e.menu.name,
        'price': e.menu.price,
        'quantity': e.quantity,
      },
    )
        .toList();

    try {
      await _orderService.saveOrder(
        id: id,
        restaurantName: restaurantName,
        status: status,
        total: orderTotal,
        address: address,
        payment: payment,
        customerName: name,
        phone: phone,
        items: items,
      );

      debugPrint('Pesanan $id berhasil disimpan ke Firestore.');
    } catch (e) {
      debugPrint('GAGAL simpan pesanan ke Firestore: $e');
      rethrow;
    }

    orders.insert(
      0,
      Order(
        id: id,
        restaurantName: restaurantName,
        status: status,
        total: orderTotal,
      ),
    );

    cart.clear();

    await _saveCart();
    await _saveOrders();

    notifyListeners();
  }

  Future<void> updateOrderStatus(int id, String status) async {
    final i = orders.indexWhere((o) => o.id == id);

    if (i < 0) return;

    orders[i] = Order(
      id: orders[i].id,
      restaurantName: orders[i].restaurantName,
      status: status,
      total: orders[i].total,
    );

    await _saveOrders();
    notifyListeners();

    try {
      await _orderService.updateStatus(id, status);
    } catch (e) {
      debugPrint('GAGAL update status di Firestore: $e');
      rethrow;
    }
  }
}