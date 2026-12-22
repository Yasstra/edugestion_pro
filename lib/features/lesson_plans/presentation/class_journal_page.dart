import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' show PdfColors, PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/theme/app_theme.dart';
import '../../attendance/data/attendance_repository.dart';import '../../settings/data/settings_repository.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/lesson_plan.dart';
import '../data/lesson_plans_repository.dart';
import '../data/planning_repository.dart';

class ClassJournalData {
  const ClassJournalData({
    required this.workspace,
    required this.settings,
    required this.slots,
    required this.plans,
    required this.morningAttendance,
    required this.eveningAttendance,
  });

  final ActiveWorkspace workspace;
  final CurrentSettings settings;
  final List<Map<String, dynamic>> slots;
  final List<LessonPlan> plans;
  final Map<String, AttendanceEntry> morningAttendance;
  final Map<String, AttendanceEntry> eveningAttendance;
}

class ClassJournalPage extends StatefulWidget {
  const ClassJournalPage({this.initialDate, super.key});

  final DateTime? initialDate;

  @override
  State<ClassJournalPage> createState() => _ClassJournalPageState();
}

class _ClassJournalPageState extends State<ClassJournalPage> {
  late DateTime _date;
  late Future<ClassJournalData> _dataFuture;
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate ?? DateTime.now();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _dataFuture = _fetchJournalData(_date);
    });
  }

  Future<ClassJournalData> _fetchJournalData(DateTime date) async {
    final workspaceRepo = WorkspaceRepository();
    final settingsRepo = SettingsRepository();
    final planningRepo = PlanningRepository();
    final plansRepo = LessonPlansRepository();
    final attendanceRepo = AttendanceRepository();

    final workspace = await workspaceRepo.fetchActiveWorkspace();
    final settings = await settingsRepo.fetchCurrentSettings();
    final allSlots = await planningRepo.fetchTimetableSlots();
    final allPlans = await plansRepo.fetchPlans();

    final daySlots = allSlots.where((slot) {
      final day = slot['day_of_week'] as int? ?? 0;
      return day == date.weekday;
    }).toList();

    Map<String, AttendanceEntry> morning = {};
    Map<String, AttendanceEntry> evening = {};

    try {
      morning = await attendanceRepo.fetchAttendanceByNames(
        date: date,
        session: AttendanceSession.morning,
      );
    } catch (_) {}

    try {
      evening = await attendanceRepo.fetchAttendanceByNames(
        date: date,
        session: AttendanceSession.evening,
      );
    } catch (_) {}

    return ClassJournalData(
      workspace: workspace,
      settings: settings,
      slots: daySlots,
      plans: allPlans,
      morningAttendance: morning,
      eveningAttendance: evening,
    );
  }

  void _changeDate(int dayOffset) {
    setState(() {
      _date = _date.add(Duration(days: dayOffset));
      _dataFuture = _fetchJournalData(_date);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 1),
      lastDate: DateTime(_date.year + 1),
    );
    if (picked != null && picked != _date) {
      setState(() {
        _date = picked;
        _dataFuture = _fetchJournalData(_date);
      });
    }
  }

  String _formatDate(DateTime date) {
    const days = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    final dayName = days[date.weekday - 1];
    final monthName = months[date.month - 1];
    return '$dayName ${date.day} $monthName ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cahier journal'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          IconButton(
            tooltip: 'Imprimer le cahier journal',
            icon: _isPrinting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.print_outlined),
            onPressed: _isPrinting ? null : _printJournal,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildDateHeader(),
          Expanded(
            child: FutureBuilder<ClassJournalData>(
              future: _dataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),
                          Text('Erreur : ${snapshot.error}'),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _loadData,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                return _buildJournalContent(data);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Jour précédent',
            onPressed: () => _changeDate(-1),
          ),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(_date),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Jour suivant',
            onPressed: () => _changeDate(1),
          ),
        ],
      ),
    );
  }

  Widget _buildJournalContent(ClassJournalData data) {
    final morningPresent = data.morningAttendance.values
        .where((s) => s.status == AttendanceStatus.present)
        .length;
    final morningAbsent = data.morningAttendance.values
        .where((s) => s.status == AttendanceStatus.absent)
        .length;

    final eveningPresent = data.eveningAttendance.values
        .where((s) => s.status == AttendanceStatus.present)
        .length;
    final eveningAbsent = data.eveningAttendance.values
        .where((s) => s.status == AttendanceStatus.absent)
        .length;

    final homeworkList = dailyHomeworkForDate(data.plans, _date);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Carte Assiduité du jour
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFD5E0EB)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_outline, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Effectif & Présences du jour',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Matin',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            data.morningAttendance.isEmpty
                                ? 'Non renseigné'
                                : '$morningPresent présent(s)  •  $morningAbsent absent(s)',
                            style: TextStyle(
                              color: data.morningAttendance.isEmpty
                                  ? Colors.grey
                                  : AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Soir',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            data.eveningAttendance.isEmpty
                                ? 'Non renseigné'
                                : '$eveningPresent présent(s)  •  $eveningAbsent absent(s)',
                            style: TextStyle(
                              color: data.eveningAttendance.isEmpty
                                  ? Colors.grey
                                  : AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Emploi du temps & Déroulement de la journée
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Déroulement de la journée (${data.slots.length} créneaux)',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (data.slots.isEmpty)
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFD5E0EB)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Aucun créneau d’emploi du temps configuré pour ce jour.\nRenseignez l’emploi du temps dans « Programme et horaires ».',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          )
        else
          ...data.slots.map((slot) {
            final start = slot['starts_at']?.toString() ?? '';
            final end = slot['ends_at']?.toString() ?? '';
            final discipline = slot['discipline']?.toString() ?? '';
            final subject = slot['subject']?.toString() ?? '';

            // Trouver si une fiche pédagogique correspond à cette date / matière
            final matchedPlan = data.plans.where((p) {
              final planDate = p.lessonDate;
              final isSameDay =
                  planDate.year == _date.year &&
                  planDate.month == _date.month &&
                  planDate.day == _date.day;
              return isSameDay &&
                  (p.subject.toLowerCase() == discipline.toLowerCase() ||
                      p.theme.toLowerCase() == subject.toLowerCase());
            }).firstOrNull;

            return Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFD5E0EB)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.canvas,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$start\n$end',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                discipline.isEmpty ? 'Séance' : discipline,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (subject.isNotEmpty) ...[
                                const Text(' • '),
                                Text(
                                  subject,
                                  style: const TextStyle(
                                    color: AppTheme.secondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (matchedPlan != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Leçon : ${matchedPlan.title}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (matchedPlan.learningObjectives.isNotEmpty)
                              Text(
                                'Objectif : ${matchedPlan.learningObjectives.first}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black87,
                                ),
                              ),
                          ] else ...[
                            const SizedBox(height: 2),
                            const Text(
                              'Aucune fiche rattachée à cette séance',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 16),
        // Section devoirs du jour
        Text(
          'Devoirs et prolongements (${homeworkList.length})',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (homeworkList.isEmpty)
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFD5E0EB)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucun devoir enregistré pour ce jour.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          )
        else
          ...homeworkList.map((hw) {
            return Card(
              elevation: 0,
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFD5E0EB)),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.assignment_outlined,
                  color: AppTheme.sun,
                ),
                title: Text('${hw.plan.subject} : ${hw.plan.title}'),
                subtitle: Text(
                  hw.phase.learnerActivity.isNotEmpty
                      ? hw.phase.learnerActivity
                      : (hw.phase.teacherActivity.isNotEmpty
                            ? hw.phase.teacherActivity
                            : 'Devoir à la maison'),
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _printJournal() async {
    setState(() => _isPrinting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await _dataFuture;
      final logoBytes = await const SettingsRepository().downloadSchoolLogo(
        data.settings.schoolLogoPath,
      );

      await Printing.layoutPdf(
        onLayout: (format) => _buildPdf(format, data, logoBytes),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Impossible d’imprimer le cahier journal : $e')),
      );
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<Uint8List> _buildPdf(
    PdfPageFormat format,
    ClassJournalData data,
    Uint8List? logoBytes,
  ) async {
    final pdf = pw.Document();
    final homeworkList = dailyHomeworkForDate(data.plans, _date);

    final morningPresent = data.morningAttendance.values
        .where((s) => s.status == AttendanceStatus.present)
        .length;
    final morningAbsent = data.morningAttendance.values
        .where((s) => s.status == AttendanceStatus.absent)
        .length;

    final eveningPresent = data.eveningAttendance.values
        .where((s) => s.status == AttendanceStatus.present)
        .length;
    final eveningAbsent = data.eveningAttendance.values
        .where((s) => s.status == AttendanceStatus.absent)
        .length;

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Horaires',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Discipline & Sous-matière',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Titre de la leçon / Activités d’apprentissage',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Matériels & Supports',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
        ],
      ),
      ...data.slots.map((slot) {
        final start = slot['starts_at']?.toString() ?? '';
        final end = slot['ends_at']?.toString() ?? '';
        final discipline = slot['discipline']?.toString() ?? '';
        final subject = slot['subject']?.toString() ?? '';

        final matchedPlan = data.plans.where((p) {
          final planDate = p.lessonDate;
          final isSameDay =
              planDate.year == _date.year &&
              planDate.month == _date.month &&
              planDate.day == _date.day;
          return isSameDay &&
              (p.subject.toLowerCase() == discipline.toLowerCase() ||
                  p.theme.toLowerCase() == subject.toLowerCase());
        }).firstOrNull;

        final lessonTitle = matchedPlan?.title ?? 'Séance normale';
        final objective =
            matchedPlan != null && matchedPlan.learningObjectives.isNotEmpty
            ? '\nObj : ${matchedPlan.learningObjectives.first}'
            : '';
        final materials = matchedPlan?.materials ?? '';

        return pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                '$start - $end',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                subject.isNotEmpty ? '$discipline\n($subject)' : discipline,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                '$lessonTitle$objective',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(materials, style: const pw.TextStyle(fontSize: 9)),
            ),
          ],
        );
      }),
    ];

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header officiel
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        data.settings.schoolName.isNotEmpty
                            ? data.settings.schoolName.toUpperCase()
                            : 'ÉCOLE PRIMAIRE',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      if (data.settings.territorialHierarchy.isNotEmpty)
                        pw.Text(
                          data.settings.territorialHierarchy,
                          style: const pw.TextStyle(fontSize: 9),
                        )
                      else if (data.settings.district.isNotEmpty)
                        pw.Text(
                          'CEB : ${data.settings.district}',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      pw.Text(
                        'Classe : ${data.workspace.className.isNotEmpty ? data.workspace.className : data.workspace.level}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      if (data.settings.teacherName.isNotEmpty)
                        pw.Text(
                          'Enseignant(e) : ${data.settings.teacherName}',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                  if (logoBytes != null)
                    pw.Image(
                      pw.MemoryImage(logoBytes),
                      height: 40,
                      fit: pw.BoxFit.contain,
                    )
                  else
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'BURKINA FASO',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                        pw.Text(
                          'Unité - Progrès - Justice',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ],
                    ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1),
              pw.Center(
                child: pw.Text(
                  'CAHIER JOURNAL DE LA JOURNÉE',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  _formatDate(_date),
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),

              // Synthèse des présences
              pw.Container(
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(4),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Text(
                      'Présences Matin : $morningPresent présent(s)  •  $morningAbsent absent(s)',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                    pw.Text(
                      'Présences Soir : $eveningPresent présent(s)  •  $eveningAbsent absent(s)',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Tableau de déroulement
              pw.Text(
                '1. Déroulement des activités d’apprentissage',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              pw.SizedBox(height: 4),
              if (data.slots.isEmpty)
                pw.Text(
                  'Aucun créneau prévu au tableau horaire.',
                  style: const pw.TextStyle(fontSize: 9),
                )
              else
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey400),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(80),
                    1: const pw.FixedColumnWidth(110),
                    2: const pw.FlexColumnWidth(),
                    3: const pw.FixedColumnWidth(90),
                  },
                  children: rows,
                ),

              pw.SizedBox(height: 10),

              // Devoirs
              pw.Text(
                '2. Devoirs et prolongements à la maison',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              pw.SizedBox(height: 4),
              if (homeworkList.isEmpty)
                pw.Text('Néant', style: const pw.TextStyle(fontSize: 9))
              else
                ...homeworkList.map((hw) {
                  final text = hw.phase.learnerActivity.isNotEmpty
                      ? hw.phase.learnerActivity
                      : (hw.phase.teacherActivity.isNotEmpty
                            ? hw.phase.teacherActivity
                            : 'Devoir');
                  return pw.Bullet(
                    text: '${hw.plan.subject} (${hw.plan.title}) : $text',
                    style: const pw.TextStyle(fontSize: 9),
                  );
                }),

              pw.Spacer(),

              // Signatures
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Signature de l’Enseignant(e)',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        data.settings.teacherName,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Visa du Directeur / Encadreur',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        data.settings.directorName,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }
}
