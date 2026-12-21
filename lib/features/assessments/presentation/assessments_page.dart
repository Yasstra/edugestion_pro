import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../data/assessment.dart';
import '../data/assessments_repository.dart';
import '../data/grade_appreciation.dart';
import '../../students/data/student.dart';
import '../../students/data/students_repository.dart';
import '../../settings/data/settings_repository.dart';

class AssessmentsPage extends StatefulWidget {
  const AssessmentsPage({super.key});

  @override
  State<AssessmentsPage> createState() => _AssessmentsPageState();
}

class _AssessmentsPageState extends State<AssessmentsPage> {
  final _repository = const AssessmentsRepository();
  late Future<List<Assessment>> _assessments;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _assessments = _repository.fetchAssessments();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Assessment>>(
      future: _assessments,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Impossible de charger les évaluations : ${snapshot.error}',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return _EmptyAction(
            label: 'Créer la première évaluation',
            onPressed: () => _openForm(context),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Text(
                    'Mes évaluations',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Nouvelle'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final item = snapshot.data![index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.assessment),
                      ),
                      title: Text(item.subject),
                      subtitle: Text(
                        '${item.period ?? 'Sans période'} • Barème ${item.maxScore.toStringAsFixed(0)}',
                      ),
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Actions sur l’évaluation',
                        onSelected: (action) {
                          if (action == 'delete') {
                            _deleteAssessment(item);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Supprimer l’évaluation et ses notes'),
                          ),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AssessmentGradesPage(
                            assessment: item,
                            repository: _repository,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openForm(BuildContext context) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AssessmentForm(repository: _repository),
    );
    if (saved == true && mounted) setState(_reload);
  }

  Future<void> _deleteAssessment(Assessment assessment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette évaluation ?'),
        content: const Text(
          'L’évaluation et toutes les notes de ses élèves seront supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final synced = await _repository.deleteAssessment(assessment.id);
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Évaluation et notes supprimées.'
                : 'Évaluation supprimée de cet appareil ; synchronisation en attente.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    }
  }
}

class _AssessmentForm extends StatefulWidget {
  const _AssessmentForm({required this.repository});
  final AssessmentsRepository repository;

  @override
  State<_AssessmentForm> createState() => _AssessmentFormState();
}

class _AssessmentFormState extends State<_AssessmentForm> {
  final _key = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _maxScore = TextEditingController(text: '20');
  String _period = '1er trimestre';
  bool _saving = false;

  @override
  void dispose() {
    _subject.dispose();
    _maxScore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Builder(
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Nouvelle évaluation',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Matière'),
                  Tab(text: 'Barème'),
                  Tab(text: 'Appréciation'),
                  Tab(text: 'Période'),
                ],
              ),
              SizedBox(
                height: 250,
                child: TabBarView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: TextFormField(
                        controller: _subject,
                        decoration: const InputDecoration(
                          labelText: 'Matière',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Indiquez la matière.'
                            : null,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: TextFormField(
                        controller: _maxScore,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Barème maximal',
                          helperText:
                              'Les appréciations seront calculées sur 10.',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final maxScore = double.tryParse(
                            (value ?? '').replaceAll(',', '.'),
                          );
                          return maxScore == null || maxScore <= 0
                              ? 'Le barème doit être supérieur à 0.'
                              : null;
                        },
                      ),
                    ),
                    ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: const [
                        ListTile(
                          dense: true,
                          title: Text('9 à 10/10'),
                          trailing: Text('Très satisfaisante'),
                        ),
                        ListTile(
                          dense: true,
                          title: Text('7 à moins de 9/10'),
                          trailing: Text('Satisfaisante'),
                        ),
                        ListTile(
                          dense: true,
                          title: Text('5 à moins de 7/10'),
                          trailing: Text('Moyen'),
                        ),
                        ListTile(
                          dense: true,
                          title: Text('3 à moins de 5/10'),
                          trailing: Text('Insuffisant'),
                        ),
                        ListTile(
                          dense: true,
                          title: Text('Moins de 3/10'),
                          trailing: Text('Très insuffisant'),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: DropdownButtonFormField<String>(
                        initialValue: _period,
                        decoration: const InputDecoration(
                          labelText: 'Période',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '1er trimestre',
                            child: Text('1er trimestre'),
                          ),
                          DropdownMenuItem(
                            value: '2e trimestre',
                            child: Text('2e trimestre'),
                          ),
                          DropdownMenuItem(
                            value: '3e trimestre',
                            child: Text('3e trimestre'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _period = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _save() async {
    final maxScore = double.tryParse(
      _maxScore.text.trim().replaceAll(',', '.'),
    );
    if (_subject.text.trim().isEmpty || maxScore == null || maxScore <= 0) {
      DefaultTabController.of(
        context,
      ).animateTo(_subject.text.trim().isEmpty ? 0 : 1);
      _key.currentState!.validate();
      return;
    }
    setState(() => _saving = true);
    try {
      final synced = await widget.repository.createAssessment(
        title: '${_subject.text.trim()} - $_period',
        subject: _subject.text.trim(),
        maxScore: _maxScore.text.trim(),
        period: _period.trim(),
      );
      if (mounted) {
        if (!synced) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Évaluation enregistrée sur cet appareil. Synchronisation en attente.',
              ),
            ),
          );
        }
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Création impossible : $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _EmptyAction extends StatelessWidget {
  const _EmptyAction({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: Text(label),
    ),
  );
}

class AveragesPage extends StatefulWidget {
  const AveragesPage({super.key});

  @override
  State<AveragesPage> createState() => _AveragesPageState();
}

class ReportCardsPage extends StatefulWidget {
  const ReportCardsPage({super.key});

  @override
  State<ReportCardsPage> createState() => _ReportCardsPageState();
}

class _ReportCardsPageState extends State<ReportCardsPage> {
  final _repository = const AssessmentsRepository();
  late Future<List<Student>> _students;
  Student? _selectedStudent;
  String _period = '1er trimestre';
  late Future<StudentReport> _report;
  bool _printingAll = false;

  @override
  void initState() {
    super.initState();
    _students = StudentsRepository().fetchStudents();
    _report = Future.error('Sélectionnez un élève.');
  }

  void _selectStudent(Student? student) {
    setState(() {
      _selectedStudent = student;
      _report = student == null
          ? Future.error('Sélectionnez un élève.')
          : _repository.fetchStudentReport(student: student, period: _period);
    });
  }

  Future<void> _printAllReports(
    BuildContext context,
    List<Student> students,
  ) async {
    if (students.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _printingAll = true);
    try {
      final reports = await _repository.fetchAllStudentReports(
        students: students,
        period: _period,
      );
      final settings = await const SettingsRepository().fetchCurrentSettings();
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (format) => _buildAllPdf(format, reports, settings),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Création des bulletins groupés impossible : $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _printingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bulletins'),
        actions: [
          IconButton(
            onPressed: _selectedStudent == null
                ? null
                : () => setState(() {
                    _report = _repository.fetchStudentReport(
                      student: _selectedStudent!,
                      period: _period,
                    );
                  }),
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
          IconButton(
            onPressed: _selectedStudent == null
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final report = await _report;
                      final settings = await const SettingsRepository()
                          .fetchCurrentSettings();
                      if (!mounted) return;
                      await Printing.layoutPdf(
                        onLayout: (format) =>
                            _buildPdf(format, report, settings),
                      );
                    } catch (error) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Création du bulletin impossible : $error',
                          ),
                        ),
                      );
                    }
                  },
            icon: const Icon(Icons.print_outlined),
            tooltip: 'Imprimer le bulletin de l’élève',
          ),
        ],
      ),
      body: FutureBuilder<List<Student>>(
        future: _students,
        builder: (context, studentsSnapshot) {
          if (studentsSnapshot.hasError) {
            return Center(
              child: Text(
                'Impossible de charger les élèves : ${studentsSnapshot.error}',
              ),
            );
          }
          if (!studentsSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final students = [...studentsSnapshot.data!]
            ..sort(
              (a, b) =>
                  a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
            );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: DropdownButtonFormField<Student>(
                  initialValue: _selectedStudent,
                  decoration: const InputDecoration(
                    labelText: 'Élève',
                    border: OutlineInputBorder(),
                  ),
                  items: students
                      .map(
                        (student) => DropdownMenuItem(
                          value: student,
                          child: Text(student.fullName),
                        ),
                      )
                      .toList(),
                  onChanged: _selectStudent,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: DropdownButtonFormField<String>(
                  initialValue: _period,
                  decoration: const InputDecoration(
                    labelText: 'Période',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: '1er trimestre',
                      child: Text('1er trimestre'),
                    ),
                    DropdownMenuItem(
                      value: '2e trimestre',
                      child: Text('2e trimestre'),
                    ),
                    DropdownMenuItem(
                      value: '3e trimestre',
                      child: Text('3e trimestre'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _period = value;
                      if (_selectedStudent != null) {
                        _report = _repository.fetchStudentReport(
                          student: _selectedStudent!,
                          period: value,
                        );
                      }
                    });
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _printingAll || students.isEmpty
                        ? null
                        : () => _printAllReports(context, students),
                    icon: _printingAll
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print),
                    label: Text(
                      _printingAll
                          ? 'Génération des bulletins en cours...'
                          : 'Imprimer tous les bulletins (${students.length})',
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _selectedStudent == null
                    ? const Center(
                        child: Text(
                          'Sélectionnez un élève pour afficher son bulletin.',
                        ),
                      )
                    : FutureBuilder<StudentReport>(
                        future: _report,
                        builder: (context, reportSnapshot) {
                          if (reportSnapshot.hasError) {
                            return Center(
                              child: Text(
                                'Impossible de charger le bulletin : ${reportSnapshot.error}',
                              ),
                            );
                          }
                          if (!reportSnapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final report = reportSnapshot.data!;
                          return ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    children: [
                                      Text(
                                        report.student.fullName,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.headlineSmall,
                                      ),
                                      Text(_period),
                                      const SizedBox(height: 12),
                                      Text(
                                        '${report.average.toStringAsFixed(2)}/20',
                                        style: Theme.of(context)
                                            .textTheme
                                            .displaySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                            ),
                                      ),
                                      Text(
                                        report.lines.isEmpty
                                            ? 'Aucune appréciation disponible'
                                            : gradeAppreciation(
                                                report.average,
                                                20,
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (report.lines.isEmpty)
                                const Card(
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Text(
                                      'Aucune note enregistrée pour cette période.',
                                    ),
                                  ),
                                ),
                              ...report.lines.map(
                                (line) => Card(
                                  child: ListTile(
                                    title: Text(line.appreciation),
                                    subtitle: Text(line.subject),
                                    trailing: Text(
                                      '${line.score.toStringAsFixed(2)}/${line.maxScore.toStringAsFixed(0)}',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  pw.Page _buildReportPage({
    required PdfPageFormat format,
    required StudentReport report,
    required CurrentSettings settings,
    required Uint8List? logoBytes,
    required String classLabel,
  }) {
    final tableRows = <pw.TableRow>[
      pw.TableRow(
        children: [
          pw.Text(
            'Matière',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            'Appréciation',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Note', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
      ...report.lines.map(
        (line) => pw.TableRow(
          children: [
            pw.Text(line.subject),
            pw.Text(line.appreciation),
            pw.Text(
              '${line.score.toStringAsFixed(2)}/${line.maxScore.toStringAsFixed(0)}',
            ),
          ],
        ),
      ),
    ];

    return pw.Page(
      pageFormat: format,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'BURKINA FASO',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  if (settings.motto.isNotEmpty)
                    pw.Text(
                      settings.motto,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  if (logoBytes != null) ...[
                    pw.SizedBox(height: 8),
                    pw.Image(
                      pw.MemoryImage(logoBytes),
                      height: 52,
                      fit: pw.BoxFit.contain,
                    ),
                  ],
                  pw.SizedBox(height: 6),
                  pw.Text(
                    settings.schoolName.isEmpty
                        ? 'Établissement scolaire'
                        : settings.schoolName,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 17,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (settings.schoolAddress.isNotEmpty)
                    pw.Text(settings.schoolAddress),
                  if (settings.territorialHierarchy.isNotEmpty)
                    pw.Text(
                      settings.territorialHierarchy,
                      style: const pw.TextStyle(fontSize: 9),
                      textAlign: pw.TextAlign.center,
                    )
                  else if (settings.district.isNotEmpty)
                    pw.Text('CEB / Circonscription : ${settings.district}'),
                  if (settings.schoolPhone.isNotEmpty)
                    pw.Text('Tél. : ${settings.schoolPhone}'),
                  pw.Text(
                    [
                      if (settings.yearLabel.isNotEmpty)
                        'Année scolaire : ${settings.yearLabel}',
                      if (classLabel.isNotEmpty) 'Classe : $classLabel',
                    ].join('  •  '),
                  ),
                ],
              ),
            ),
            pw.Divider(),
            pw.Text(
              'Bulletin scolaire',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 12),
            pw.Text('Élève : ${report.student.fullName}'),
            pw.Text('Période : $_period'),
            if (settings.teacherName.isNotEmpty)
              pw.Text('Enseignant(e) : ${settings.teacherName}'),
            pw.Text(
              'Moyenne générale : ${report.average.toStringAsFixed(2)}/20',
            ),
            pw.Text(
              report.lines.isEmpty
                  ? 'Aucune appréciation disponible'
                  : gradeAppreciation(report.average, 20),
            ),
            pw.SizedBox(height: 20),
            if (report.lines.isEmpty)
              pw.Text('Aucune note enregistrée pour cette période.')
            else
              pw.Table(
                border: pw.TableBorder.all(),
                columnWidths: {
                  0: const pw.FixedColumnWidth(100),
                  1: const pw.FixedColumnWidth(170),
                  2: const pw.FixedColumnWidth(80),
                },
                children: tableRows,
              ),
            pw.Spacer(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  children: [
                    pw.Text('Signature de l’enseignant(e)'),
                    pw.SizedBox(height: 36),
                    pw.Text(settings.teacherName),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Text('Visa du directeur'),
                    pw.SizedBox(height: 36),
                    pw.Text(settings.directorName),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<Uint8List> _buildPdf(
    PdfPageFormat format,
    StudentReport report,
    CurrentSettings settings,
  ) async {
    final pdf = pw.Document();
    final logoBytes = await const SettingsRepository().downloadSchoolLogo(
      settings.schoolLogoPath,
    );
    final classLabel = settings.className.isNotEmpty
        ? settings.className
        : settings.classLevel;

    pdf.addPage(
      _buildReportPage(
        format: format,
        report: report,
        settings: settings,
        logoBytes: logoBytes,
        classLabel: classLabel,
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> _buildAllPdf(
    PdfPageFormat format,
    List<StudentReport> reports,
    CurrentSettings settings,
  ) async {
    final pdf = pw.Document();
    final logoBytes = await const SettingsRepository().downloadSchoolLogo(
      settings.schoolLogoPath,
    );
    final classLabel = settings.className.isNotEmpty
        ? settings.className
        : settings.classLevel;

    for (final report in reports) {
      pdf.addPage(
        _buildReportPage(
          format: format,
          report: report,
          settings: settings,
          logoBytes: logoBytes,
          classLabel: classLabel,
        ),
      );
    }

    return pdf.save();
  }
}

class _AveragesPageState extends State<AveragesPage> {
  final _repository = const AssessmentsRepository();
  late Future<List<StudentAverage>> _averages;
  String _period = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _averages = _repository.fetchAverages(
      period: _period.isEmpty ? null : _period,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moyennes et résultats'),
        actions: [
          IconButton(
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: FutureBuilder<List<StudentAverage>>(
        future: _averages,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Impossible de calculer les moyennes : ${snapshot.error}',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: DropdownButtonFormField<String>(
                  initialValue: _period,
                  decoration: const InputDecoration(
                    labelText: 'Période',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: '',
                      child: Text('Toutes les périodes'),
                    ),
                    DropdownMenuItem(
                      value: '1er trimestre',
                      child: Text('1er trimestre'),
                    ),
                    DropdownMenuItem(
                      value: '2e trimestre',
                      child: Text('2e trimestre'),
                    ),
                    DropdownMenuItem(
                      value: '3e trimestre',
                      child: Text('3e trimestre'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _period = value ?? '';
                      _reload();
                    });
                  },
                ),
              ),
              Expanded(
                child: rows.isEmpty
                    ? const Center(
                        child: Text(
                          'Ajoutez des élèves et des évaluations pour voir les résultats.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final row = rows[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${index + 1}'),
                              ),
                              title: Text(row.studentName),
                              subtitle: Text(
                                '${row.completedAssessments}/${row.totalAssessments} évaluation(s) saisie(s)\n'
                                '${row.completedAssessments == 0 ? 'Aucune note saisie' : gradeAppreciation(row.average, 20)}',
                              ),
                              trailing: Text(
                                '${row.average.toStringAsFixed(2)}/20',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AssessmentGradesPage extends StatefulWidget {
  const AssessmentGradesPage({
    super.key,
    required this.assessment,
    required this.repository,
  });

  final Assessment assessment;
  final AssessmentsRepository repository;

  @override
  State<AssessmentGradesPage> createState() => _AssessmentGradesPageState();
}

class _AssessmentGradesPageState extends State<AssessmentGradesPage> {
  late Future<_GradesData> _data;
  final Map<String, TextEditingController> _controllers = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_GradesData> _load() async {
    final results = await Future.wait([
      widget.repository.fetchStudentsForAssessment(widget.assessment),
      widget.repository.fetchGrades(widget.assessment.id),
    ]);
    return _GradesData(
      students: results[0] as List<Student>,
      grades: results[1] as Map<String, double>,
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saisie des notes'),
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            tooltip: 'Enregistrer les notes',
          ),
        ],
      ),
      body: FutureBuilder<_GradesData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Impossible de charger les élèves : ${snapshot.error}',
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          if (data.students.isEmpty) {
            return const Center(
              child: Text('Aucun élève actif dans cette classe.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.assessment.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.assessment.subject} • Note sur ${widget.assessment.maxScore.toStringAsFixed(0)}',
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pour supprimer une note, effacez sa case avec le bouton × puis enregistrez les notes.',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...data.students.map(
                (student) => _GradeRow(
                  student: student,
                  controller: _controllerFor(student, data.grades[student.id]),
                  maxScore: widget.assessment.maxScore,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save),
                label: Text(
                  _saving ? 'Enregistrement...' : 'Enregistrer les notes',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  TextEditingController _controllerFor(Student student, double? value) {
    return _controllers.putIfAbsent(
      student.id,
      () => TextEditingController(text: value?.toString() ?? ''),
    );
  }

  Future<void> _save() async {
    final data = await _data;
    if (!mounted) return;
    final scores = <String, double?>{};
    for (final student in data.students) {
      final text = _controllers[student.id]?.text.trim() ?? '';
      if (text.isEmpty) {
        scores[student.id] = null;
        continue;
      }
      final score = double.tryParse(text.replaceAll(',', '.'));
      if (score == null || score < 0 || score > widget.assessment.maxScore) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'La note de ${student.fullName} doit être comprise entre 0 et ${widget.assessment.maxScore}.',
            ),
          ),
        );
        return;
      }
      scores[student.id] = score;
    }
    setState(() => _saving = true);
    try {
      final synced = await widget.repository.saveGrades(
        assessmentId: widget.assessment.id,
        scores: scores,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              synced
                  ? 'Notes enregistrées et synchronisées.'
                  : 'Notes enregistrées sur cet appareil. '
                        'Synchronisation en attente.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _GradesData {
  const _GradesData({required this.students, required this.grades});

  final List<Student> students;
  final Map<String, double> grades;
}

class _GradeRow extends StatefulWidget {
  const _GradeRow({
    required this.student,
    required this.controller,
    required this.maxScore,
  });

  final Student student;
  final TextEditingController controller;
  final double maxScore;

  @override
  State<_GradeRow> createState() => _GradeRowState();
}

class _GradeRowState extends State<_GradeRow> {
  @override
  Widget build(BuildContext context) {
    final score = double.tryParse(
      widget.controller.text.trim().replaceAll(',', '.'),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.student.fullName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(
              width: 92,
              child: TextField(
                controller: widget.controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  labelText: '/ ${widget.maxScore.toStringAsFixed(0)}',
                  hintText: 'Note',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (score != null && score >= 0 && score <= widget.maxScore)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: SizedBox(
                  width: 100,
                  child: Text(
                    gradeAppreciation(score, widget.maxScore),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
            IconButton(
              onPressed: () {
                widget.controller.clear();
                setState(() {});
              },
              icon: const Icon(Icons.clear),
              tooltip: 'Effacer la note',
            ),
          ],
        ),
      ),
    );
  }
}
