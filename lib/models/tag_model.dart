class Tag {
  int? id;
  String name;
  String color; // hex color string

  Tag({
    this.id,
    required this.name,
    required this.color,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
    };
  }

  factory Tag.fromMap(Map<String, dynamic> map) {
    return Tag(
      id: map['id'],
      name: map['name'],
      color: map['color'] ?? '#FF6B6B',
    );
  }

  @override
  String toString() => 'Tag(id: $id, name: $name)';
}
