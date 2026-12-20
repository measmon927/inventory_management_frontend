class Category {
  final int id;
  final int? userId;
  final String name;
  final String? description;
  final String? imagePath;

  const Category({
    required this.id,
    this.userId,
    required this.name,
    this.description,
    this.imagePath,
  });

  Category copyWith({
    int? id,
    int? userId,
    String? name,
    String? description,
    String? imagePath,
  }) {
    return Category(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: int.tryParse('${json['id']}') ?? 0,
      userId: int.tryParse('${json['userid'] ?? json['userId'] ?? json['user_id']}'),
      name: '${json['name'] ?? ''}',
      description: json['description']?.toString(),
      imagePath: json['image']?.toString() ?? json['imgpath']?.toString(),
    );
  }
}
