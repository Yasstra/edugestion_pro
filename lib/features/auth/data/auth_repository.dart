import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';

class AuthRepository {
  const AuthRepository();

  SupabaseClient get _client => Supabase.instance.client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  Future<bool> hasSchool() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    final profile = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .maybeSingle();
    return profile?['school_id'] != null;
  }

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String matricule,
    required String phone,
    required String email,
    required String password,
  }) async {
    await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'first_name': firstName,
        'last_name': lastName,
        'matricule': matricule.trim(),
        'phone': phone.trim(),
      },
    );
  }

  Future<void> sendPasswordRecoveryEmail(String email) =>
      _client.auth.resetPasswordForEmail(
        email,
        redirectTo: _passwordRecoveryRedirect,
      );

  Future<void> startPhoneRecovery(String phone) => _client.auth.signInWithOtp(
    phone: phone,
    shouldCreateUser: false,
  );

  Future<void> finishPhoneRecovery({
    required String phone,
    required String token,
    required String newPassword,
  }) async {
    await _client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> finishEmailRecovery(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  String get _passwordRecoveryRedirect {
    if (Uri.base.scheme == 'http' || Uri.base.scheme == 'https') {
      return Uri.base.resolve('/reset-password').toString();
    }
    return 'gestionclassepro://reset-password';
  }

  Future<void> signOut() async {
    await OfflineStore.instance.wipe();
    await _client.auth.signOut();
  }
}
