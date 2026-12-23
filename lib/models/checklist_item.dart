class ChecklistItem {
  ChecklistItem({
    required this.id,
    required this.title,
    this.category = 'Other',
    this.isPacked = false,
  });

  final String id;
  final String title;
  final String category;
  bool isPacked;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'isPacked': isPacked,
      };

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as String,
        title: json['title'] as String,
        category: (json['category'] as String?) ?? 'Other',
        isPacked: (json['isPacked'] as bool?) ?? false,
      );
}