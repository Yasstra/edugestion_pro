import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/offline/connectivity_service.dart';
import '../../core/offline/offline_store.dart';
import '../../core/theme/app_theme.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/workspace/data/active_workspace.dart';
import '../../features/workspace/data/workspace_repository.dart';

/// Fournit le client Supabase configuré.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Fournit le repository d'authentification.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return const AuthRepository();
});

/// Fournit le flux des états d'authentification (utilisateur connecté ou non).
final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client.auth.onAuthStateChange;
});

/// Fournit la session courante (nullable).
final currentSessionProvider = Provider<Session?>((ref) {
  final auth = ref.watch(supabaseClientProvider).auth;
  return auth.currentSession;
});

/// Fournit l'utilisateur connecté actuel (nullable).
final currentUserProvider = Provider<User?>((ref) {
  final auth = ref.watch(supabaseClientProvider).auth;
  return auth.currentUser;
});

/// Fournit le workspace (classe active) de l'utilisateur.
final activeWorkspaceProvider = FutureProvider<ActiveWorkspace>((ref) {
  return WorkspaceRepository().fetchActiveWorkspace();
});

/// Fournit la liste des workspaces disponibles.
final availableWorkspacesProvider =
    FutureProvider<List<ActiveWorkspace>>((ref) {
  return WorkspaceRepository().fetchAvailableWorkspaces();
});

/// Fournit l'instance du magasin hors-ligne (singleton).
final offlineStoreProvider = Provider<OfflineStore>((ref) {
  return OfflineStore.instance;
});

/// Fournit le statut de synchronisation hors-ligne.
final offlineSyncStatusProvider = StreamProvider<OfflineSyncStatus>((ref) {
  final store = ref.watch(offlineStoreProvider);
  return store.statusChanges;
});

/// Fournit le flux de connectivité (online/offline).
final connectivityProvider = StreamProvider<bool>((ref) {
  return ConnectivityService.instance.onlineChanges;
});

/// Indicateur si Supabase est configuré.
final supabaseConfiguredProvider = Provider<bool>((ref) {
  return const String.fromEnvironment('SUPABASE_URL', defaultValue: '')
      .isNotEmpty;
});

/// Fournit le mode de thème actuel (system par défaut).
final themeModeProvider = StateProvider<ThemeMode>((ref) {
  return ThemeMode.system;
});

/// Fournit le ThemeData selon le mode sélectionné.
final themeDataProvider = Provider<ThemeData>((ref) {
  final mode = ref.watch(themeModeProvider);
  switch (mode) {
    case ThemeMode.dark:
      return AppTheme.dark;
    case ThemeMode.light:
      return AppTheme.light;
    case ThemeMode.system:
      return AppTheme.light; // Le système gérera via ThemeMode.system dans MaterialApp
  }
});
