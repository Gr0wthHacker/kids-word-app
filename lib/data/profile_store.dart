import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile.dart';

/// Key-value backend so tests can use memory.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);
  final SharedPreferences _prefs;
  static Future<PrefsStore> open() async => PrefsStore(await SharedPreferences.getInstance());
  @override
  Future<String?> read(String key) async => _prefs.getString(key);
  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<void> remove(String key) async => data.remove(key);
}

/// Saves profiles and settings. Every save writes a backup copy first, and loads fall back
/// to the backup when the main copy is missing or corrupted.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._kv);

  static const int maxProfiles = 4;
  static const _kProfiles = 'profiles.v1';
  static const _kSettings = 'settings.v1';
  static const _kActive = 'active.v1';

  final KeyValueStore _kv;
  final List<ChildProfile> profiles = [];
  AppSettings settings = AppSettings();
  String? _activeId;

  ChildProfile? get active {
    for (final p in profiles) {
      if (p.id == _activeId) return p;
    }
    return null;
  }

  Future<void> load() async {
    profiles
      ..clear()
      ..addAll(await _readList(_kProfiles));
    final s = await _readMap(_kSettings);
    if (s != null) settings = AppSettings.fromJson(s);
    _activeId = await _kv.read(_kActive);
    notifyListeners();
  }

  Future<List<ChildProfile>> _readList(String key) async {
    for (final k in [key, '$key.bak']) {
      final raw = await _kv.read(k);
      if (raw == null) continue;
      try {
        final list = jsonDecode(raw) as List;
        return [for (final j in list) ChildProfile.fromJson((j as Map).cast<String, dynamic>())];
      } catch (e) {
        debugPrint('Profile data at $k unreadable: $e');
      }
    }
    return [];
  }

  Future<Map<String, dynamic>?> _readMap(String key) async {
    for (final k in [key, '$key.bak']) {
      final raw = await _kv.read(k);
      if (raw == null) continue;
      try {
        return (jsonDecode(raw) as Map).cast<String, dynamic>();
      } catch (_) {}
    }
    return null;
  }

  Future<void> _writeSafely(String key, String value) async {
    await _kv.write('$key.bak', value);
    await _kv.write(key, value);
  }

  Future<void> save() async {
    await _writeSafely(_kProfiles, jsonEncode([for (final p in profiles) p.toJson()]));
    await _writeSafely(_kSettings, jsonEncode(settings.toJson()));
    if (_activeId != null) await _kv.write(_kActive, _activeId!);
    notifyListeners();
  }

  Future<ChildProfile> addProfile({required String name, required String avatar, required AgeBand ageBand}) async {
    if (profiles.length >= maxProfiles) {
      throw StateError('At most $maxProfiles profiles');
    }
    final id = 'p${DateTime.now().microsecondsSinceEpoch}';
    final p = ChildProfile(id: id, name: name.trim().isEmpty ? 'Reader' : name.trim(), avatar: avatar, ageBand: ageBand);
    profiles.add(p);
    _activeId = id;
    await save();
    return p;
  }

  Future<void> select(ChildProfile p) async {
    _activeId = p.id;
    await _kv.write(_kActive, p.id);
    notifyListeners();
  }

  Future<void> deleteProfile(ChildProfile p) async {
    profiles.removeWhere((x) => x.id == p.id);
    if (_activeId == p.id) _activeId = profiles.isEmpty ? null : profiles.first.id;
    await save();
  }

  Future<void> resetProgress(ChildProfile p) async {
    final i = profiles.indexWhere((x) => x.id == p.id);
    if (i < 0) return;
    profiles[i] = ChildProfile(id: p.id, name: p.name, avatar: p.avatar, ageBand: p.ageBand, settings: p.settings);
    await save();
  }
}
