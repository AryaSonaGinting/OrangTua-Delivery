import '../models/restaurant.dart';

/// Daftar kategori yang tersedia. Dipakai oleh dropdown di dashboard pemilik
/// dan oleh chip kategori di beranda, jadi cukup diubah di satu tempat ini.
const List<String> restaurantCategories = ['Nasi', 'Mie', 'Ayam', 'Burger', 'Minuman'];

/// Gambar default untuk restoran baru, mengikuti kategorinya.
String categoryImage(String category) {
  switch (category) {
    case 'Nasi':
      return 'assets/nasi.png';
    case 'Mie':
      return 'assets/mie.png';
    case 'Burger':
      return 'assets/burger.png';
    case 'Minuman':
      return 'assets/minuman.png';
    case 'Ayam':
      return 'assets/ayam.png';
    default:
      return 'assets/logoOrangtua.jpeg';
  }
}

final List<Restaurant> restaurants = [
  Restaurant(
    id: 1,
    restaurantId:1,
    name: 'Mie gacoan',
    rating: '4.8',
    deliveryTime: '20-30 min',
    category: 'Mie',
    imagePath:'assets/mie gacoan.jfif',
  ),
  Restaurant(
    id: 2,
    restaurantId:2,
    name: 'McDonalds',
    rating: '4.7',
    deliveryTime: '15-25 min',
    category: 'Burger',
    imagePath:'assets/McDonalds.jfif',
  ),
  Restaurant(
    id: 3,
    restaurantId:3,
    name: 'KFC',
    rating: '4.9',
    deliveryTime: '20-35 min',
    category: 'Ayam',
    imagePath:'assets/KFC.jfif',
  ),
  Restaurant(
    id: 4,
    restaurantId:4,
    name: 'Aldi s Burger',
    rating: '4.7',
    deliveryTime: '20-35 min',
    category: 'Burger',
    imagePath:'assets/Aldi s Burger.jpeg',
  ),
];