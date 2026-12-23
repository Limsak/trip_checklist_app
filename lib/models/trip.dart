import 'checklist_item.dart';

class Trip {
  Trip({
    required this.id,
    required this.name,
    List<ChecklistItem>? items,
  }) : items = items ?? [];

  final String id;
  String name;
  final List<ChecklistItem> items;

  int get packedCount => items.where((item) => item.isPacked).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
        id: json['id'] as String,
        name: json['name'] as String,
        items: ((json['items'] as List<dynamic>?) ?? [])
            .map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}