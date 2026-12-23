import 'package:supabase_flutter/supabase_flutter.dart';

/// Paramètres de l'école (adresse, téléphone, ville, directeur).
class SchoolSettingsRepository {
  const SchoolSettingsRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> updateSchoolSettings({
    required String schoolId,
    String? address,
    String? phone,
    String? city,
    String? directorName,
    String? dreppnf,
    String? dpeppnf,
    String? ceb,
  }) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    await _client
        .from('schools')
        .update({
          if (address != null) 'address': address,
          if (phone != null) 'phone': phone,
          if (city != null) 'city': city,
          if (directorName != null) 'director_name': directorName,
          if (dreppnf != null) 'dreppnf': dreppnf,
          if (dpeppnf != null) 'dpeppnf': dpeppnf,
          if (ceb != null) 'ceb': ceb,
        })
        .eq('id', schoolId);
  }
}
