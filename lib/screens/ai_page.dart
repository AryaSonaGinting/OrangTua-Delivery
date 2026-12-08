import 'dart:convert';
import '../data/restaurant_data.dart'; // [RESTO-FIX] variabel global `restaurants`
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_ai/firebase_ai.dart' as fai; // [GEMINI]
import '../app_state.dart';
import '../data/menu_data.dart';
// [RESTO-ID] Jika daftar restoran Anda berupa variabel global (mis. di
// '../data/restaurant_data.dart'), tambahkan import-nya di sini, lalu lihat
// komentar di dalam _restaurantList().

class AiPage extends StatefulWidget {
 const AiPage({super.key});

 @override
 State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
 final TextEditingController controller = TextEditingController();
 final ScrollController scroll = ScrollController();

 final messages = [
  {
   'role': 'ai',
   'text':
   'Halo! Saya AI Food Assistant. 🍜\nTanyakan apa saja seputar menu makanan, restoran, isi keranjang, atau status pesananmu. Saya hanya melayani topik tersebut.'
  }
 ];

 bool _isSending = false;

 static const _offTopicKeywords = [
  'coding',
  'flutter',
  'dart',
  'politik',
  'presiden',
  'cuaca',
  'saham',
  'kripto',
  'film',
  'lagu',
  'sepak bola',
  'pr matematika',
  'tugas kuliah',
  'skripsi',
 ];

 static const _allowedDomainKeywords = [
  // Menu & makanan/minuman
  'makan',
  'makanan',
  'minum',
  'minuman',
  'menu',
  'pedas',
  'manis',
  'asin',
  'gurih',
  'asam',
  'kuah',
  'goreng',
  'bakar',
  'rebus',
  'sambal',
  'nasi',
  'mie',
  'ayam',
  'ikan',
  'daging',
  'sayur',
  'buah',
  'kopi',
  'teh',
  'harga',
  'murah',
  'mahal',
  'budget',
  'ribu',
  'rp',
  'kalori',
  'porsi',
  'halal',
  'alergi',
  'bahan',
  'rekomendasi',
  // Restoran
  'restoran',
  'resto',
  'warung',
  'kedai',
  'tempat makan',
  'buka',
  'tutup',
  'jam buka',
  'lokasi',
  'alamat',
  'rating',
  // Keranjang
  'keranjang',
  'cart',
  'tambah',
  'hapus',
  'jumlah',
  'subtotal',
  'checkout',
  // Pesanan
  'pesan',
  'pesanan',
  'order',
  'status',
  'riwayat',
  'dikirim',
  'diproses',
  'selesai',
  'batal',
  'total',
 ];

 bool _isAllowedTopic(String text) {
  final lower = text.toLowerCase();
  final hasDomainWord = _allowedDomainKeywords.any((k) => lower.contains(k));
  final hasOffTopicWord = _offTopicKeywords.any((k) => lower.contains(k));

  if (hasOffTopicWord && !hasDomainWord) {
   return false;
  }
  return hasDomainWord;
 }

 // Helper aman untuk membaca properti opsional dari objek dinamis (mis. AppState / Menu / Order)
 dynamic _readProp(dynamic obj, String propName) {
  if (obj == null) return null;
  try {
   final map = obj as dynamic;
   switch (propName) {
    case 'restaurants':
     return map.restaurants;
    case 'cart':
     return map.cart;
    case 'cartItems':
     return map.cartItems;
    case 'items':
     return map.items;
    case 'orders':
     return map.orders;
    case 'name':
     return map.name;
    case 'restaurantName':
     return map.restaurantName;
    case 'restaurant':
     return map.restaurant;
    case 'address':
     return map.address;
    case 'location':
     return map.location;
    case 'isOpen':
     return map.isOpen;
    case 'openHours':
     return map.openHours;
    case 'rating':
     return map.rating;
    case 'quantity':
     return map.quantity;
    case 'qty':
     return map.qty;
    case 'price':
     return map.price;
    case 'total':
     return map.total;
    case 'status':
     return map.status;
    case 'id':
     return map.id;
    case 'description':
     return map.description;
    case 'restaurantList':
     return map.restaurantList;
    case 'restos':
     return map.restos;
    case 'restoName':
     return map.restoName;
    case 'resto':
     return map.resto;
    case 'shopName':
     return map.shopName;
    case 'storeName':
     return map.storeName;
    case 'shop':
     return map.shop;
    case 'store':
     return map.store;
    case 'seller':
     return map.seller;
    case 'merchant':
     return map.merchant;
    case 'category':
     return map.category;
    case 'menu':
     return map.menu;
    case 'hours':
     return map.hours;
    case 'jamBuka':
     return map.jamBuka;
    case 'alamat':
     return map.alamat;
   // [RESTO-ID] Menu Anda memakai restaurantIds (daftar ID restoran)
    case 'restaurantIds':
     return map.restaurantIds;
   // [RESTO-FIX] Field model Restaurant
    case 'deliveryTime':
     return map.deliveryTime;
    case 'restaurantId':
     return map.restaurantId;
    default:
     return null;
   }
  } catch (_) {
   return null;
  }
 }

 // ================== [RESTO-ID] BARU ==================

 // Mengambil daftar restoran dari AppState.
 // Jika daftar restoran Anda adalah variabel global (mis. `restaurants` di
 // '../data/restaurant_data.dart'), import file itu di atas, lalu ganti isi
 // fungsi ini menjadi:  return restaurants;
 List _restaurantList() {
  return restaurants; // [RESTO-FIX] sebelumnya mencari di AppState
 }

 // Daftar ID restoran milik sebuah menu (dari menu.restaurantIds).
 List<String> _restoIdsOf(dynamic menu) {
  final ids = _readProp(menu, 'restaurantIds');
  if (ids is List) return ids.map((e) => '$e').toList();
  return [];
 }

 // Nama restoran berdasarkan ID. Jika daftar restoran tidak ditemukan,
 // tampilkan "Restoran #ID" agar AI tetap bisa membedakan restoran.
 String _restoNameById(String id) {
  // [RESTO-FIX] cocokkan ke restaurantId dulu, lalu id
  for (final field in ['restaurantId', 'id']) {
   for (final r in _restaurantList()) {
    if ('${_readProp(r, field)}' == id) {
     final n = _readProp(r, 'name');
     if (n != null && '$n'.trim().isNotEmpty) return '$n'.trim();
    }
   }
  }
  return 'Restoran #$id';
 }

 // Semua nama restoran untuk sebuah menu (bisa lebih dari satu).
 List<String> _restoNamesOf(dynamic menu) {
  final ids = _restoIdsOf(menu);
  if (ids.isNotEmpty) return ids.map(_restoNameById).toList();

  // Cadangan untuk model lama yang memakai field nama langsung
  final old = _restoNameOf(menu);
  return old.isEmpty ? [] : [old];
 }

 // Menu-menu yang dijual oleh restoran dengan ID tertentu.
 List _menusOfRestaurant(String id) {
  return menus.where((m) => _restoIdsOf(m).contains(id)).toList();
 }

 // Menu milik sebuah objek restoran (cocok lewat id atau restaurantId).
 List _menusOfRestaurantObj(dynamic r) {
  final ids = {'${_readProp(r, 'id')}', '${_readProp(r, 'restaurantId')}'};
  return menus.where((m) => _restoIdsOf(m).any(ids.contains)).toList();
 }

 // ================== AKHIR [RESTO-ID] ==================

 // Mengambil nama restoran dari field teks/objek (cadangan untuk model lama).
 String _restoNameOf(dynamic menu) {
  final candidates = [
   _readProp(menu, 'restaurantName'),
   _readProp(menu, 'restaurant'),
   _readProp(menu, 'restoName'),
   _readProp(menu, 'resto'),
   _readProp(menu, 'shopName'),
   _readProp(menu, 'storeName'),
   _readProp(menu, 'shop'),
   _readProp(menu, 'store'),
   _readProp(menu, 'seller'),
   _readProp(menu, 'merchant'),
  ];

  for (final c in candidates) {
   if (c == null) continue;
   if (c is String) {
    if (c.trim().isNotEmpty) return c.trim();
    continue;
   }
   final inner = _readProp(c, 'name');
   if (inner != null && '$inner'.trim().isNotEmpty) {
    return '$inner'.trim();
   }
  }
  return '';
 }

 String _buildMenuContext() {
  if (menus.isEmpty) return 'Belum ada data menu.';
  return menus.map((m) {
   final names = _restoNamesOf(m); // [RESTO-ID]
   final resto = names.isEmpty ? 'Restoran Aplikasi' : names.join(', ');
   final desc = _readProp(m, 'description') ?? '-';
   final price = _readProp(m, 'price') ?? 0;
   final priceNum = price is int ? price : int.tryParse('$price') ?? 0;
   return '- ${m.name} | Restoran: $resto | Rp${_money(priceNum)} | Deskripsi: $desc';
  }).join('\n');
 }

 String _buildRestaurantContext() {
  final rawRestos = _restaurantList();

  if (rawRestos.isNotEmpty) {
   return rawRestos.map((r) {
    final name = _readProp(r, 'name') ?? 'Restoran';
    final category = _readProp(r, 'category');
    final rating = _readProp(r, 'rating');
    final delivery = _readProp(r, 'deliveryTime');

    final catStr = category != null ? ' | Kategori: $category' : '';
    final ratingStr = rating != null ? ' | Rating: $rating' : '';
    final delStr = delivery != null ? ' | Estimasi antar: $delivery' : '';

    final menuNames =
    _menusOfRestaurantObj(r).map((m) => '${m.name}').toList();
    final menuStr =
    menuNames.isEmpty ? ' | Menu: (belum ada)' : ' | Menu: ${menuNames.join(", ")}';

    return '- $name$catStr$ratingStr$delStr$menuStr';
   }).join('\n');
  }

  // Cadangan jika daftar restoran kosong
  final byResto = <String, List<String>>{};
  for (final m in menus) {
   for (final id in _restoIdsOf(m)) {
    byResto.putIfAbsent(id, () => []).add('${m.name}');
   }
  }
  if (byResto.isEmpty) {
   return 'Data restoran terhubung melalui katalog menu aplikasi.';
  }
  final sortedIds = byResto.keys.toList()..sort();
  return sortedIds
      .map((id) => '- ${_restoNameById(id)} | Menu: ${byResto[id]!.join(", ")}')
      .join('\n');
 }

 String _buildCartContext() {
  final app = AppState.instance;
  final rawCart = _readProp(app, 'cartItems') ??
      _readProp(app, 'cart') ??
      _readProp(app, 'items');

  if (rawCart is List && rawCart.isNotEmpty) {
   int subtotal = 0;
   final lines = rawCart.map((item) {
    final menuObj = _readProp(item, 'menu') ?? item;
    final name = _readProp(menuObj, 'name') ?? 'Item Keranjang';
    final qtyRaw = _readProp(item, 'quantity') ?? _readProp(item, 'qty') ?? 1;
    final qty = qtyRaw is int ? qtyRaw : int.tryParse('$qtyRaw') ?? 1;
    final priceRaw = _readProp(menuObj, 'price') ?? _readProp(item, 'price') ?? 0;
    final price = priceRaw is int ? priceRaw : int.tryParse('$priceRaw') ?? 0;
    final lineTotal = price * qty;
    subtotal += lineTotal;
    return '- $name x$qty | Harga satuan: Rp${_money(price)} | Subtotal item: Rp${_money(lineTotal)}';
   }).join('\n');

   return '$lines\nEstimasi Subtotal Keranjang: Rp${_money(subtotal)}'
       '\nOngkir: Rp${_money(8000)}'
       '\nTotal Bayar: Rp${_money(subtotal + 8000)}'
       '\nAlamat pengantaran: ${app.address}';
  }

  return 'Keranjang saat ini kosong.';
 }

 String _buildOrderContext() {
  final orders = AppState.instance.orders;
  if (orders.isEmpty) {
   return 'Belum ada pesanan aktif maupun riwayat pesanan.';
  }

  return orders.take(5).map((o) {
   final idStr = o.id.toString();
   final shortId =
   idStr.length >= 5 ? idStr.substring(idStr.length - 5) : idStr;
   final status = _readProp(o, 'status') ?? '-';
   final totalRaw = _readProp(o, 'total') ?? 0;
   final total = totalRaw is int ? totalRaw : int.tryParse('$totalRaw') ?? 0;
   return '- Pesanan #$shortId | Status: $status | Total: Rp${_money(total)}';
  }).join('\n');
 }

 String _buildSystemPrompt() {
  return '''
Kamu adalah AI Food Assistant resmi di aplikasi kuliner.
ATURAN KETAT:
1. Jawab HANYA pertanyaan tentang:
  - Menu makanan & minuman (harga, rasa, bahan, porsi, kalori, rekomendasi sesuai selera/anggaran)
  - Restoran (nama restoran, menu yang dijual, informasi lokasi/jam/rating yang tersedia)
  - Keranjang (isi keranjang saat ini, jumlah item, estimasi subtotal, alur tambah/checkout)
  - Pesanan (status pesanan, detail ringkas, total pesanan)
2. Jika pertanyaan di luar 4 topik tersebut, TOLAK dengan sopan dan singkat dalam bahasa Indonesia, lalu ingatkan bahwa kamu hanya melayani pertanyaan seputar menu makanan, restoran, keranjang, dan pesanan.
3. Selalu prioritaskan DATA APLIKASI di bawah ini agar jawaban akurat dan tidak mengarang informasi yang tidak ada.

=== DATA MENU ===
${_buildMenuContext()}

=== DATA RESTORAN ===
${_buildRestaurantContext()}

=== DATA KERANJANG ===
${_buildCartContext()}

=== DATA PESANAN ===
${_buildOrderContext()}
''';
 }

 // (Kode asli) Riwayat untuk API HTTP lama. Tidak dipakai lagi oleh Gemini.
 List _buildHistoryPayload() {
  final endIndex = messages.isNotEmpty ? messages.length - 1 : 0;
  final startIndex = endIndex > 8 ? endIndex - 8 : 0;

  return messages.sublist(startIndex, endIndex).map((m) {
   return {
    'role': m['role'] == 'user' ? 'user' : 'assistant',
    'content': m['text'] ?? '',
   };
  }).toList();
 }

 // (Kode asli) Memanggil API HTTP lama. Dipertahankan sebagai cadangan.
 Future<String> _askIntegratedAi(String userQuery) async {
  final uri = Uri.parse('https://api.example.com/v1/food-assistant');

  final response = await http
      .post(
   uri,
   headers: {'Content-Type': 'application/json'},
   body: jsonEncode({
    'system_prompt': _buildSystemPrompt(),
    'history': _buildHistoryPayload(),
    'message': userQuery,
   }),
  )
      .timeout(const Duration(seconds: 15));

  if (response.statusCode == 200) {
   final data = jsonDecode(response.body);
   final reply = (data['reply'] as String?)?.trim();
   if (reply != null && reply.isNotEmpty) {
    return reply;
   }
  }

  throw Exception('Gagal mendapatkan respons AI (${response.statusCode})');
 }

 // ================== [GEMINI] ==================

 List<fai.Content> _buildGeminiHistory() {
  if (messages.length <= 2) return [];

  var past = messages.sublist(1, messages.length - 1);
  if (past.length > 8) past = past.sublist(past.length - 8);

  // Riwayat harus diawali giliran 'user'
  while (past.isNotEmpty && past.first['role'] != 'user') {
   past = past.sublist(1);
  }

  return past.map((m) {
   final text = (m['text'] ?? '').toString();
   return m['role'] == 'user'
       ? fai.Content('user', [fai.TextPart(text)])
       : fai.Content.model([fai.TextPart(text)]);
  }).toList();
 }

 Future<String> _askGemini(String userQuery) async {
  final model = fai.FirebaseAI.googleAI().generativeModel(
   model: 'gemini-2.5-flash',
   systemInstruction: fai.Content.system(_buildSystemPrompt()),
   generationConfig: fai.GenerationConfig(
    temperature: 0.4,
    maxOutputTokens: 600,
   ),
  );

  final response = await model.generateContent([
   ..._buildGeminiHistory(),
   fai.Content.text(userQuery),
  ]).timeout(const Duration(seconds: 25));

  final reply = response.text?.trim();
  if (reply == null || reply.isEmpty) {
   throw Exception('Respons Gemini kosong');
  }
  return reply;
 }

 // ================== AKHIR [GEMINI] ==================

 String _fallbackAnswer(String q) {
  final l = q.toLowerCase();

  // 1. Pertanyaan seputar pesanan
  if (l.contains('pesan') ||
      l.contains('order') ||
      l.contains('status') ||
      l.contains('riwayat')) {
   return 'Informasi pesanan saat ini:\n${_buildOrderContext()}';
  }

  // 2. Pertanyaan seputar keranjang
  if (l.contains('keranjang') ||
      l.contains('cart') ||
      l.contains('subtotal') ||
      l.contains('checkout')) {
   return 'Informasi keranjang saat ini:\n${_buildCartContext()}';
  }

  // 3. Pertanyaan seputar restoran
  if (l.contains('restoran') ||
      l.contains('resto') ||
      l.contains('warung') ||
      l.contains('kedai') ||
      l.contains('tempat makan')) {
   return 'Daftar restoran yang tersedia:\n${_buildRestaurantContext()}';
  }

  // 4. Pertanyaan seputar menu makanan/minuman & anggaran
  final numberMatch = RegExp(r'\d+').firstMatch(l);
  final budget = numberMatch == null
      ? null
      : (int.tryParse(numberMatch.group(0)!) ?? 0) * 1000;

  var found = menus.where((m) {
   final desc = '${_readProp(m, 'description') ?? ''}';
   final resto = _restoNamesOf(m).join(' '); // [RESTO-ID]
   final text = '${m.name} $desc $resto'.toLowerCase();

   final priceRaw = _readProp(m, 'price') ?? 0;
   final price = priceRaw is int ? priceRaw : int.tryParse('$priceRaw') ?? 0;

   final priceOk = budget == null || price <= budget;
   final preferenceOk = !(l.contains('pedas') || l.contains('spicy')) ||
       text.contains('pedas') ||
       text.contains('sambal') ||
       text.contains('aceh');
   return priceOk && preferenceOk;
  }).toList();

  if (found.isEmpty) found = menus.take(3).toList();

  return 'Rekomendasi menu yang cocok:\n${found.take(3).map((m) {
   final priceRaw = _readProp(m, 'price') ?? 0;
   final price = priceRaw is int ? priceRaw : int.tryParse('$priceRaw') ?? 0;
   final desc = '${_readProp(m, 'description') ?? ''}';
   final restoStr = _restoNamesOf(m).join(', '); // [RESTO-ID]
   final restoLine = restoStr.isEmpty ? '' : '\n  Restoran: $restoStr';
   return '• ${m.name} — Rp${_money(price)}\n  $desc$restoLine';
  }).join('\n')}\n\nKamu bisa membuka menu tersebut di halaman restoran lalu menambahkannya ke keranjang.';
 }

 Future<void> sendMessage() async {
  final q = controller.text.trim();
  if (q.isEmpty || _isSending) return;

  setState(() {
   messages.add({'role': 'user', 'text': q});
   _isSending = true;
  });
  controller.clear();
  _scrollToBottom();

  String answer;
  if (!_isAllowedTopic(q)) {
   answer =
   'Maaf, saya hanya dapat membantu menjawab pertanyaan seputar menu makanan, restoran, keranjang, dan pesanan. Silakan ajukan pertanyaan terkait hal tersebut.';
  } else {
   try {
    answer = await _askGemini(q); // [GEMINI] sebelumnya: _askIntegratedAi(q)
   } catch (e) {
    debugPrint('Gemini error: $e');
    answer = _fallbackAnswer(q);
   }
  }

  if (!mounted) return;
  setState(() {
   messages.add({'role': 'ai', 'text': answer});
   _isSending = false;
  });
  _scrollToBottom();
 }

 void _scrollToBottom() {
  WidgetsBinding.instance.addPostFrameCallback((_) {
   if (scroll.hasClients) {
    scroll.animateTo(
     scroll.position.maxScrollExtent,
     duration: const Duration(milliseconds: 250),
     curve: Curves.easeOut,
    );
   }
  });
 }

 @override
 void dispose() {
  controller.dispose();
  scroll.dispose();
  super.dispose();
 }

 @override
 Widget build(BuildContext context) {
  return Scaffold(
   appBar: AppBar(
    title: const Text('AI Food Assistant'),
    actions: [
     IconButton(
      onPressed: () =>
          setState(() => messages.removeRange(1, messages.length)),
      icon: const Icon(Icons.refresh),
      tooltip: 'Percakapan baru',
     )
    ],
   ),
   body: Column(
    children: [
     Expanded(
      child: ListView.builder(
       controller: scroll,
       padding: const EdgeInsets.all(16),
       itemCount: messages.length + (_isSending ? 1 : 0),
       itemBuilder: (context, i) {
        if (_isSending && i == messages.length) {
         return const Align(
          alignment: Alignment.centerLeft,
          child: Padding(
           padding: EdgeInsets.only(bottom: 12),
           child: Text(
            'AI sedang menyiapkan jawaban...',
            style: TextStyle(
             color: Colors.black54,
             fontStyle: FontStyle.italic,
            ),
           ),
          ),
         );
        }
        final m = messages[i];
        final mine = m['role'] == 'user';
        return Align(
         alignment:
         mine ? Alignment.centerRight : Alignment.centerLeft,
         child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
           color: mine ? Colors.deepOrange : Colors.white,
           borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
           m['text']!,
           style: TextStyle(
            color: mine ? Colors.white : Colors.black87,
           ),
          ),
         ),
        );
       },
      ),
     ),
     Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
       children: [
        Expanded(
         child: TextField(
          controller: controller,
          onSubmitted: (_) => sendMessage(),
          decoration: InputDecoration(
           hintText: 'Tanya menu, restoran, keranjang, atau pesanan...',
           filled: true,
           fillColor: Colors.white,
           border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
           ),
          ),
         ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
         onPressed: _isSending ? null : sendMessage,
         icon: const Icon(Icons.send),
        )
       ],
      ),
     )
    ],
   ),
  );
 }

 String _money(int n) =>
     n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
}