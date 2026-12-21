import 'package:supabase_flutter/supabase_flutter.dart';

class SchoolSetupRepository {
  const SchoolSetupRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> createInitialSetup({
    required String schoolName,
    required String district,
    required String yearLabel,
    required DateTime startsOn,
    required DateTime endsOn,
    required String className,
    required String level,
    String? region,
    String? province,
    String? commune,
    String? ceb,
  }) async {
    if (_client.auth.currentUser?.id == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    final effectiveCeb = (ceb != null && ceb.trim().isNotEmpty)
        ? ceb.trim()
        : district.trim();

    await _client.rpc(
      'create_initial_workspace',
      params: {
        'p_school_name': schoolName,
        'p_district': district.isNotEmpty ? district : effectiveCeb,
        'p_year_label': yearLabel,
        'p_starts_on': _date(startsOn),
        'p_ends_on': _date(endsOn),
        'p_class_name': className,
        'p_level': level,
        if (region != null && region.trim().isNotEmpty)
          'p_region': region.trim(),
        if (province != null && province.trim().isNotEmpty)
          'p_province': province.trim(),
        if (commune != null && commune.trim().isNotEmpty)
          'p_commune': commune.trim(),
        if (effectiveCeb.isNotEmpty)
          'p_ceb': effectiveCeb,
      },
    );
  }

  String _date(DateTime value) => value.toIso8601String().substring(0, 10);
}
