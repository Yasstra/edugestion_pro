import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';

class GestionClasseProApp extends StatefulWidget {
  const GestionClasseProApp({super.key});

  @override
  State<GestionClasseProApp> createState() => _GestionClasseProAppState();
}

class _GestionClasseProAppState extends State<GestionClasseProApp> {
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initLinks();
  }

  Future<void> _initLinks() async {
    final initialLink = await _appLinks.getInitialLink();
    if (_isResetPasswordLink(initialLink) && mounted) {
      appRouter.go('/reset-password');
    }

    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      if (_isResetPasswordLink(uri) && mounted) {
        appRouter.go('/reset-password');
      }
    });
  }

  bool _isResetPasswordLink(Uri? uri) =>
      uri != null &&
      uri.scheme == 'gestionclassepro' &&
      uri.host == 'reset-password';

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp.router(
        title: 'Gestion Classe Pro',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        routerConfig: appRouter,
      ),
    );
  }
}
