import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => TripStore()..load(),
      child: const TripChecklistApp(),
    ),
  );
}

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
      home: const TripsScreen(),
    );
  }
}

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

class TripStore extends ChangeNotifier {
  static const _tripsKey = 'trip_checklist_trips_v1';
  static const _legacyItemsKey = 'trip_checklist_items_v1';

  List<Trip> _trips = [];
  bool _isLoading = true;

  List<Trip> get trips => List.unmodifiable(_trips);
  bool get isLoading => _isLoading;

  static List<ChecklistItem> _defaultItems() => [
        ChecklistItem(
          id: 'default_1',
          title: 'Passport & copies',
          category: 'Documents',
        ),
        ChecklistItem(
          id: 'default_2',
          title: 'Digital eSIM',
          category: 'Tech',
        ),
        ChecklistItem(
          id: 'default_3',
          title: 'Power bank & cable',
          category: 'Tech',
        ),
        ChecklistItem(
          id: 'default_4',
          title: 'Touch n Go card',
          category: 'Documents',
        ),
        ChecklistItem(
          id: 'default_5',
          title: 'Travel adapter',
          category: 'Tech',
        ),
      ];

  Trip? tripById(String id) {
    for (final trip in _trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawTrips = prefs.getString(_tripsKey);

    if (rawTrips != null) {
      final decoded = jsonDecode(rawTrips) as List<dynamic>;
      _trips = decoded
          .map((e) => Trip.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      final legacyRaw = prefs.getString(_legacyItemsKey);
      List<ChecklistItem> initialItems;
      if (legacyRaw != null) {
        final decoded = jsonDecode(legacyRaw) as List<dynamic>;
        initialItems = decoded
            .map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        initialItems = _defaultItems();
      }
      _trips = [
        Trip(
          id: 'trip_default',
          name: 'My Trip',
          items: initialItems,
        ),
      ];
      await _persist();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_trips.map((e) => e.toJson()).toList());
    await prefs.setString(_tripsKey, encoded);
  }

  Future<void> addTrip(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _trips.add(
      Trip(
        id: 'trip_${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
        items: _defaultItems(),
      ),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> renameTrip(String tripId, String newName) async {
    final trip = tripById(tripId);
    final trimmed = newName.trim();
    if (trip == null || trimmed.isEmpty) return;
    trip.name = trimmed;
    notifyListeners();
    await _persist();
  }

  Future<void> duplicateTrip(String tripId) async {
    final source = tripById(tripId);
    if (source == null) return;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final clonedItems = source.items
        .asMap()
        .entries
        .map(
          (entry) => ChecklistItem(
            id: 'item_${stamp}_${entry.key}',
            title: entry.value.title,
            category: entry.value.category,
            isPacked: false,
          ),
        )
        .toList();

    _trips.add(
      Trip(
        id: 'trip_$stamp',
        name: '${source.name} (Copy)',
        items: clonedItems,
      ),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> removeTripAt(int index) async {
    _trips.removeAt(index);
    notifyListeners();
    await _persist();
  }

  Future<void> insertTripAt(int index, Trip trip) async {
    _trips.insert(index, trip);
    notifyListeners();
    await _persist();
  }

  Future<void> addItem(
    String tripId,
    String title, {
    String category = 'Other',
  }) async {
    final trip = tripById(tripId);
    final trimmed = title.trim();
    if (trip == null || trimmed.isEmpty) return;
    trip.items.add(
      ChecklistItem(
        id: 'item_${DateTime.now().microsecondsSinceEpoch}',
        title: trimmed,
        category: category,
      ),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> toggleItem(String tripId, String itemId, bool isPacked) async {
    final trip = tripById(tripId);
    if (trip == null) return;
    for (final item in trip.items) {
      if (item.id == itemId) {
        item.isPacked = isPacked;
        break;
      }
    }
    notifyListeners();
    await _persist();
  }

  Future<void> resetTripItems(String tripId) async {
    final trip = tripById(tripId);
    if (trip == null) return;
    for (final item in trip.items) {
      item.isPacked = false;
    }
    notifyListeners();
    await _persist();
  }

  Future<ChecklistItem?> removeItemAt(String tripId, int index) async {
    final trip = tripById(tripId);
    if (trip == null || index < 0 || index >= trip.items.length) return null;
    final removed = trip.items.removeAt(index);
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> insertItemAt(String tripId, int index, ChecklistItem item) async {
    final trip = tripById(tripId);
    if (trip == null) return;
    trip.items.insert(index, item);
    notifyListeners();
    await _persist();
  }
}

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  final TextEditingController _tripController = TextEditingController();

  @override
  void dispose() {
    _tripController.dispose();
    super.dispose();
  }

  void _showAddTripDialog() {
    _tripController.clear();
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151520),
          title: const Text('New Trip'),
          content: TextField(
            controller: _tripController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. Kuala Lumpur, Tokyo',
            ),
            onSubmitted: (_) => _createTrip(dialogContext),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => _createTrip(dialogContext),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
              ),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  void _createTrip(BuildContext dialogContext) {
    final name = _tripController.text.trim();
    if (name.isEmpty) return;
    context.read<TripStore>().addTrip(name);
    Navigator.pop(dialogContext);
  }

  void _showRenameTripDialog(Trip trip) {
    _tripController.text = trip.name;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF151520),
          title: const Text('Rename Trip'),
          content: TextField(
            controller: _tripController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Trip name',
            ),
            onSubmitted: (_) => _submitRenameTrip(dialogContext, trip.id),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => _submitRenameTrip(dialogContext, trip.id),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _submitRenameTrip(BuildContext dialogContext, String tripId) {
    final name = _tripController.text.trim();
    if (name.isEmpty) return;
    context.read<TripStore>().renameTrip(tripId, name);
    Navigator.pop(dialogContext);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TripStore>();

    return Scaffold(
      appBar: AppBar(title: const Text('My Trips')),
      body: store.isLoading
          ? const Center(child: CircularProgressIndicator())
          : store.trips.isEmpty
              ? const Center(
                  child: Text('No trips yet. Tap + to create one.'),
                )
              : ListView.separated(
                  itemCount: store.trips.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Color(0xFF151520)),
                  itemBuilder: (context, index) {
                    final trip = store.trips[index];
                    return Dismissible(
                      key: ValueKey(trip.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        color: Colors.red.shade900,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        final removedTrip = trip;
                        store.removeTripAt(index);
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('Removed "${removedTrip.name}"'),
                              backgroundColor: const Color(0xFF151520),
                              action: SnackBarAction(
                                label: 'Undo',
                                textColor: const Color(0xFF8B5CF6),
                                onPressed: () =>
                                    store.insertTripAt(index, removedTrip),
                              ),
                            ),
                          );
                      },
                      child: ListTile(
                        title: Text(
                          trip.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${trip.packedCount} of ${trip.items.length} packed',
                          style: const TextStyle(color: Color(0xFF8B5CF6)),
                        ),
                        trailing: PopupMenuButton<String>(
                          color: const Color(0xFF151520),
                          onSelected: (action) async {
                            if (action == 'rename') {
                              _showRenameTripDialog(trip);
                            } else if (action == 'duplicate') {
                              await store.duplicateTrip(trip.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text('Duplicated "${trip.name}"'),
                                    backgroundColor: const Color(0xFF151520),
                                  ),
                                );
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'rename', child: Text('Rename')),
                            PopupMenuItem(
                              value: 'duplicate',
                              child: Text('Duplicate'),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ChecklistScreen(tripId: trip.id),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTripDialog,
        backgroundColor: const Color(0xFF8B5CF6),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.tripId});

  final String tripId;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  static const _filterCategories = [
    'All',
    'Documents',
    'Tech',
    'Clothes',
    'Toiletries',
    'Other',
  ];
  static const _itemCategories = [
    'Documents',
    'Tech',
    'Clothes',
    'Toiletries',
    'Other',
  ];

  final TextEditingController _controller = TextEditingController();
  String _selectedFilter = 'All';
  bool _remainingOnly = false;
  String _selectedAddCategory = 'Other';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showAddItemDialog() {
    _controller.clear();
    _selectedAddCategory =
        _selectedFilter == 'All' ? 'Other' : _selectedFilter;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF151520),
              title: const Text('Add Packing Item'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Sunglasses, Hoodie',
                    ),
                    onSubmitted: (_) => _addItem(dialogContext),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAddCategory,
                    dropdownColor: const Color(0xFF151520),
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _itemCategories
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => _selectedAddCategory = value);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => _addItem(dialogContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                  ),
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addItem(BuildContext dialogContext) {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    context.read<TripStore>().addItem(
          widget.tripId,
          text,
          category: _selectedAddCategory,
        );
    Navigator.pop(dialogContext);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TripStore>();
    final trip = store.tripById(widget.tripId);

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checklist')),
        body: const Center(child: Text('Trip not found.')),
      );
    }

    final visibleEntries = trip.items
        .asMap()
        .entries
        .where((entry) {
          final matchesCategory = _selectedFilter == 'All' ||
              entry.value.category == _selectedFilter;
          final matchesRemaining = !_remainingOnly || !entry.value.isPacked;
          return matchesCategory && matchesRemaining;
        })
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(trip.name),
        actions: [
          IconButton(
            tooltip: 'Reset packed items',
            icon: const Icon(Icons.restart_alt),
            onPressed: trip.packedCount == 0
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        backgroundColor: const Color(0xFF151520),
                        title: const Text('Reset checklist?'),
                        content: Text(
                          'Uncheck all ${trip.packedCount} packed items in "${trip.name}"?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF8B5CF6),
                            ),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await context.read<TripStore>().resetTripItems(trip.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('All items unmarked'),
                            backgroundColor: Color(0xFF151520),
                          ),
                        );
                    }
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Packing progress', style: TextStyle(fontSize: 16)),
                Text(
                  '${trip.packedCount} of ${trip.items.length} packed',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _filterCategories.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return FilterChip(
                    label: const Text('Remaining'),
                    selected: _remainingOnly,
                    selectedColor:
                        const Color(0xFF8B5CF6).withValues(alpha: 0.28),
                    checkmarkColor: Colors.white,
                    side: BorderSide(
                      color: _remainingOnly
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF151520),
                    ),
                    onSelected: (value) =>
                        setState(() => _remainingOnly = value),
                  );
                }

                final category = _filterCategories[index - 1];
                final isSelected = _selectedFilter == category;
                return FilterChip(
                  label: Text(category),
                  selected: isSelected,
                  selectedColor: const Color(0xFF8B5CF6).withValues(alpha: 0.28),
                  checkmarkColor: Colors.white,
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFF151520),
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = category),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFF151520)),
          Expanded(
            child: visibleEntries.isEmpty
                ? Center(
                    child: Text(
                      _remainingOnly
                          ? 'No remaining items in "$_selectedFilter".'
                          : 'No items in "$_selectedFilter".',
                    ),
                  )
                : ListView.builder(
                    itemCount: visibleEntries.length,
                    itemBuilder: (context, index) {
                      final entry = visibleEntries[index];
                      final originalIndex = entry.key;
                      final item = entry.value;
                      return Dismissible(
                        key: ValueKey(item.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          color: Colors.red.shade900,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          final removed = item;
                          store.removeItemAt(widget.tripId, originalIndex);
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('Removed "${removed.title}"'),
                                backgroundColor: const Color(0xFF151520),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: const Color(0xFF8B5CF6),
                                  onPressed: () => store.insertItemAt(
                                    widget.tripId,
                                    originalIndex,
                                    removed,
                                  ),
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
                          subtitle: Text(
                            item.category,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                          value: item.isPacked,
                          onChanged: (value) => store.toggleItem(
                            widget.tripId,
                            item.id,
                            value ?? false,
                          ),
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