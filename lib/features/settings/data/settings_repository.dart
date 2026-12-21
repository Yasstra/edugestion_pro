import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../workspace/data/workspace_repository.dart';

class CurrentSettings {
  const CurrentSettings({
    required this.teacherId,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.matricule = '',
    this.phoneRecoveryVerified = false,
    required this.schoolId,
    required this.schoolName,
    required this.district,
    this.region = '',
    this.province = '',
    this.commune = '',
    this.ceb = '',
    required this.schoolAddress,
    required this.schoolPhone,
    required this.directorName,
    required this.motto,
    required this.schoolLogoPath,
    required this.schoolLogoUrl,
    required this.className,
    required this.classLevel,
    required this.yearLabel,
    this.isSchoolAdmin = false,
  });

  final String teacherId;
  final String firstName;
  final String lastName;
  final String phone;
  final String matricule;
  final bool phoneRecoveryVerified;
  final String schoolId;
  final String schoolName;
  final String district;
  final String region;
  final String province;
  final String commune;
  final String ceb;
  final String schoolAddress;
  final String schoolPhone;
  final String directorName;
  final String motto;
  final String? schoolLogoPath;
  final String? schoolLogoUrl;
  final String className;
  final String classLevel;
  final String yearLabel;
  final bool isSchoolAdmin;

  String get effectiveCeb => ceb.isNotEmpty ? ceb : district;

  String get territorialHierarchy {
    final parts = <String>[];
    if (region.isNotEmpty) parts.add('DREPPNF : $region');
    if (province.isNotEmpty) parts.add('DPEPPNF : $province');
    if (effectiveCeb.isNotEmpty) parts.add('CEB : $effectiveCeb');
    return parts.join('  •  ');
  }

  String get teacherName =>
      [firstName, lastName].where((part) => part.trim().isNotEmpty).join(' ');
}

class SettingsRepository {
  const SettingsRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<CurrentSettings> fetchCurrentSettings() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    final profile = await _client
        .from('profiles')
        .select('first_name,last_name,phone,matricule,school_id,role')
        .eq('id', userId)
        .maybeSingle();

    final schoolId = (profile?['school_id'] as String?) ?? '';
    final school = schoolId.isEmpty
        ? null
        : await _client
              .from('schools')
              .select(
                'id,name,district,address,phone,director_name,motto,logo_path,logo_url,region,province,commune,ceb',
              )
              .eq('id', schoolId)
              .maybeSingle();
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();

    return CurrentSettings(
      teacherId: userId,
      firstName: (profile?['first_name'] as String?) ?? '',
      lastName: (profile?['last_name'] as String?) ?? '',
      phone: (profile?['phone'] as String?) ?? '',
      matricule: (profile?['matricule'] as String?) ?? '',
      phoneRecoveryVerified: _client.auth.currentUser?.phoneConfirmedAt != null &&
          _client.auth.currentUser?.phone == (profile?['phone'] as String?),
      schoolId: schoolId,
      schoolName: (school?['name'] as String?) ?? '',
      district: (school?['district'] as String?) ?? '',
      region: (school?['region'] as String?) ?? '',
      province: (school?['province'] as String?) ?? '',
      commune: (school?['commune'] as String?) ?? '',
      ceb: (school?['ceb'] as String?) ?? (school?['district'] as String?) ?? '',
      schoolAddress: (school?['address'] as String?) ?? '',
      schoolPhone: (school?['phone'] as String?) ?? '',
      directorName: (school?['director_name'] as String?) ?? '',
      motto: (school?['motto'] as String?) ?? '',
      schoolLogoPath: school?['logo_path'] as String?,
      schoolLogoUrl: school?['logo_url'] as String?,
      className: workspace.className,
      classLevel: workspace.level,
      yearLabel: workspace.yearLabel,
      isSchoolAdmin: profile?['role'] == 'admin',
    );
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
    required String matricule,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');

    await _client
        .from('profiles')
        .update({
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'phone': phone.trim().isEmpty ? null : phone.trim(),
          'matricule': matricule.trim().isEmpty ? null : matricule.trim(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  Future<void> startPhoneRecoveryVerification(String phone) async {
    await _client.auth.updateUser(UserAttributes(phone: phone));
  }

  Future<void> finishPhoneRecoveryVerification({
    required String phone,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.phoneChange,
    );
  }

  Future<void> updateSchool({
    required String schoolName,
    required String district,
    required String address,
    required String phone,
    required String directorName,
    required String motto,
    String? region,
    String? province,
    String? commune,
    String? ceb,
  }) async {
    final schoolId = await _currentSchoolId();
    final effectiveCebVal = (ceb != null && ceb.trim().isNotEmpty)
        ? ceb.trim()
        : district.trim();

    await _client
        .from('schools')
        .update({
          'name': schoolName.trim(),
          'district': district.trim().isEmpty ? null : district.trim(),
          'address': address.trim().isEmpty ? null : address.trim(),
          'phone': phone.trim().isEmpty ? null : phone.trim(),
          'director_name': directorName.trim().isEmpty
              ? null
              : directorName.trim(),
          'motto': motto.trim().isEmpty ? null : motto.trim(),
          'region': region != null && region.trim().isNotEmpty ? region.trim() : null,
          'province': province != null && province.trim().isNotEmpty ? province.trim() : null,
          'commune': commune != null && commune.trim().isNotEmpty ? commune.trim() : null,
          'ceb': effectiveCebVal.isEmpty ? null : effectiveCebVal,
        })
        .eq('id', schoolId);
  }

  Future<void> uploadSchoolLogo(Uint8List bytes) async {
    if (bytes.isEmpty) throw ArgumentError('Le fichier image est vide.');
    if (bytes.length > 4 * 1024 * 1024) {
      throw ArgumentError('Le logo ne doit pas dépasser 4 Mo.');
    }
    final schoolId = await _currentSchoolId();
    final path = '$schoolId/logo.jpg';
    await _client.storage
        .from('school-logos')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    await _client
        .from('schools')
        .update({
          'logo_path': path,
          'logo_url': _client.storage.from('school-logos').getPublicUrl(path),
        })
        .eq('id', schoolId);
  }

  Future<void> removeSchoolLogo(String? path) async {
    final schoolId = await _currentSchoolId();
    await _client
        .from('schools')
        .update({'logo_path': null, 'logo_url': null})
        .eq('id', schoolId);
    if (path != null && path.isNotEmpty) {
      await _client.storage.from('school-logos').remove([path]);
    }
  }

  Future<Uint8List?> downloadSchoolLogo(String? path) async {
    if (path == null || path.isEmpty) return null;
    return _client.storage.from('school-logos').download(path);
  }

  Future<String> _currentSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Aucun utilisateur connecté.');
    final profile = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .maybeSingle();
    final schoolId = profile?['school_id'] as String?;
    if (schoolId == null || schoolId.isEmpty) {
      throw StateError('Aucune école active pour cet utilisateur.');
    }
    return schoolId;
  }
}
