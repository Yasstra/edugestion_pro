import 'package:flutter/material.dart';

import '../../lesson_plans/presentation/lesson_plan_review_page.dart';
import '../../registers/presentation/school_registers_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../data/school_admin_repository.dart';
import 'teachers_classes_page.dart';

/// Espace "Mon ecole" : reserve a la direction (role admin).
class SchoolSpacePage extends StatelessWidget {
  const SchoolSpacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon école')),
      body: FutureBuilder<bool>(
        future: SchoolAdminRepository().isAdmin(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Chargement impossible : ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data != true) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Cet espace est reservé à la direction.'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _tile(
                context,
                Icons.groups_outlined,
                'Enseignants et classes',
                'Créer les classes, assigner les enseignants, inviter par code',
                const TeachersClassesPage(),
              ),
              _tile(
                context,
                Icons.fact_check_outlined,
                'Validation des fiches',
                'Approuver ou renvoyer les fiches pédagogiques',
                const LessonPlanReviewPage(),
              ),
              _tile(
                context,
                Icons.folder_open_outlined,
                'Registres et archives',
                'Registres de direction, effectifs, tableaux synoptiques',
                const SchoolRegistersPage(),
              ),
              _tile(
                context,
                Icons.settings_outlined,
                'Profil de l’établissement',
                'Logo, directeur, adresse, devise',
                const SettingsPage(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      ),
    );
  }
}
