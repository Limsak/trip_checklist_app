import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/trip_store.dart';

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