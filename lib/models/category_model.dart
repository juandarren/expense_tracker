class Category {
  int? id;
  String name;
  String icon; // emoji or icon name
  String color; // hex color string

  Category({
    this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
      icon: map['icon'] ?? '📁',
      color: map['color'] ?? '#6C63FF',
    );
  }

  @override
  String toString() => 'Category(id: $id, name: $name)';
}
