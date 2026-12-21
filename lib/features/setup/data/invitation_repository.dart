import 'package:supabase_flutter/supabase_flutter.dart';

/// Invitations d'enseignants (migration 026).
class InvitationRepository {
  InvitationRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Direction : genere un code d'invitation.
  Future<String> createInvitation({int maxUses = 10, int validDays = 7}) async {
    final code = await _client.rpc(
      'create_school_invitation',
      params: {'p_max_uses': maxUses, 'p_valid_days': validDays},
    );
    return code as String;
  }

  /// Enseignant : rejoint l'ecole avec un code.
  Future<void> joinWithCode(String code) async {
    try {
      await _client.rpc(
        'join_school_with_code',
        params: {'p_code': code.trim()},
      );
    } on PostgrestException catch (error) {
      if (error.message.contains('invitation_invalid')) {
        throw StateError('Code invalide, expire ou deja utilise.');
      }
      if (error.message.contains('workspace_already_configured')) {
        throw StateError('Ce compte appartient deja a une ecole.');
      }
      rethrow;
    }
  }
}
