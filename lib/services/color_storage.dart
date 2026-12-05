import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'color_manager.dart';

class ColorStorage {
  static final ColorStorage instance = ColorStorage._();

  ColorStorage._();

  static const String storageKey = 'little_notes_color_preferences_v1';

  final ColorManager manager = ColorManager.instance;

  SharedPreferences? _preferences;

  bool _initialized = false;

  Future<void> _saveQueue = Future.value();

  bool get isInitialized => _initialized;

  // INITIALIZE STORAGE

  Future<void> initialize() async {
    if (_initialized) return;

    _preferences = await SharedPreferences.getInstance();

    await load();

    manager.addListener(_onColorsChanged);

    _initialized = true;
  }

  // AUTOMATICALLY SAVE CHANGES

  void _onColorsChanged() {
    save();
  }

  // SAVE COLOR PREFERENCES

  Future<void> save() {
    final snapshot = jsonEncode(manager.toJson());

    _saveQueue = _saveQueue.then((_) async {
      try {
        final preferences =
            _preferences ?? await SharedPreferences.getInstance();

        final success = await preferences.setString(storageKey, snapshot);

        if (!success) {
          debugPrint('Color preferences could not be saved.');
        }
      } catch (error) {
        debugPrint('Color storage error: $error');
      }
    });

    return _saveQueue;
  }

  // LOAD SAVED COLOR PREFERENCES

  Future<void> load() async {
    try {
      final preferences = _preferences ?? await SharedPreferences.getInstance();

      final savedData = preferences.getString(storageKey);

      if (savedData == null) return;

      final decoded = jsonDecode(savedData);

      if (decoded is Map<String, dynamic>) {
        manager.restore(decoded);
      }
    } catch (error) {
      debugPrint('Could not restore colors: $error');
    }
  }
}
