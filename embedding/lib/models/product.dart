class Product {
  final int id;
  final String name;
  final String category;
  final String description;
  final double price;
  final String? imagePath;
  final String? audioPath;
  final double? score;

  Product({required this.id, required this.name, required this.category, required this.description, required this.price, this.imagePath, this.audioPath, this.score});
  factory Product.fromPayload({required int id, required Map<String, dynamic> payload, double? score}){
    return Product(
      id: id,
      name: payload['name'] ?? '',
      category: payload['category'] ?? '',
      description: payload['description'] ?? '',
      price: (payload['price'] as num).toDouble(),
      imagePath: payload['imagePath'],
      audioPath: payload['audioPath'],
      score: score
    );
  }
}