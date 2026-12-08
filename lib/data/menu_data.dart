import '../models/menu.dart';

final List<Menu> menus = [
  Menu(
    id: 1,
    restaurantIds: [1],
    name: 'Nasi Goreng Spesial',
    price: 25000,
    description: 'Nasi goreng dengan telur dan ayam.',
  ),
  Menu(
    id: 2,
    restaurantIds: [3],
    name: 'Ayam Geprek',
    price: 22000,
    description: 'Ayam crispy dengan sambal pedas.',
  ),
  Menu(
    id: 3,
    restaurantIds: [2],
    name: 'Mie Aceh',
    price: 25000,
    description: 'Mie Aceh dengan bumbu khas.',
  ),
  Menu(
    id: 4,
    restaurantIds: [1],
    name: 'Es Teh',
    price: 5000,
    description: 'Es teh manis segar.',
  ),
  Menu(
    id: 5,
    restaurantIds: [2,4],
    name: 'Burger Keju',
    price: 28000,
    description: 'Burger daging dengan keju dan sayuran.',
  ),
];