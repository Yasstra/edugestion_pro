import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/offline/offline_store.dart';
import '../../workspace/data/workspace_repository.dart';
import 'student.dart';

class StudentsRepository {
  static const _selectColumns =
      'id, first_name, last_name, registration, gender, birth_date, '
      'birth_place, admission_class, identity_reference, enrolled_on, '
      'guardian_name, guardian_relationship, guardian_phone, exit_on, '
      'exit_destination, photo_path';

  final SupabaseClient _client;

  StudentsRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  Future<List<Student>> fetchStudents({
    String? classId,
    int? limit,
    int? offset,
  }) async {
    if (!SupabaseConfig.isConfigured) return const [];
    final resolvedClassId = classId ?? await fetchActiveClassId();

    try {
      final query = _client
          .from('students')
          .select(_selectColumns)
          .eq('is_active', true)
          .eq('class_id', resolvedClassId)
          .order('last_name');

      if (limit != null) {
        query.range(offset ?? 0, (offset ?? 0) + limit - 1);
      }

      final response = await query;
      final rows = {
        for (final row in response as List<dynamic>)
          (row as Map<String, dynamic>)['id'] as String:
              Map<String, dynamic>.from(row),
      };
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'students',
      )) {
        final payload = operation['payload'] as Map<String, dynamic>;
        if (payload['class_id'] != resolvedClassId &&
            !rows.containsKey(payload['id'])) {
          continue;
        }
        if (operation['operation'] == 'upsert' ||
            operation['operation'] == 'update') {
          final id = (payload['id'] ?? operation['id']) as String?;
          if (id == null) continue;
          if (payload['is_active'] == false) {
            rows.remove(id);
          } else {
            rows[id] = {
              if (rows[id] != null) ...rows[id]!,
              ...payload,
              'id': id,
            };
          }
        }
      }
      final students = rows.values.map(Student.fromMap).toList();
      await OfflineStore.instance.writeJson(
        'students_$resolvedClassId',
        students
            .map((student) => {'id': student.id, ...student.toMap(resolvedClassId)})
            .toList(),
      );
      return students;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached =
          await OfflineStore.instance.readJson('students_$resolvedClassId')
              as List<dynamic>?;
      return cached == null
          ? const []
          : cached
                .map((row) => Student.fromMap(row as Map<String, dynamic>))
                .toList();
    }
  }

  Future<String> fetchActiveClassId() async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    return workspace.classId;
  }

  Future<bool> createStudent({
    String? classId,
    required String firstName,
    required String lastName,
    required String registration,
    required StudentGender gender,
    DateTime? birthDate,
    String birthPlace = '',
    String admissionClass = '',
    String identityReference = '',
    DateTime? enrolledOn,
    String guardianName = '',
    String guardianRelationship = '',
    String guardianPhone = '',
    String? photoPath,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      throw StateError('Supabase n’est pas configuré.');
    }

    final resolvedClassId = classId ?? await fetchActiveClassId();
    final payload = {
      'id': OfflineStore.instance.newLocalId(),
      'class_id': resolvedClassId,
      'first_name': firstName,
      'last_name': lastName,
      'registration': registration.isEmpty ? null : registration,
      'gender': gender == StudentGender.girl ? 'girl' : 'boy',
      ..._detailFields(
        birthDate: birthDate,
        birthPlace: birthPlace,
        admissionClass: admissionClass,
        identityReference: identityReference,
        enrolledOn: enrolledOn,
        guardianName: guardianName,
        guardianRelationship: guardianRelationship,
        guardianPhone: guardianPhone,
      ),
      'photo_path': photoPath,
    };
    var synced = true;
    try {
      await _client.from('students').upsert(payload, onConflict: 'id');
      await OfflineStore.instance.acknowledgeConflicts(
        'students',
        onConflict: 'id',
        keys: [
          {'id': payload['id']},
        ],
      );
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueUpsert(
        'students',
        payload,
        onConflict: 'id',
      );
      synced = false;
    }
    final cached =
        await OfflineStore.instance.readJson('students_$resolvedClassId')
            as List<dynamic>? ??
        [];
    final updated = [
      ...cached.where(
        (row) => (row as Map<String, dynamic>)['id'] != payload['id'],
      ),
      Map<String, dynamic>.from(payload)..remove('class_id'),
    ];
    await OfflineStore.instance.writeJson('students_$resolvedClassId', updated);
    return synced;
  }

  Future<bool> updateStudent({
    required String id,
    required String firstName,
    required String lastName,
    required String registration,
    required StudentGender gender,
    DateTime? birthDate,
    String birthPlace = '',
    String admissionClass = '',
    String identityReference = '',
    DateTime? enrolledOn,
    String guardianName = '',
    String guardianRelationship = '',
    String guardianPhone = '',
    DateTime? exitOn,
    String exitDestination = '',
    String? photoPath,
  }) async {
    final payload = {
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'registration': registration.isEmpty ? null : registration,
      'gender': gender == StudentGender.girl ? 'girl' : 'boy',
      ..._detailFields(
        birthDate: birthDate,
        birthPlace: birthPlace,
        admissionClass: admissionClass,
        identityReference: identityReference,
        enrolledOn: enrolledOn,
        guardianName: guardianName,
        guardianRelationship: guardianRelationship,
        guardianPhone: guardianPhone,
        exitOn: exitOn,
        exitDestination: exitDestination,
      ),
      'photo_path': photoPath,
    };
    var synced = true;
    try {
      await _client.from('students').update(payload).eq('id', id);
      await OfflineStore.instance.acknowledgeUpdate('students', id);
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueUpdate(
        'students',
        id: id,
        payload: payload,
      );
      synced = false;
    }
    final classId = await fetchActiveClassId();
    await _cacheStudent(classId, id, payload);
    return synced;
  }

  Future<bool> deleteStudent(String id) async {
    final payload = {'id': id, 'is_active': false};
    var synced = true;
    try {
      await _client.from('students').update({'is_active': false}).eq('id', id);
      await OfflineStore.instance.acknowledgeConflicts(
        'students',
        onConflict: 'id',
        keys: [
          {'id': id},
        ],
      );
      await OfflineStore.instance.acknowledgeUpdate('students', id);
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueUpdate(
        'students',
        id: id,
        payload: payload,
      );
      synced = false;
    }
    final classId = await fetchActiveClassId();
    await _cacheStudent(classId, id, payload, remove: true);
    return synced;
  }

  static String? _dateOrNull(DateTime? value) =>
      value?.toIso8601String().substring(0, 10);

  static String? _textOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Map<String, dynamic> _detailFields({
    DateTime? birthDate,
    String birthPlace = '',
    String admissionClass = '',
    String identityReference = '',
    DateTime? enrolledOn,
    String guardianName = '',
    String guardianRelationship = '',
    String guardianPhone = '',
    DateTime? exitOn,
    String exitDestination = '',
  }) => {
    'birth_date': _dateOrNull(birthDate),
    'birth_place': _textOrNull(birthPlace),
    'admission_class': _textOrNull(admissionClass),
    'identity_reference': _textOrNull(identityReference),
    'enrolled_on': _dateOrNull(enrolledOn),
    'guardian_name': _textOrNull(guardianName),
    'guardian_relationship': _textOrNull(guardianRelationship),
    'guardian_phone': _textOrNull(guardianPhone),
    'exit_on': _dateOrNull(exitOn),
    'exit_destination': _textOrNull(exitDestination),
  };

  Future<void> _cacheStudent(
    String classId,
    String id,
    Map<String, dynamic> payload, {
    bool remove = false,
  }) async {
    final key = 'students_$classId';
    final cached =
        await OfflineStore.instance.readJson(key) as List<dynamic>? ?? [];
    final students = <Map<String, dynamic>>[
      for (final item in cached)
        if ((item as Map<String, dynamic>)['id'] != id)
          Map<String, dynamic>.from(item),
    ];
    if (!remove) {
      final original = cached
          .whereType<Map<String, dynamic>>()
          .where((student) => student['id'] == id)
          .firstOrNull;
      students.add({if (original != null) ...original, ...payload});
    }
    await OfflineStore.instance.writeJson(key, students);
  }
}
