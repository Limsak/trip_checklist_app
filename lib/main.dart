import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TripChecklistApp());

class TripChecklistApp extends StatelessWidget {
  const TripChecklistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Trip Checklist',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF8B5CF6),
          surface: Color(0xFF151520),
          onSurface: Color(0xFFF5F5F7),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0A0F),
          foregroundColor: Color(0xFFF5F5F7),
          elevation: 0,
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF8B5CF6);
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
        ),
        useMaterial3: true,
      ),
      home: const ChecklistScreen(),
    );
  }
}

class ChecklistItem {
  ChecklistItem({
    required this.id,
    required this.title,
    this.isPacked = false,
  });

  final String id;
  final String title;
  bool isPacked;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'isPacked': isPacked,
      };

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as String,
        title: json['title'] as String,
        isPacked: (json['isPacked'] as bool?) ?? false,
      );
}

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key});

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  static const _storageKey = 'trip_checklist_items_v1';

  final TextEditingController _controller = TextEditingController();
  List<ChecklistItem> _items = [];
  bool _isLoading = true;

  static final List<ChecklistItem> _defaultItems = [
    ChecklistItem(id: 'default_1', title: 'Passport & copies'),
    ChecklistItem(id: 'default_2', title: 'Digital eSIM'),
    ChecklistItem(id: 'default_3', title: 'Power bank & cable'),
    ChecklistItem(id: 'default_4', title: 'Touch n Go card'),
    ChecklistItem(id: 'default_5', title: 'Travel adapter'),
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw == null) {
      _items = _defaultItems
          .map((e) =>
              ChecklistItem(id: e.id, title: e.title, isPacked: e.isPacked))
          .toList();
      await _saveItems();
    } else {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _items = decoded
          .map((entry) =>
              ChecklistItem.fromJson(entry as Map<String, dynamic>))
          .toList();
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  void _showAddItemDialog() {
    _controller.clear();
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151520),
          title: const Text('Add Packing Item'),
          content: TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. Sunglasses, Hoodie',
            ),
            onSubmitted: (_) => _addItem(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: _addItem,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
              ),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _addItem() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final newItem = ChecklistItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: text,
    );
    setState(() => _items.add(newItem));
    _saveItems();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final packedCount = _items.where((item) => item.isPacked).length;

    return Scaffold(
      appBar: AppBar(title: const Text('My Trip Checklist')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Packing progress',
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        '$packedCount of${_items.length} packed',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B5CF6),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFF151520)),
                Expanded(
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          color: Colors.red.shade900,
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          final removed = _items.removeAt(index);
                          setState(() {});
                          _saveItems();
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('Removed "${removed.title}"'),
                                backgroundColor: const Color(0xFF151520),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: const Color(0xFF8B5CF6),
                                  onPressed: () {
                                    setState(
                                        () => _items.insert(index, removed));
                                    _saveItems();
                                  },
                                ),
                              ),
                            );
                        },
                        child: CheckboxListTile(
                          title: Text(
                            item.title,
                            style: TextStyle(
                              decoration: item.isPacked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          value: item.isPacked,
                          onChanged: (value) {
                            setState(() => item.isPacked = value ?? false);
                            _saveItems();
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddItemDialog,
        backgroundColor: const Color(0xFF8B5CF6),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}