import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../lesson_plans/data/lesson_plans_repository.dart';
import '../../lesson_plans/presentation/lesson_plans_page.dart';
import '../../lesson_plans/presentation/planning_page.dart';
import '../../lesson_plans/presentation/lesson_plan_review_page.dart';
import '../../students/presentation/students_page.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/attendance_page.dart';
import '../../attendance/presentation/monthly_attendance_page.dart';
import '../../assessments/presentation/assessments_page.dart';
import '../../library/presentation/library_page.dart';
import '../../lesson_plans/presentation/class_journal_page.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/dashboard_repository.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    this.onOpenStudents,
    this.onOpenAttendance,
    this.onOpenEveningAttendance,
    this.onOpenMonthlyAttendance,
    this.onOpenClassJournal,
    this.onOpenLessonPlans,
    this.onOpenProgram,
    this.onOpenLibrary,
    this.onOpenAssessments,
    this.onOpenReportCards,
    this.onOpenStatistics,
    this.onChangeWorkspace,
    this.onRetryWorkspace,
  });

  final VoidCallback? onOpenStudents;
  final VoidCallback? onOpenAttendance;
  final VoidCallback? onOpenEveningAttendance;
  final VoidCallback? onOpenMonthlyAttendance;
  final VoidCallback? onOpenClassJournal;
  final VoidCallback? onOpenLessonPlans;
  final VoidCallback? onOpenProgram;
  final VoidCallback? onOpenLibrary;
  final VoidCallback? onOpenAssessments;
  final VoidCallback? onOpenReportCards;
  final VoidCallback? onOpenStatistics;
  final VoidCallback? onChangeWorkspace;
  final VoidCallback? onRetryWorkspace;

  @override
  Widget build(BuildContext context) {
    VoidCallback openPage(Widget page) => () {
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute<void>(builder: (_) => page));
    };

    return FutureBuilder<ActiveWorkspace>(
      future: WorkspaceRepository().fetchActiveWorkspace(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _WorkspaceUnavailable(
            error: snapshot.error!,
            onRetry: onRetryWorkspace,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _DashboardContent(
          workspace: snapshot.data!,
          onOpenStudents: onOpenStudents ?? openPage(const StudentsPage()),
          onOpenAttendance:
              onOpenAttendance ??
              openPage(
                const AttendancePage(initialSession: AttendanceSession.morning),
              ),
          onOpenEveningAttendance:
              onOpenEveningAttendance ??
              openPage(
                const AttendancePage(initialSession: AttendanceSession.evening),
              ),
          onOpenMonthlyAttendance:
              onOpenMonthlyAttendance ??
              openPage(const MonthlyAttendancePage()),
          onOpenClassJournal:
              onOpenClassJournal ?? openPage(const ClassJournalPage()),
          onOpenLessonPlans:
              onOpenLessonPlans ?? openPage(const LessonPlansPage()),
          onOpenProgram: onOpenProgram ?? openPage(const PlanningPage()),
          onOpenLibrary: onOpenLibrary ?? openPage(const LibraryPage()),
          onOpenAssessments:
              onOpenAssessments ?? openPage(const AssessmentsPage()),
          onOpenReportCards:
              onOpenReportCards ?? openPage(const ReportCardsPage()),
          onOpenStatistics: onOpenStatistics ?? openPage(const AveragesPage()),
          onChangeWorkspace: onChangeWorkspace,
          onRetryWorkspace: onRetryWorkspace,
        );
      },
    );
  }
}

class _DashboardContent extends StatefulWidget {
  const _DashboardContent({
    required this.workspace,
    this.onOpenStudents,
    this.onOpenAttendance,
    this.onOpenEveningAttendance,
    this.onOpenMonthlyAttendance,
    this.onOpenClassJournal,
    this.onOpenLessonPlans,
    this.onOpenProgram,
    this.onOpenLibrary,
    this.onOpenAssessments,
    this.onOpenReportCards,
    this.onOpenStatistics,
    this.onChangeWorkspace,
    this.onRetryWorkspace,
  });

  final ActiveWorkspace workspace;
  final VoidCallback? onOpenStudents;
  final VoidCallback? onOpenAttendance;
  final VoidCallback? onOpenEveningAttendance;
  final VoidCallback? onOpenMonthlyAttendance;
  final VoidCallback? onOpenClassJournal;
  final VoidCallback? onOpenLessonPlans;
  final VoidCallback? onOpenProgram;
  final VoidCallback? onOpenLibrary;
  final VoidCallback? onOpenAssessments;
  final VoidCallback? onOpenReportCards;
  final VoidCallback? onOpenStatistics;
  final VoidCallback? onChangeWorkspace;
  final VoidCallback? onRetryWorkspace;

  @override
  State<_DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<_DashboardContent> {
  final _repository = DashboardRepository();
  late Future<DashboardStats> _statsFuture;
  late Future<int> _pendingReviewCount;

  @override
  void initState() {
    super.initState();
    _statsFuture = _repository.fetchStats(widget.workspace.classId);
    _pendingReviewCount = _fetchPendingReviews();
  }

  Future<int> _fetchPendingReviews() async {
    if (!SupabaseConfig.isConfigured) return 0;
    try {
      final plans = await LessonPlansRepository().fetchSubmittedPlans();
      return plans.length;
    } catch (_) {
      return 0;
    }
  }

  void _retryStats() {
    setState(() {
      _statsFuture = _repository.fetchStats(widget.workspace.classId);
      _pendingReviewCount = _fetchPendingReviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    final workspace = widget.workspace;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'Bonjour ${workspace.teacherName.isEmpty ? 'enseignant' : workspace.teacherName}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const BrandMark(size: 42),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Voici le résumé de votre classe active.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<int>(
          future: _pendingReviewCount,
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;
            if (count == 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Material(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LessonPlanReviewPage(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.mark_email_unread_outlined,
                          color: Color(0xFF856404),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$count fiche(s) en attente de visa',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF856404),
                                ),
                              ),
                              const Text(
                                'Examiner et valider les préparations des enseignants',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF856404),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: Color(0xFF856404),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Card(
          color: const Color(0xFF102A43),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF284B63)),
          ),
          child: InkWell(
            onTap: widget.onChangeWorkspace,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFF284B63),
                    child: const BrandMark(size: 34, onDark: true),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${workspace.className} — ${workspace.yearLabel}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          workspace.schoolName,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  if (widget.onChangeWorkspace != null)
                    const Icon(Icons.expand_more, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<DashboardStats>(
          future: _statsFuture,
          builder: (_, snapshot) {
            if (snapshot.hasError) {
              return _DashboardError(onRetry: _retryStats);
            }
            final stats = snapshot.data;
            return Row(
              children: [
                _SummaryCard(
                  label: 'Élèves',
                  value: '${stats?.students ?? 0}',
                  icon: Icons.people,
                  color: AppTheme.primary,
                  onTap: widget.onOpenStudents,
                ),
                const SizedBox(width: 12),
                _SummaryCard(
                  label: 'Présents',
                  value: '${stats?.presentToday ?? 0}',
                  icon: Icons.check_circle,
                  color: AppTheme.secondary,
                  onTap: widget.onOpenAttendance,
                ),
                const SizedBox(width: 12),
                _SummaryCard(
                  label: 'Fiches',
                  value: '${stats?.lessonPlans ?? 0}',
                  icon: Icons.menu_book,
                  color: const Color(0xFF8A4D00),
                  onTap: widget.onOpenLessonPlans,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _TaskSection(
          title: 'Préparer les cours',
          actions: [
            _TaskAction(
              icon: Icons.edit_calendar_outlined,
              title: 'Programme et emploi du temps',
              subtitle: 'Repérer la prochaine leçon à préparer',
              onTap: widget.onOpenProgram,
            ),
            _TaskAction(
              icon: Icons.note_add_outlined,
              title: 'Préparer une fiche',
              subtitle: 'Créer une fiche liée au programme',
              onTap: widget.onOpenLessonPlans,
            ),
            _TaskAction(
              icon: Icons.library_books_outlined,
              title: 'Bibliothèque pédagogique',
              subtitle: 'Consulter les ressources de la classe',
              onTap: widget.onOpenLibrary,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _TaskSection(
          title: 'En classe',
          actions: [
            _TaskAction(
              icon: Icons.wb_sunny_outlined,
              title: 'Appel du matin',
              subtitle: 'Enregistrer les présences de la matinée',
              onTap: widget.onOpenAttendance,
            ),
            _TaskAction(
              icon: Icons.nights_stay_outlined,
              title: 'Appel du soir',
              subtitle: 'Enregistrer les présences de l’après-midi',
              onTap: widget.onOpenEveningAttendance,
            ),
            _TaskAction(
              icon: Icons.auto_stories_outlined,
              title: 'Cahier journal',
              subtitle: 'Consulter et imprimer la journée',
              onTap: widget.onOpenClassJournal,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _TaskSection(
          title: 'Évaluer et rendre compte',
          actions: [
            _TaskAction(
              icon: Icons.assessment_outlined,
              title: 'Évaluations du trimestre',
              subtitle: 'Saisir les notes et suivre les résultats',
              onTap: widget.onOpenAssessments,
            ),
            _TaskAction(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Bulletins scolaires',
              subtitle: 'Préparer les bulletins de la période',
              onTap: widget.onOpenReportCards,
            ),
            _TaskAction(
              icon: Icons.calendar_month_outlined,
              title: 'Bilan mensuel des présences',
              subtitle: 'Compter présences, absences et retards',
              onTap: widget.onOpenMonthlyAttendance,
            ),
            _TaskAction(
              icon: Icons.bar_chart_outlined,
              title: 'Statistiques de la classe',
              subtitle: 'Consulter les moyennes et la progression',
              onTap: widget.onOpenStatistics,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Activités récentes',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        FutureBuilder<DashboardStats>(
          future: _statsFuture,
          builder: (_, snapshot) => Column(
            children: [
              _ActivityTile(
                icon: Icons.menu_book,
                color: AppTheme.primary,
                title:
                    '${snapshot.data?.lessonPlans ?? 0} fiche(s) pédagogique(s)',
                subtitle: 'Données de votre classe',
                onTap: widget.onOpenLessonPlans,
              ),
              _ActivityTile(
                icon: Icons.fact_check,
                color: AppTheme.secondary,
                title:
                    '${snapshot.data?.presentToday ?? 0} présence(s) aujourd’hui',
                subtitle: 'Données de votre classe',
                onTap: widget.onOpenAttendance,
              ),
              _ActivityTile(
                icon: Icons.assessment,
                color: const Color(0xFF8A4D00),
                title: '${snapshot.data?.assessments ?? 0} évaluation(s)',
                subtitle: 'Données de votre classe',
                onTap: widget.onOpenAssessments,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkspaceUnavailable extends StatelessWidget {
  const _WorkspaceUnavailable({required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isSupabaseNotConfigured = error.toString().contains(
      'Supabase n’est pas configuré',
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSupabaseNotConfigured
                        ? Icons.settings_suggest_outlined
                        : Icons.cloud_off_outlined,
                    size: 44,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isSupabaseNotConfigured
                        ? 'Connexion à Supabase requise'
                        : 'Classe active indisponible',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSupabaseNotConfigured
                        ? 'Cette installation ne contient pas SUPABASE_URL ni SUPABASE_PUBLISHABLE_KEY. Configurez-les au lancement ou à la compilation, puis redémarrez l’application pour charger votre classe et ses données.'
                        : 'Vérifiez la connexion Internet, les paramètres Supabase et la configuration de votre classe, puis réessayez.',
                    textAlign: TextAlign.center,
                  ),
                  if (!isSupabaseNotConfigured && onRetry != null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(label),
                if (onTap != null) ...[
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_right, size: 16, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskSection extends StatelessWidget {
  const _TaskSection({required this.title, required this.actions});

  final String title;
  final List<_TaskAction> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Card(
        child: Column(
          children: [
            for (var index = 0; index < actions.length; index++) ...[
              if (index > 0)
                const Divider(height: 1, indent: 16, endIndent: 16),
              actions[index],
            ],
          ],
        ),
      ),
    ],
  );
}

class _TaskAction extends StatelessWidget {
  const _TaskAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_off_outlined),
        title: const Text('Statistiques indisponibles'),
        subtitle: const Text('Vérifiez la connexion puis réessayez.'),
        trailing: IconButton(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          tooltip: 'Réessayer',
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
