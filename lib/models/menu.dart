class Menu {
  final int id;

  /// Daftar id restoran yang menjual menu ini. Satu menu boleh dijual
  /// di banyak restoran sekaligus (minimal satu).
  List<int> restaurantIds;

  String name;
  int price;
  String description;

  Menu({
    required this.id,
    required this.restaurantIds,
    required this.name,
    required this.price,
    required this.description,
  });

  bool soldBy(int restaurantId) => restaurantIds.contains(restaurantId);
}