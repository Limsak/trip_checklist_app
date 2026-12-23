import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/trip.dart';
import '../state/trip_store.dart';
import 'checklist_screen.dart';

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