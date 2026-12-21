import 'package:supabase_flutter/supabase_flutter.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.isAdmin,
    this.phone = '',
  });

  final String id;
  final String name;
  final bool isAdmin;
  final String phone;
}

class SchoolClassSummary {
  const SchoolClassSummary({
    required this.id,
    required this.name,
    required this.level,
    this.teacherId,
  });

  final String id;
  final String name;
  final String level;
  final String? teacherId;
}

class InvitationSummary {
  const InvitationSummary({
    required this.code,
    required this.expiresAt,
    required this.uses,
    required this.maxUses,
    required this.revoked,
  });

  final String code;
  final DateTime expiresAt;
  final int uses;
  final int maxUses;
  final bool revoked;

  bool get isActive =>
      !revoked && uses < maxUses && expiresAt.isAfter(DateTime.now());
}

/// Gestion de l'ecole par la direction (role admin).
class SchoolAdminRepository {
  SchoolAdminRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Aucun utilisateur connecte.');
    return id;
  }

  Future<Map<String, dynamic>?> _profile() => _client
      .from('profiles')
      .select('role, school_id')
      .eq('id', _userId)
      .maybeSingle();

  Future<bool> isAdmin() async {
    final profile = await _profile();
    return profile?['role'] == 'admin' && profile?['school_id'] != null;
  }

  Future<List<StaffMember>> fetchStaff() async {
    final rows = await _client
        .from('profiles')
        .select('id, first_name, last_name, phone, role')
        .order('last_name');
    return (rows as List).map((raw) {
      final row = raw as Map<String, dynamic>;
      final name =
          '${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'.trim();
      return StaffMember(
        id: row['id'] as String,
        name: name.isEmpty ? 'Compte sans nom' : name,
        isAdmin: row['role'] == 'admin',
        phone: row['phone'] as String? ?? '',
      );
    }).toList();
  }

  Future<List<SchoolClassSummary>> fetchClasses() async {
    final rows = await _client
        .from('classes')
        .select('id, name, level, teacher_id, school_years!inner(is_active)')
        .eq('school_years.is_active', true)
        .order('name');
    return (rows as List).map((raw) {
      final row = raw as Map<String, dynamic>;
      return SchoolClassSummary(
        id: row['id'] as String,
        name: row['name'] as String? ?? '',
        level: row['level'] as String? ?? '',
        teacherId: row['teacher_id'] as String?,
      );
    }).toList();
  }

  Future<void> createClass({
    required String name,
    required String level,
    String? teacherId,
  }) async {
    final profile = await _profile();
    final schoolId = profile?['school_id'] as String?;
    if (profile?['role'] != 'admin' || schoolId == null) {
      throw StateError('Action reservee a la direction.');
    }
    final year = await _client
        .from('school_years')
        .select('id')
        .eq('school_id', schoolId)
        .eq('is_active', true)
        .maybeSingle();
    if (year == null) throw StateError('Aucune annee scolaire active.');
    await _client.from('classes').insert({
      'school_id': schoolId,
      'school_year_id': year['id'],
      'name': name.trim(),
      'level': level.trim(),
      'teacher_id': teacherId,
    });
  }

  Future<void> assignTeacher(String classId, String? teacherId) async {
    await _client
        .from('classes')
        .update({'teacher_id': teacherId})
        .eq('id', classId);
  }

  Future<List<InvitationSummary>> fetchInvitations() async {
    final rows = await _client
        .from('school_invitations')
        .select('code, expires_at, uses, max_uses, revoked_at')
        .order('created_at', ascending: false)
        .limit(20);
    return (rows as List).map((raw) {
      final row = raw as Map<String, dynamic>;
      return InvitationSummary(
        code: row['code'] as String,
        expiresAt: DateTime.parse(row['expires_at'] as String),
        uses: row['uses'] as int? ?? 0,
        maxUses: row['max_uses'] as int? ?? 1,
        revoked: row['revoked_at'] != null,
      );
    }).toList();
  }

  Future<String> createInvitation({int maxUses = 10, int validDays = 7}) async {
    final code = await _client.rpc(
      'create_school_invitation',
      params: {'p_max_uses': maxUses, 'p_valid_days': validDays},
    );
    return code as String;
  }

  Future<void> revokeInvitation(String code) =>
      _client.rpc('revoke_school_invitation', params: {'p_code': code});
}
