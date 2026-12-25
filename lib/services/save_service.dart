import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_models.dart';

/// Persists Escape The City save data locally with SharedPreferences.
class SaveService {
  SaveService([SharedPreferences? prefs]) : _prefs = prefs;

  static const _key = 'escape_the_city.save.v1';
  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<SaveData> load() async {
    final prefs = await _instance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const SaveData();
    try {
      return SaveData.fromJson(raw);
    } on FormatException {
      return const SaveData();
    }
  }

  Future<void> save(SaveData data) async {
    final prefs = await _instance();
    await prefs.setString(_key, data.toJson());
  }

  Future<void> reset() async {
    final prefs = await _instance();
    await prefs.remove(_key);
  }
}
