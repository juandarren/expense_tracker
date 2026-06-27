import 'tag_model.dart';

class Expense {
  int? id;
  String title;
  double amount;
  int categoryId;
  String categoryName;
  String categoryIcon;
  String categoryColor;
  String date; // ISO 8601 format: yyyy-MM-dd
  String? note;
  List<Tag> tags;

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    this.categoryName = '',
    this.categoryIcon = '📁',
    this.categoryColor = '#6C63FF',
    required this.date,
    this.note,
    this.tags = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category_id': categoryId,
      'date': date,
      'note': note,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      title: map['title'],
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'],
      categoryName: map['category_name'] ?? '',
      categoryIcon: map['category_icon'] ?? '📁',
      categoryColor: map['category_color'] ?? '#6C63FF',
      date: map['date'],
      note: map['note'],
      tags: [],
    );
  }

  /// Factory khusus untuk parsing response dari PHP REST API
  /// (termasuk nested tags array)
  factory Expense.fromApiMap(Map<String, dynamic> map) {
    final rawTags = map['tags'] as List<dynamic>? ?? [];
    final tags = rawTags
        .map((t) => Tag.fromMap(t as Map<String, dynamic>))
        .toList();

    return Expense(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      categoryName: map['category_name'] as String? ?? '',
      categoryIcon: map['category_icon'] as String? ?? '📁',
      categoryColor: map['category_color'] as String? ?? '#6C63FF',
      date: map['date'] as String,
      note: map['note'] as String?,
      tags: tags,
    );
  }
}
