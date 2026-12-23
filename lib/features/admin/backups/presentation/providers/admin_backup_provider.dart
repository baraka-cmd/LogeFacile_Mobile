import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/admin_backup.dart';
import '../../domain/repositories/admin_backup_repository.dart';
import '../../data/repositories/admin_backup_repository_impl.dart';

class AdminBackupProvider extends ChangeNotifier {
  AdminBackupProvider({AdminBackupRepository? repository})
    : _repository = repository ?? AdminBackupRepositoryImpl();

  final AdminBackupRepository _repository;
  BackupOverview? _overview;
  BackupSchedule? _schedule;
  List<AdminBackup> _backups = const [];
  BackupRestoration? _activeRestoration;
  bool _isLoading = false;
  bool _isSavingSchedule = false;
  bool _isCreating = false;
  bool _refreshing = false;
  int _currentPage = 1;
  int _lastPage = 1;
  int _backupTotal = 0;
  String? _errorMessage;
  String? _actionMessage;

  BackupOverview? get overview => _overview;
  BackupSchedule? get schedule => _schedule;
  List<AdminBackup> get backups => _backups;
  BackupRestoration? get activeRestoration => _activeRestoration;
  bool get isLoading => _isLoading;
  bool get isSavingSchedule => _isSavingSchedule;
  bool get isCreating => _isCreating;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get backupTotal => _backupTotal;
  String? get errorMessage => _errorMessage;
  String? get actionMessage => _actionMessage;
  bool get hasActiveOperations =>
      _backups.any((backup) => backup.isActive || backup.verificationStatus == 'pending' || backup.verificationStatus == 'running') ||
      (_activeRestoration?.isActive ?? false);

  Future<void> load({bool showLoading = true, int? page}) async {
    if (_refreshing) return;
    final requestedPage = page ?? _currentPage;
    _refreshing = true;
    if (showLoading && _overview == null) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }
    try {
      final results = await Future.wait<Object>([
        _repository.getOverview(),
        _repository.getBackups(page: requestedPage),
      ]);
      _overview = results[0] as BackupOverview;
      _schedule = _overview!.schedule;
      final history = results[1] as BackupHistoryPage;
      _backups = history.items;
      _currentPage = history.currentPage;
      _lastPage = history.lastPage;
      _backupTotal = history.total;
      _errorMessage = null;
      _actionMessage = null;
    } catch (error) {
      _errorMessage = _friendlyError(error);
    } finally {
      _isLoading = false;
      _refreshing = false;
      notifyListeners();
    }
  }

  Future<bool> create({required String name, required String scope}) async {
    _isCreating = true;
    _actionMessage = null;
    _errorMessage = null;
    notifyListeners();
    try {
      final backup = await _repository.create(
        name: name,
        scope: scope,
        idempotencyKey: const Uuid().v4(),
      );
      _currentPage = 1;
      _backups = [backup, ..._backups.where((item) => item.uuid != backup.uuid)];
      _actionMessage = 'Sauvegarde mise en file. Son statut passera à terminée après création et vérification.';
      unawaited(load(showLoading: false));
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      return false;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  Future<bool> verify(String uuid) async {
    try {
      await _repository.verify(uuid);
      _backups = _backups.map((item) => item.uuid == uuid
          ? item.copyWith(verificationStatus: 'pending')
          : item).toList();
      _actionMessage = 'Vérification mise en file.';
      notifyListeners();
      unawaited(load(showLoading: false));
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete(String uuid) async {
    try {
      await _repository.delete(uuid);
      _backups = _backups.where((item) => item.uuid != uuid).toList();
      if (_backups.isEmpty && _currentPage > 1) _currentPage--;
      _actionMessage = 'Sauvegarde supprimée.';
      notifyListeners();
      unawaited(load(showLoading: false));
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<File?> download(String uuid) async {
    try {
      final file = await _repository.download(uuid);
      _actionMessage = 'Archive chiffrée enregistrée dans le stockage privé de l’appareil.';
      notifyListeners();
      return file;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return null;
    }
  }

  Future<bool> restoreIsolated({required String uuid, required String reason}) async {
    try {
      _activeRestoration = await _repository.restoreIsolated(uuid: uuid, reason: reason);
      _actionMessage = 'Test de restauration isolée mis en file. La base de production ne sera pas modifiée.';
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  Future<void> pollActiveOperations() async {
    if (_activeRestoration case final restoration? when restoration.isActive) {
      try {
        _activeRestoration = await _repository.getRestoration(restoration.operationId);
        if (_activeRestoration?.status == 'completed') {
          _actionMessage = 'Restauration de test terminée et contrôlée dans une base isolée.';
        } else if (_activeRestoration?.status == 'failed') {
          _errorMessage = _activeRestoration?.errorMessage ?? 'Le test de restauration a échoué.';
        }
      } catch (_) {
        // Keep the last operation state and retry on the next refresh interval.
      }
    }
    await load(showLoading: false);
  }

  Future<bool> updateSchedule(BackupSchedule schedule) async {
    _isSavingSchedule = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _schedule = await _repository.updateSchedule(schedule);
      _actionMessage = 'Planification et rétention mises à jour.';
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      return false;
    } finally {
      _isSavingSchedule = false;
      notifyListeners();
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('Connection refused')) {
      return 'Connexion à l’API impossible. Vérifiez le serveur et le tunnel USB.';
    }
    if (text.contains('403')) return 'Cette action nécessite une permission administrative dédiée.';
    if (text.contains('409')) return 'Une opération est en cours ou cette action n’est pas compatible avec son état.';
    return 'L’opération a échoué. Vérifiez votre accès puis réessayez.';
  }
}
