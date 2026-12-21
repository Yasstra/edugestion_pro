import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/supabase/supabase_config.dart';
import 'core/offline/offline_store.dart';
import 'core/offline/connectivity_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  await OfflineStore.instance.initialize();
  if (SupabaseConfig.isConfigured) {
    final client = Supabase.instance.client;
    await OfflineStore.instance.setUserScope(client.auth.currentUser?.id);
    client.auth.onAuthStateChange.listen((authState) async {
      final userId = authState.session?.user.id;
      await OfflineStore.instance.setUserScope(userId);
      if (userId != null) await OfflineStore.instance.syncPending(client);
    });
    ConnectivityService.instance.onlineChanges.listen((online) {
      if (online) {
        OfflineStore.instance.syncPending(client);
      }
    });
    if (client.auth.currentUser != null) {
      await OfflineStore.instance.syncPending(client);
    }
  }
  runApp(const GestionClasseProApp());
}
