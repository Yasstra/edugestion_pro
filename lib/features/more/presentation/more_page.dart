import 'package:flutter/material.dart';

import '../../attendance/presentation/attendance_page.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/monthly_attendance_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../assessments/presentation/assessments_page.dart';
import '../../assessments/presentation/import_resultats_page.dart';
import '../../library/presentation/library_page.dart';
import '../../learning_assistant/presentation/learning_assistant_page.dart';
import '../../lesson_plans/presentation/planning_page.dart';
import '../../lesson_plans/presentation/class_journal_page.dart';
import '../../registers/presentation/school_registers_page.dart';
import '../../materials/presentation/class_materials_page.dart';
import '../../communications/presentation/supervisor_whatsapp_page.dart';
import '../../school/data/school_admin_repository.dart';
import '../../school/presentation/school_space_page.dart';
import '../../workspace/presentation/school_settings_page.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  late final Future<bool> _isAdmin = SchoolAdminRepository()
      .isAdmin()
      .catchError((Object _) => false);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FutureBuilder<bool>(
          future: _isAdmin,
          builder: (context, snapshot) {
            if (snapshot.data != true) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(context, 'Mon école (direction)'),
                _item(
                  context,
                  Icons.apartment_outlined,
                  'Mon école',
                  'Enseignants, classes, validation, registres de direction',
                  const SchoolSpacePage(),
                ),
                _item(
                  context,
                  Icons.settings_outlined,
                  'Paramètres de l’école',
                  'Nom, adresse, téléphone, ville, directeur',
                  const SchoolSettingsPage(),
                ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
        _sectionTitle(context, 'Ma classe : préparer les cours'),
        _item(
          context,
          Icons.library_books_outlined,
          'Bibliothèque',
          'Retrouver les ressources par niveau et discipline',
          const LibraryPage(),
        ),
        _item(
          context,
          Icons.calendar_month_outlined,
          'Programme et emploi du temps',
          'Organiser les leçons et les créneaux de la classe',
          const PlanningPage(),
        ),
        _item(
          context,
          Icons.auto_stories_outlined,
          'Cahier journal',
          'Consulter et imprimer le cahier journal du jour',
          const ClassJournalPage(),
        ),
        _item(
          context,
          Icons.assignment_outlined,
          'Devoirs et évaluations',
          'Saisir ou archiver les devoirs, évaluations et examens blancs',
          const ClassMaterialsPage(),
        ),
        _item(
          context,
          Icons.translate_outlined,
          'Dictionnaire & recherche IA',
          'Chercher dans les fiches de classe et sur le Web',
          const LearningAssistantPage(),
        ),
        const SizedBox(height: 12),
        _sectionTitle(context, 'Suivi de la classe'),
        _item(
          context,
          Icons.wb_sunny_outlined,
          'Appel du matin',
          'Enregistrer les présences du matin',
          const AttendancePage(initialSession: AttendanceSession.morning),
        ),
        _item(
          context,
          Icons.nights_stay_outlined,
          'Appel du soir',
          'Enregistrer les présences du soir',
          const AttendancePage(initialSession: AttendanceSession.evening),
        ),
        _item(
          context,
          Icons.calendar_month_outlined,
          'Bilan mensuel des présences',
          'Compter présences, absences, retards et dispenses',
          const MonthlyAttendancePage(),
        ),
        _item(
          context,
          Icons.picture_as_pdf_outlined,
          'Bulletins',
          'Préparer les résultats et bulletins',
          const ReportCardsPage(),
        ),
        _item(
          context,
          Icons.bar_chart_rounded,
          'Statistiques',
          'Suivre les moyennes et la progression',
          const AveragesPage(),
        ),
        const SizedBox(height: 12),
        _sectionTitle(context, 'Administration'),
        _item(
          context,
          Icons.folder_open_outlined,
          'Registres et archives',
          'Suivre les documents de classe et de direction',
          const SchoolRegistersPage(),
        ),
        _item(
          context,
          Icons.upload_file_outlined,
          'Importer résultats (Excel/CSV)',
          'Importer les notes depuis un fichier Excel ou CSV',
          const ImportResultatsPage(),
        ),
        _item(
          context,
          Icons.send_to_mobile_outlined,
          'Partager un rapport par WhatsApp',
          'Préparer un résumé à transmettre à un encadreur',
          const SupervisorWhatsAppPage(),
        ),
        _item(
          context,
          Icons.settings_outlined,
          'Paramètres',
          'École, classe et compte',
          const SettingsPage(),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      ),
    );
  }
}
