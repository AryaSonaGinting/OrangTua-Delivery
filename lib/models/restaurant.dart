class Restaurant {
  final int id;
  final int restaurantId;
  String name;
  String rating;
  String deliveryTime;
  String category;
  String imagePath;

  Restaurant({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.rating,
    required this.deliveryTime,
    required this.category,
    required this.imagePath,
  });
}