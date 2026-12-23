import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/checklist_item.dart';
import '../models/trip.dart';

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