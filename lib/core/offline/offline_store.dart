import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OfflineSyncStatus {
  const OfflineSyncStatus({
    this.pendingCount = 0,
    this.isSyncing = false,
    this.lastError,
  });

  final int pendingCount;
  final bool isSyncing;
  final String? lastError;

  bool get hasPendingOperations => pendingCount > 0;
}

class OfflineStore {
  OfflineStore._();

  static final instance = OfflineStore._();
  static const _keyStorageName = 'gestion_classe_pro_offline_key_v1';
  static const _encryptedMarker = '_gcp_encrypted_cache';
  static final _cipher = AesGcm.with256bits();
  static const _secureStorage = FlutterSecureStorage();

  SharedPreferences? _preferences;
  Future<SecretKey>? _secretKeyFuture;
  Future<void> _queueTail = Future<void>.value();
  Future<void>? _syncFuture;
  String? _userId;
  final status = ValueNotifier(const OfflineSyncStatus());

  Stream<OfflineSyncStatus> get statusChanges =>
      Stream<OfflineSyncStatus>.multi((controller) {
        void emitStatus() => controller.add(status.value);
        status.addListener(emitStatus);
        emitStatus();
        controller.onCancel = () => status.removeListener(emitStatus);
      });

  String newLocalId() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0'));
    final value = hex.join();
    return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
        '${value.substring(12, 16)}-${value.substring(16, 20)}-'
        '${value.substring(20)}';
  }

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  /// Keeps cached school data isolated when a device is shared.
  Future<void> setUserScope(String? userId) async {
    await _withQueueLock(() async {
      if (_userId == userId) return;
      _userId = userId;
      final pending = await _readPending();
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  String _storageKey(String key) =>
      _userId == null || key == 'pending_operations'
      ? key
      : 'gcp_user_${_userId}_$key';

  int _ownedPendingCount(Iterable<dynamic> pending) => pending
      .whereType<Map<String, dynamic>>()
      .where((item) => item['owner_id'] == _userId)
      .length;

  int _orphanedPendingCount(Iterable<dynamic> pending) => _userId == null
      ? 0
      : pending
            .whereType<Map<String, dynamic>>()
            .where((item) => item['owner_id'] == null)
            .length;

  int _visiblePendingCount(Iterable<dynamic> pending) =>
      _ownedPendingCount(pending) + _orphanedPendingCount(pending);

  String? _orphanedPendingWarning(Iterable<dynamic> pending) =>
      _orphanedPendingCount(pending) == 0
          ? null
          : 'Des saisies hors ligne anciennes ne sont pas associées à ce compte. '
                'Elles ne seront pas synchronisées automatiquement.';

  bool _isManagedKey(String key) {
    if (key == _keyStorageName) return false; // clé de chiffrement partagée (conservée)
    if (key == 'pending_operations') return true;
    if (key.startsWith('gcp_user_')) return true;
    return _isOfflineStoreKey(key);
  }

  /// Efface toutes les données hors-ligne (cache + file d'attente) pour isoler
  /// les comptes sur un appareil partagé. À appeler avant chaque déconnexion.
  Future<void> wipe() async {
    await _withQueueLock(() async {
      final prefs = await _prefs;
      final keys = prefs.getKeys().toList();
      for (final key in keys) {
        if (_isManagedKey(key)) await prefs.remove(key);
      }
      _userId = null;
      status.value = const OfflineSyncStatus();
    });
  }


  /// Encrypt legacy plaintext cache entries before the app begins using them.
  Future<void> initialize() async {
    final prefs = await _prefs;
    await _secretKey;
    for (final key in prefs.getKeys().toList()) {
      if (!_isOfflineStoreKey(key)) continue;
      if (prefs.get(key) is! String) continue;
      final raw = prefs.getString(key);
      if (raw == null) continue;
      final value = jsonDecode(raw);
      if (!_isEncrypted(value)) await writeJson(key, value);
    }
  }

  bool _isOfflineStoreKey(String key) =>
      key == 'active_workspace' ||
      key == 'pending_operations' ||
      key.startsWith('active_workspace_selection_') ||
      key.startsWith('available_workspaces_') ||
      key.startsWith('students_') ||
      key.startsWith('attendance_') ||
      key.startsWith('dashboard_') ||
      key.startsWith('lesson_plans_') ||
      key.startsWith('assessments_') ||
      key.startsWith('grades_');

  Future<void> writeJson(String key, Object value) async {
    final prefs = await _prefs;
    final storageKey = _storageKey(key);
    final secretBox = await _cipher.encrypt(
      utf8.encode(jsonEncode(value)),
      secretKey: await _secretKey,
    );
    final encoded = jsonEncode({
      _encryptedMarker: 1,
      'nonce': base64Encode(secretBox.nonce),
      'ciphertext': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    });
    final saved = await prefs.setString(storageKey, encoded);
    if (!saved) {
      throw StateError('Impossible d’enregistrer les données locales.');
    }
  }

  Future<dynamic> readJson(String key) async {
    final raw = (await _prefs).getString(_storageKey(key));
    if (raw == null) return null;
    final value = jsonDecode(raw);
    if (!_isEncrypted(value)) {
      await writeJson(key, value);
      return value;
    }

    final envelope = value as Map<String, dynamic>;
    final secretBox = SecretBox(
      base64Decode(envelope['ciphertext'] as String),
      nonce: base64Decode(envelope['nonce'] as String),
      mac: Mac(base64Decode(envelope['mac'] as String)),
    );
    final clearText = await _cipher.decrypt(
      secretBox,
      secretKey: await _secretKey,
    );
    return jsonDecode(utf8.decode(clearText));
  }

  bool _isEncrypted(dynamic value) =>
      value is Map<String, dynamic> && value[_encryptedMarker] == 1;

  Future<SecretKey> get _secretKey =>
      _secretKeyFuture ??= _loadOrCreateSecretKey();

  Future<SecretKey> _loadOrCreateSecretKey() async {
    final storedKey = await _secureStorage.read(key: _keyStorageName);
    if (storedKey != null) {
      final keyBytes = base64Decode(storedKey);
      if (keyBytes.length != 32) {
        throw StateError('La clé de chiffrement locale est invalide.');
      }
      return SecretKey(keyBytes);
    }

    final key = await _cipher.newSecretKey();
    final keyBytes = await key.extractBytes();
    await _secureStorage.write(
      key: _keyStorageName,
      value: base64Encode(keyBytes),
    );
    return SecretKey(keyBytes);
  }

  Future<void> enqueueInsert(String table, Map<String, dynamic> payload) async {
    await _enqueue('insert', table, payload);
  }

  Future<void> enqueueUpsert(
    String table,
    Map<String, dynamic> payload, {
    String? onConflict,
  }) async {
    await _enqueue('upsert', table, payload, onConflict: onConflict);
  }

  Future<void> enqueueUpdate(
    String table, {
    required String id,
    required Map<String, dynamic> payload,
  }) async {
    await _withQueueLock(() async {
      final pending = await _readPending();
      pending.add({
        'operation': 'update',
        'table': table,
        'id': id,
        'payload': payload,
        if (_userId != null) 'owner_id': _userId,
      });
      await _writePending(pending);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  Future<void> enqueueDelete(
    String table, {
    required Map<String, dynamic> filters,
  }) async {
    await _withQueueLock(() async {
      final pending = await _readPending();
      pending.add({
        'operation': 'delete',
        'table': table,
        'filters': filters,
        if (_userId != null) 'owner_id': _userId,
      });
      await _writePending(pending);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  Future<void> acknowledgeConflicts(
    String table, {
    required String onConflict,
    required List<Map<String, dynamic>> keys,
  }) async {
    await _withQueueLock(() async {
      final pending = await _readPending();
      final columns = onConflict.split(',').map((column) => column.trim());
      pending.removeWhere((item) {
        if (item is! Map<String, dynamic> || item['table'] != table) {
          return false;
        }
        final operation = item['operation'];
        final candidate = operation == 'delete'
            ? item['filters'] as Map<String, dynamic>
            : operation == 'upsert' && item['on_conflict'] == onConflict
            ? item['payload'] as Map<String, dynamic>
            : null;
        if (item['owner_id'] != _userId || candidate == null) return false;
        return keys.any(
          (key) => columns.every((column) => candidate[column] == key[column]),
        );
      });
      await _writePending(pending);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  Future<void> acknowledgeUpdate(String table, String id) async {
    await _withQueueLock(() async {
      final pending = await _readPending();
      pending.removeWhere(
        (item) =>
            item is Map<String, dynamic> &&
            item['operation'] == 'update' &&
            item['table'] == table &&
            item['owner_id'] == _userId &&
            item['id'] == id,
      );
      await _writePending(pending);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  Future<void> _enqueue(
    String operation,
    String table,
    Map<String, dynamic> payload, {
    String? onConflict,
  }) {
    return _withQueueLock(() async {
      final pending = await _readPending();
      final entry = {
        'operation': operation,
        'table': table,
        'payload': payload,
        if (_userId != null) 'owner_id': _userId,
        if (onConflict != null) 'on_conflict': onConflict,
      };
      if (operation == 'upsert' && onConflict != null) {
        final conflictColumns = onConflict
            .split(',')
            .map((column) => column.trim())
            .toList();
        pending.removeWhere((item) {
          if (item is! Map<String, dynamic> ||
              item['operation'] != 'upsert' ||
              item['table'] != table ||
              item['owner_id'] != _userId ||
              item['on_conflict'] != onConflict) {
            return false;
          }
          final previous = item['payload'] as Map<String, dynamic>;
          return conflictColumns.every(
            (column) => previous[column] == payload[column],
          );
        });
      }
      pending.add(entry);
      await _writePending(pending);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending),
      );
    });
  }

  Future<int> pendingCount() async => (await pendingOperations()).length;

  Future<List<Map<String, dynamic>>> pendingOperations({String? table}) async {
    return _withQueueLock(() async {
      final pending = await _readPending();
      return [
        for (final item in pending)
          if (item is Map<String, dynamic> &&
              item['owner_id'] == _userId &&
              (table == null || item['table'] == table))
            Map<String, dynamic>.from(item),
      ];
    });
  }

  Future<void> refreshStatus() async {
    await _withQueueLock(() async {
      final pending = await _readPending();
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: status.value.isSyncing,
        lastError: _orphanedPendingWarning(pending) ?? status.value.lastError,
      );
    });
  }

  Future<void> syncPending(SupabaseClient client) {
    return _syncFuture ??= _syncPending(client).whenComplete(() {
      _syncFuture = null;
    });
  }

  dynamic _withAttendanceSession(dynamic item) {
    if (item is! Map<String, dynamic> ||
        item['table'] != 'attendance' ||
        item['operation'] != 'upsert') {
      return item;
    }
    final payload = item['payload'];
    if (payload is! Map<String, dynamic> ||
        payload.containsKey('attendance_session')) {
      return item;
    }
    return {
      ...item,
      'payload': {...payload, 'attendance_session': 'day'},
      'on_conflict': 'student_id,attendance_date,attendance_session',
    };
  }

  Future<void> _syncPending(SupabaseClient client) async {
    final activeUserId = _userId;
    if (activeUserId == null || client.auth.currentUser?.id != activeUserId) {
      return;
    }
    await _withQueueLock(() async {
      final pending = await _readPending();
      if (pending.isEmpty) {
        status.value = const OfflineSyncStatus();
        return;
      }

      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(pending),
        isSyncing: true,
        lastError: _orphanedPendingWarning(pending),
      );
      final remaining = <dynamic>[];
      String? lastError;
      var failed = false;
      for (final queued in pending) {
        if (queued is! Map<String, dynamic> ||
            queued['owner_id'] != activeUserId) {
          remaining.add(queued);
          continue;
        }
        if (failed || client.auth.currentUser?.id != activeUserId) {
          remaining.add(queued);
          continue;
        }
        final item = _withAttendanceSession(queued);
        try {
          final request = client.from(item['table'] as String);
          if (item['operation'] == 'delete') {
            await request.delete().match(
              Map<String, Object>.from(item['filters'] as Map),
            );
          } else if (item['operation'] == 'update') {
            await request
                .update(item['payload'] as Map<String, dynamic>)
                .eq('id', item['id'] as String);
          } else if (item['operation'] == 'upsert') {
            final onConflict = item['on_conflict'] as String?;
            await request.upsert(
              item['payload'] as Map<String, dynamic>,
              onConflict: onConflict,
            );
          } else {
            await request.insert(item['payload'] as Map<String, dynamic>);
          }
        } catch (error) {
          remaining.add(queued);
          lastError = error.toString();
          failed = true;
        }
      }

      await _writePending(remaining);
      status.value = OfflineSyncStatus(
        pendingCount: _visiblePendingCount(remaining),
        lastError: lastError ?? _orphanedPendingWarning(remaining),
      );
    });
  }

  Future<List<dynamic>> _readPending() async =>
      await readJson('pending_operations') as List<dynamic>? ?? [];

  Future<void> _writePending(List<dynamic> pending) =>
      writeJson('pending_operations', pending);

  Future<T> _withQueueLock<T>(Future<T> Function() action) {
    final result = _queueTail.then((_) => action());
    _queueTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }
}
