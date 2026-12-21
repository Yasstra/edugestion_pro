import 'package:flutter/material.dart';

import '../../auth/data/auth_repository.dart';
import '../data/settings_repository.dart';
import 'school_profile_editor_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _repository = const SettingsRepository();
  late Future<CurrentSettings> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = _repository.fetchCurrentSettings();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CurrentSettings>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Impossible de charger les paramètres : ${snapshot.error}',
              ),
            ),
          );
        }
        final settings = snapshot.data!;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(
                  settings.teacherName.isEmpty
                      ? 'Enseignant'
                      : settings.teacherName,
                ),
                subtitle: Text(
                  '${settings.schoolName}\n${settings.className} • ${settings.yearLabel}',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('École'),
                    subtitle: Text(
                      !settings.isSchoolAdmin
                          ? 'Modification réservée à la direction'
                          : settings.schoolName.isEmpty
                          ? 'À configurer'
                          : settings.schoolName,
                    ),
                    trailing: Icon(
                      settings.isSchoolAdmin
                          ? Icons.edit_outlined
                          : Icons.lock_outline,
                    ),
                    onTap: settings.isSchoolAdmin
                        ? () => _openSchoolProfile(context, settings)
                        : null,
                  ),
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Rattachement territorial'),
                    subtitle: Text(
                      settings.territorialHierarchy.isNotEmpty
                          ? settings.territorialHierarchy
                          : (settings.effectiveCeb.isNotEmpty
                                ? 'CEB : ${settings.effectiveCeb}'
                                : 'À configurer'),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.class_outlined),
                    title: const Text('Classe active'),
                    subtitle: Text(
                      settings.className.isEmpty
                          ? 'À configurer'
                          : settings.className,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Année scolaire'),
                    subtitle: Text(
                      settings.yearLabel.isEmpty
                          ? 'À configurer'
                          : settings.yearLabel,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Profil enseignant'),
                    subtitle: Text(
                      settings.phone.isEmpty
                          ? 'Téléphone non renseigné'
                          : settings.phone,
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editProfile(context, settings),
                  ),
                ],
              ),
            ),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Matricule professionnel'),
                    subtitle: Text(
                      settings.matricule.isEmpty
                          ? 'Non renseigné'
                          : settings.matricule,
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      settings.phoneRecoveryVerified
                          ? Icons.verified_user_outlined
                          : Icons.sms_outlined,
                    ),
                    title: const Text('Récupération par téléphone'),
                    subtitle: Text(
                      settings.phoneRecoveryVerified
                          ? 'Numéro vérifié dans Supabase Auth'
                          : 'Vérifiez le numéro enregistré pour récupérer le compte par SMS',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _verifyRecoveryPhone(context, settings.phone),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => const AuthRepository().signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Se déconnecter'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _verifyRecoveryPhone(
    BuildContext context,
    String profilePhone,
  ) async {
    final phone = profilePhone.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enregistrez un numéro au format international, par exemple +22670123456.',
          ),
        ),
      );
      return;
    }
    try {
      await _repository.startPhoneRecoveryVerification(phone);
      if (!context.mounted) return;
      final codeController = TextEditingController();
      final code = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Vérifier le numéro'),
          content: TextField(
            controller: codeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Code reçu par SMS'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, codeController.text.trim()),
              child: const Text('Vérifier'),
            ),
          ],
        ),
      );
      codeController.dispose();
      if (code == null || code.isEmpty || !context.mounted) return;
      await _repository.finishPhoneRecoveryVerification(
        phone: phone,
        token: code,
      );
      if (!context.mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Numéro vérifié. Vous pourrez récupérer le compte par SMS.',
          ),
        ),
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vérification impossible : $error')),
        );
      }
    }
  }

  Future<void> _editProfile(
    BuildContext context,
    CurrentSettings settings,
  ) async {
    final firstNameController = TextEditingController(text: settings.firstName);
    final lastNameController = TextEditingController(text: settings.lastName);
    final phoneController = TextEditingController(text: settings.phone);
    final matriculeController = TextEditingController(text: settings.matricule);
    final messenger = ScaffoldMessenger.maybeOf(context);

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Modifier le profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: firstNameController,
                decoration: const InputDecoration(labelText: 'Prénom'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: lastNameController,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: matriculeController,
                textCapitalization: TextCapitalization.characters,
                enabled: settings.matricule.isEmpty,
                decoration: InputDecoration(
                  labelText: 'Matricule professionnel',
                  helperText: settings.matricule.isEmpty
                      ? 'À renseigner une seule fois'
                      : 'Le matricule enregistré ne peut plus être modifié',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) return;

    try {
      await _repository.updateProfile(
        firstName: firstNameController.text,
        lastName: lastNameController.text,
        phone: phoneController.text,
        matricule: matriculeController.text,
      );
      if (!mounted) return;
      setState(_reload);
      messenger?.showSnackBar(
        const SnackBar(content: Text('Profil mis à jour.')),
      );
    } catch (error) {
      if (!mounted) return;
      messenger?.showSnackBar(
        SnackBar(content: Text('Mise à jour impossible : $error')),
      );
    }
  }

  Future<void> _openSchoolProfile(
    BuildContext context,
    CurrentSettings settings,
  ) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SchoolProfileEditorPage(
          settings: settings,
          repository: _repository,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fiche de l’établissement enregistrée.')),
      );
    }
  }
}
