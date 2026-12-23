// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/preferences_repository_impl.dart';
import '../../domain/entities/user_preferences.dart';
import '../../domain/repositories/preferences_repository.dart';

class PreferencesProvider extends ChangeNotifier {
  PreferencesProvider({PreferencesRepository? repository})
    : _repository = repository ?? PreferencesRepositoryImpl();

  final PreferencesRepository _repository;
  UserPreferences _preferences = const UserPreferences();
  bool _loading = false;
  bool _saving = false;
  bool _authenticated = false;
  int? _activeUserId;
  String _deviceThemeMode = 'system';
  String? _error;
  Future<void> _saveQueue = Future<void>.value();
  int? _pendingUserId;
  Map<String, dynamic>? _pendingPayload;

  UserPreferences get preferences => _preferences;
  ThemeMode get themeMode => switch (_preferences.themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  bool get loading => _loading;
  bool get saving => _saving;
  bool get authenticated => _authenticated;
  bool get hasPendingChanges => _pendingPayload != null;
  String? get error => _error;

  Future<void> initializeLocal() async {
    try {
      _preferences = await _repository.loadLocal();
      _deviceThemeMode = _preferences.themeMode;
    } catch (error) {
      _error = error.toString();
    }
    notifyListeners();
  }

  void onAuthenticationChanged({required bool authenticated, int? userId}) {
    if (_authenticated == authenticated && _activeUserId == userId) return;

    _authenticated = authenticated;
    _activeUserId = authenticated ? userId : null;
    _error = null;

    if (_pendingUserId != null && _pendingUserId != userId) {
      _pendingUserId = null;
      _pendingPayload = null;
    }

    if (authenticated && userId != null) {
      _preferences = UserPreferences(themeMode: _deviceThemeMode);
      _loading = true;
      notifyListeners();
      if (_pendingUserId == userId && _pendingPayload != null) {
        unawaited(_flushPendingOnLogin(userId));
      } else {
        unawaited(_restoreAccountPreferences(userId));
      }
      return;
    }

    _preferences = UserPreferences(themeMode: _deviceThemeMode);
    _loading = true;
    notifyListeners();
    unawaited(_restoreDevicePreferences());
  }

  Future<void> _restoreDevicePreferences() async {
    try {
      final local = await _repository.loadLocal();
      if (_authenticated) return;
      _deviceThemeMode = local.themeMode;
      _preferences = local;
      _error = null;
    } catch (error) {
      _error = error.toString();
    } finally {
      if (!_authenticated) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _flushPendingOnLogin(int userId) async {
    try {
      await _flushPendingChanges(userId);
      _error = null;
    } catch (error) {
      if (_authenticated && userId == _activeUserId) {
        _error = error.toString();
      }
    } finally {
      if (_authenticated && userId == _activeUserId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _restoreAccountPreferences(int userId) async {
    try {
      // Un cache corrompu ne doit jamais empêcher la récupération serveur.
      try {
        final local = await _repository.loadLocal(userId: userId);
        if (!_authenticated || userId != _activeUserId) return;
        _preferences = local.copyWith(themeMode: _deviceThemeMode);
        notifyListeners();
      } catch (error) {
        if (_authenticated && userId == _activeUserId) {
          _error = error.toString();
        }
      }

      Map<String, dynamic>? pendingPayload;
      try {
        pendingPayload = await _repository.loadPendingChanges(userId: userId);
      } catch (error) {
        _error = error.toString();
        await _repository.clearPendingChanges(userId: userId);
      }
      if (!_authenticated || userId != _activeUserId) return;

      if (pendingPayload != null && pendingPayload.isNotEmpty) {
        _pendingUserId = userId;
        _pendingPayload = pendingPayload;
        await _flushPendingOnLogin(userId);
        return;
      }

      final remote = await _repository.loadRemote();
      if (!_authenticated || userId != _activeUserId) return;
      _preferences = remote.copyWith(themeMode: _deviceThemeMode);
      await _repository.saveLocal(_preferences, userId: userId);
      _error = null;
    } catch (error) {
      if (_authenticated && userId == _activeUserId) {
        _error = error.toString();
      }
    } finally {
      if (_authenticated && userId == _activeUserId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Le thème est une préférence de l'appareil, indépendante du compte.
  /// Il ne doit ni être envoyé à l'API ni être remplacé par une autre session.
  Future<void> setThemeMode(String mode) async {
    if (!const {'system', 'light', 'dark'}.contains(mode)) {
      throw ArgumentError.value(mode, 'mode', 'Mode de thème invalide.');
    }
    if (_deviceThemeMode == mode) return;

    final previousMode = _deviceThemeMode;
    _deviceThemeMode = mode;
    _preferences = _preferences.copyWith(themeMode: mode);
    _error = null;
    _saving = true;
    notifyListeners();

    try {
      await _repository.saveLocal(UserPreferences(themeMode: mode));
    } catch (error) {
      _deviceThemeMode = previousMode;
      _preferences = _preferences.copyWith(themeMode: previousMode);
      rethrow;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> setNotificationPreference(String eventKey, bool enabled) async {
    const allowedKeys = {
      'listing_updates',
      'favorite_availability',
      'visit_requests',
      'visit_updates',
      'platform_announcements',
      'messages',
    };
    if (!allowedKeys.contains(eventKey)) {
      throw ArgumentError.value(
        eventKey,
        'eventKey',
        'Préférence de notification inconnue.',
      );
    }
    if (!_authenticated || _activeUserId == null) {
      throw StateError(
        'Connectez-vous pour modifier les préférences de notifications.',
      );
    }

    final updated = switch (eventKey) {
      'listing_updates' => _preferences.copyWith(listingUpdates: enabled),
      'favorite_availability' => _preferences.copyWith(
        favoriteAvailability: enabled,
      ),
      'visit_requests' => _preferences.copyWith(visitRequests: enabled),
      'visit_updates' => _preferences.copyWith(visitUpdates: enabled),
      'platform_announcements' => _preferences.copyWith(
        platformAnnouncements: enabled,
      ),
      'messages' => _preferences.copyWith(messages: enabled),
      _ => _preferences,
    };

    await _update(updated, {
      'notifications': {eventKey: enabled},
    });
  }

  Future<void> retrySync() async {
    if (!_authenticated) return;
    final userId = _activeUserId;
    if (_pendingUserId == userId && _pendingPayload != null) {
      _loading = true;
      _error = null;
      notifyListeners();
      try {
        await _flushPendingChanges(userId);
      } catch (error) {
        if (userId == _activeUserId) _error = error.toString();
      } finally {
        if (userId == _activeUserId) {
          _loading = false;
          notifyListeners();
        }
      }
      return;
    }
    await _loadRemote(userId);
  }

  Future<void> _loadRemote(int? userId) async {
    if (userId == null) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final remote = await _repository.loadRemote();
      if (!_authenticated || userId != _activeUserId) return;
      _preferences = remote.copyWith(themeMode: _deviceThemeMode);
      await _repository.saveLocal(_preferences, userId: userId);
    } catch (error) {
      if (userId == _activeUserId) _error = error.toString();
    } finally {
      if (userId == _activeUserId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _update(
    UserPreferences updated,
    Map<String, dynamic> payload,
  ) async {
    final previousPreferences = _preferences;
    final previousPendingUserId = _pendingUserId;
    final previousPendingPayload = _copyPayload(_pendingPayload);
    final userId = _authenticated ? _activeUserId : null;

    _preferences = updated;
    _error = null;
    _saving = true;
    notifyListeners();

    try {
      await _repository.saveLocal(updated, userId: userId);
      if (userId != null) {
        await _mergePendingPayload(userId, payload);
        await _flushPendingChanges(userId);
      }
    } catch (error) {
      if (error is PreferencesRejectedException) {
        _preferences = previousPreferences;
        _pendingUserId = previousPendingUserId;
        _pendingPayload = previousPendingPayload;
        if (userId != null) {
          if (_pendingUserId == userId && _pendingPayload != null) {
            await _repository.savePendingChanges(
              userId: userId,
              payload: _pendingPayload!,
            );
          } else {
            await _repository.clearPendingChanges(userId: userId);
          }
        }
        await _repository.saveLocal(previousPreferences, userId: userId);
      }
      _error = error.toString();
      rethrow;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Map<String, dynamic>? _copyPayload(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    return {
      for (final entry in payload.entries)
        entry.key: entry.key == 'notifications' && entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : entry.value,
    };
  }

  Future<void> _mergePendingPayload(
    int userId,
    Map<String, dynamic> payload,
  ) async {
    if (_pendingUserId != userId) {
      _pendingUserId = userId;
      _pendingPayload = {};
    }
    for (final entry in payload.entries) {
      if (entry.key == 'notifications' && entry.value is Map) {
        final current = Map<String, dynamic>.from(
          _pendingPayload?['notifications'] as Map? ?? const {},
        );
        current.addAll(Map<String, dynamic>.from(entry.value as Map));
        _pendingPayload!['notifications'] = current;
      } else {
        _pendingPayload![entry.key] = entry.value;
      }
    }
    await _repository.savePendingChanges(
      userId: userId,
      payload: _pendingPayload!,
    );
  }

  Future<void> _flushPendingChanges(int? userId) async {
    if (userId == null || !_authenticated || _pendingPayload == null) return;

    _saveQueue = _saveQueue.catchError((Object _) {}).then((_) async {
      if (!_authenticated ||
          userId != _activeUserId ||
          userId != _pendingUserId ||
          _pendingPayload == null) {
        return;
      }

      final payload = Map<String, dynamic>.from(_pendingPayload!);
      final saved = await _repository.saveRemote(payload);
      if (!_authenticated || userId != _activeUserId) return;

      _preferences = saved.copyWith(themeMode: _deviceThemeMode);
      await _repository.saveLocal(_preferences, userId: userId);
      if (_pendingPayload != null && _samePayload(_pendingPayload!, payload)) {
        await _repository.clearPendingChanges(userId: userId);
        _pendingPayload = null;
        _pendingUserId = null;
      }
    });

    await _saveQueue;
  }

  bool _samePayload(Map<String, dynamic> current, Map<String, dynamic> sent) {
    if (current.length != sent.length) return false;
    for (final entry in sent.entries) {
      final currentValue = current[entry.key];
      if (entry.value is Map && currentValue is Map) {
        if (!_samePayload(
          Map<String, dynamic>.from(currentValue),
          Map<String, dynamic>.from(entry.value as Map),
        )) {
          return false;
        }
      } else if (currentValue != entry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    final repository = _repository;
    if (repository is PreferencesRepositoryImpl) repository.close();
    super.dispose();
  }
}
