enum StockStatus { inStock, lowStock, outOfStock }

class Product {
  final int id;
  final int? userId;
  final int? categoryId;
  final String name;
  final String? sku;
  final String? imagePath;
  final int quantity;
  final double price;
  final String? description;

  const Product({
    required this.id,
    this.userId,
    this.categoryId,
    required this.name,
    this.sku,
    this.imagePath,
    required this.quantity,
    required this.price,
    this.description,
  });

  String get displayCode {
    if (sku != null && sku!.trim().isNotEmpty) return sku!.trim();
    return 'ST-${id.toString().padLeft(3, '0')}';
  }

  StockStatus status({int lowStockThreshold = 5}) {
    if (quantity <= 0) return StockStatus.outOfStock;
    if (quantity <= lowStockThreshold) return StockStatus.lowStock;
    return StockStatus.inStock;
  }

  Product copyWith({
    int? id,
    int? userId,
    int? categoryId,
    String? name,
    String? sku,
    String? imagePath,
    int? quantity,
    double? price,
    String? description,
  }) {
    return Product(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      imagePath: imagePath ?? this.imagePath,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      description: description ?? this.description,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: int.tryParse('${json['id']}') ?? 0,
      userId: int.tryParse('${json['userid'] ?? json['userId'] ?? json['user_id']}'),
      categoryId: int.tryParse('${json['categoryid'] ?? json['categoryId'] ?? json['category_id']}'),
      name: '${json['name'] ?? ''}',
      sku: json['sku']?.toString(),
      imagePath: json['imgpath']?.toString() ??
          json['imgPath']?.toString() ??
          json['image']?.toString(),
      quantity: int.tryParse('${json['quantity'] ?? 0}') ?? 0,
      price: double.tryParse('${json['price'] ?? 0}') ?? 0,
      description: json['description']?.toString(),
    );
  }
}
