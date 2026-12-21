import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:gestion_classe_pro/core/offline/offline_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});

  final store = OfflineStore.instance;

  setUp(() async {
    await store.setUserScope(null);
    await (await SharedPreferences.getInstance()).clear();
    store.status.value = const OfflineSyncStatus();
  });

  test('separates cached classroom data between teacher accounts', () async {
    await store.setUserScope('teacher-a');
    await store.writeJson('students_class-1', [
      {'id': 'student-a'},
    ]);

    await store.setUserScope('teacher-b');
    expect(await store.readJson('students_class-1'), isNull);
    await store.writeJson('students_class-1', [
      {'id': 'student-b'},
    ]);

    await store.setUserScope('teacher-a');
    expect(
      (await store.readJson('students_class-1') as List).single['id'],
      'student-a',
    );
  });

  test('shows and synchronizes only the active account queue', () async {
    await store.setUserScope('teacher-a');
    await store.enqueueInsert('students', {'id': 'student-a'});

    await store.setUserScope('teacher-b');
    expect(await store.pendingOperations(table: 'students'), isEmpty);
    await store.enqueueInsert('students', {'id': 'student-b'});

    await store.setUserScope('teacher-a');
    expect(await store.pendingCount(), 1);
    expect(
      (await store.pendingOperations(table: 'students')).single['owner_id'],
      'teacher-a',
    );
    await store.setUserScope('teacher-b');
    expect(await store.pendingCount(), 1);
    expect(
      (await store.pendingOperations(table: 'students')).single['owner_id'],
      'teacher-b',
    );
  });

  test('preserves unassigned legacy operations without syncing them', () async {
    await store.setUserScope(null);
    await store.enqueueInsert('students', {'id': 'legacy-student'});

    await store.setUserScope('teacher-a');

    expect(await store.pendingOperations(table: 'students'), isEmpty);
    expect(store.status.value.pendingCount, 1);
    expect(store.status.value.lastError, contains('ne sont pas associées'));
    expect((await store.readJson('pending_operations') as List).length, 1);
  });

  test('creates stable-format UUIDs for offline records', () {
    final id = store.newLocalId();

    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test(
    'preserves queued upsert conflict keys and publishes pending count',
    () async {
      await store.enqueueUpsert('attendance', {
        'student_id': 'student-1',
        'attendance_date': '2026-10-02',
      }, onConflict: 'student_id,attendance_date');

      expect(await store.pendingCount(), 1);
      expect(store.status.value.pendingCount, 1);
      expect(store.status.value.hasPendingOperations, isTrue);
      expect(
        (await store.readJson('pending_operations') as List)
            .single['on_conflict'],
        'student_id,attendance_date',
      );
    },
  );

  test('keeps only the latest queued upsert for a conflict key', () async {
    await store.enqueueUpsert('attendance', {
      'student_id': 'student-1',
      'attendance_date': '2026-10-02',
      'status': 'present',
    }, onConflict: 'student_id,attendance_date');
    await store.enqueueUpsert('attendance', {
      'student_id': 'student-1',
      'attendance_date': '2026-10-02',
      'status': 'absent',
    }, onConflict: 'student_id,attendance_date');

    final pending = await store.pendingOperations(table: 'attendance');
    expect(pending, hasLength(1));
    expect(
      (pending.single['payload'] as Map<String, dynamic>)['status'],
      'absent',
    );
  });

  test(
    'keeps morning and evening attendance as separate queued records',
    () async {
      await store.enqueueUpsert('attendance', {
        'student_id': 'student-1',
        'attendance_date': '2026-10-02',
        'attendance_session': 'morning',
        'status': 'present',
      }, onConflict: 'student_id,attendance_date,attendance_session');
      await store.enqueueUpsert('attendance', {
        'student_id': 'student-1',
        'attendance_date': '2026-10-02',
        'attendance_session': 'evening',
        'status': 'absent',
      }, onConflict: 'student_id,attendance_date,attendance_session');

      final pending = await store.pendingOperations(table: 'attendance');
      expect(pending, hasLength(2));
      expect(
        pending
            .map(
              (operation) =>
                  (operation['payload']
                      as Map<String, dynamic>)['attendance_session'],
            )
            .toSet(),
        {'morning', 'evening'},
      );
    },
  );

  test(
    'acknowledges a successful online write over stale queued data',
    () async {
      await store.enqueueUpsert('attendance', {
        'student_id': 'student-1',
        'attendance_date': '2026-10-02',
        'status': 'present',
      }, onConflict: 'student_id,attendance_date');

      await store.acknowledgeConflicts(
        'attendance',
        onConflict: 'student_id,attendance_date',
        keys: [
          {'student_id': 'student-1', 'attendance_date': '2026-10-02'},
        ],
      );

      expect(await store.pendingCount(), 0);
      expect(store.status.value.hasPendingOperations, isFalse);
    },
  );

  test('persists updates with their target identifier', () async {
    await store.enqueueUpdate(
      'lesson_plans',
      id: 'plan-1',
      payload: {'id': 'plan-1', 'theme': 'Fractions'},
    );

    final pending = await store.pendingOperations(table: 'lesson_plans');
    expect(pending.single['operation'], 'update');
    expect(pending.single['id'], 'plan-1');
  });

  test('persists delete filters for deferred grade clearing', () async {
    await store.enqueueDelete(
      'grades',
      filters: {'assessment_id': 'assessment-1', 'student_id': 'student-1'},
    );

    final pending = await store.pendingOperations(table: 'grades');
    expect(pending.single['operation'], 'delete');
    expect(pending.single['filters'], {
      'assessment_id': 'assessment-1',
      'student_id': 'student-1',
    });
  });

  test('serializes concurrent enqueues without dropping operations', () async {
    await Future.wait([
      for (var i = 0; i < 20; i++)
        store.enqueueInsert('students', {'id': 'student-$i'}),
    ]);

    expect(await store.pendingCount(), 20);
    expect(store.status.value.pendingCount, 20);
  });
}
