import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../assessments/data/assessment.dart';
import '../../assessments/data/assessments_repository.dart';
import '../../students/data/student.dart';
import '../../students/data/students_repository.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/school_register.dart';

class SynopticPage extends StatefulWidget {
  const SynopticPage({super.key});

  @override
  State<SynopticPage> createState() => _SynopticPageState();
}

class _SynopticPageState extends State<SynopticPage> {
  final _repository = const AssessmentsRepository();
  late Future<_SynopticData> _data;
  String? _period;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_SynopticData> _load() async {
    final workspace = await WorkspaceRepository().fetchActiveWorkspace();
    final students = await StudentsRepository().fetchStudents(classId: workspace.classId);
    final assessments = (await _repository.fetchAssessments())
        .where((assessment) => assessment.classId == workspace.classId)
        .toList();
    final periods = assessments
        .map((assessment) => assessment.period)
        .whereType<String>()
        .where((period) => period.trim().isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final selected = _period;
    final filtered = assessments
        .where((assessment) => selected == null || assessment.period == selected)
        .toList();
    final grades = await Future.wait(filtered.map((item) => _repository.fetchGrades(item.id)));
    return _SynopticData(
      workspace: workspace,
      students: students,
      assessments: filtered,
      periods: periods,
      rows: _buildRows(students, filtered, grades),
    );
  }

  List<SynopticSubjectRow> _buildRows(
    List<Student> students,
    List<Assessment> assessments,
    List<Map<String, double>> grades,
  ) {
    final scores = <String, Map<String, List<double>>>{};
    for (var index = 0; index < assessments.length; index++) {
      final assessment = assessments[index];
      if (assessment.maxScore <= 0) continue;
      final subject = assessment.subject.trim();
      if (subject.isEmpty) continue;
      final subjectScores = scores.putIfAbsent(subject, () => {});
      for (final grade in grades[index].entries) {
        final scoreOnTen = grade.value / assessment.maxScore * 10;
        subjectScores.putIfAbsent(grade.key, () => []).add(scoreOnTen);
      }
    }

    final studentsById = {for (final student in students) student.id: student};
    final rows = <SynopticSubjectRow>[];
    for (final subject in scores.keys) {
      var lowBoys = 0;
      var lowGirls = 0;
      var highBoys = 0;
      var highGirls = 0;
      var assessed = 0;
      for (final entry in scores[subject]!.entries) {
        final student = studentsById[entry.key];
        if (student == null || entry.value.isEmpty) continue;
        final average = entry.value.reduce((a, b) => a + b) / entry.value.length;
        final low = average < 5;
        assessed++;
        if (student.gender == StudentGender.girl) {
          if (low) {
            lowGirls++;
          } else {
            highGirls++;
          }
        } else if (low) {
          lowBoys++;
        } else {
          highBoys++;
        }
      }
      rows.add(SynopticSubjectRow(
        subject: subject,
        lowBoys: lowBoys,
        lowGirls: lowGirls,
        highBoys: highBoys,
        highGirls: highGirls,
        assessed: assessed,
      ));
    }
    rows.sort((a, b) => a.subject.toLowerCase().compareTo(b.subject.toLowerCase()));
    return rows;
  }

  void _reload() => setState(() => _data = _load());

  Future<void> _print(_SynopticData data) async {
    final document = _makePdf(data);
    await Printing.layoutPdf(
      format: PdfPageFormat.a4.landscape,
      onLayout: (_) async => Uint8List.fromList(await document.save()),
    );
  }

  pw.Document _makePdf(_SynopticData data) {
    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (_) => [
        pw.Text(data.workspace.schoolName, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
        pw.Text('Classe : ${data.workspace.className}   Année scolaire : ${data.workspace.yearLabel}'),
        pw.SizedBox(height: 8),
        pw.Text('TABLEAU SYNOPTIQUE DES RÉSULTATS', style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold)),
        pw.Text('Période : ${_period ?? 'Toutes périodes'} · Seuil : moyenne sur 10'),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey500),
          columnWidths: {
            0: const pw.FlexColumnWidth(1.5),
            for (var i = 1; i < 9; i++) i: const pw.FlexColumnWidth(1),
          },
          children: [
            _pdfRow(['Matière', '< 5 G', '< 5 F', '< 5 T', '% < 5', '≥ 5 G', '≥ 5 F', '≥ 5 T', '% ≥ 5'], header: true),
            for (final row in data.rows)
              _pdfRow([
                row.subject,
                '${row.lowBoys}',
                '${row.lowGirls}',
                '${row.lowTotal}',
                _percent(row.failureRate),
                '${row.highBoys}',
                '${row.highGirls}',
                '${row.highTotal}',
                _percent(row.successRate),
              ]),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Text('La moyenne par matière est calculée sur les notes renseignées pour chaque élève; les élèves sans note dans la matière sont exclus du dénominateur.'),
        pw.SizedBox(height: 22),
        pw.Text('Enseignant(e) : ${data.workspace.teacherName}     Visa : ____________________________'),
      ],
    ));
    return document;
  }

  pw.TableRow _pdfRow(List<String> values, {bool header = false}) => pw.TableRow(
    decoration: header ? const pw.BoxDecoration(color: PdfColors.grey300) : null,
    children: [
      for (final value in values)
        pw.Padding(
          padding: const pw.EdgeInsets.all(5),
          child: pw.Text(value, style: pw.TextStyle(fontSize: 8, fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ),
    ],
  );

  Future<void> _archive(_SynopticData data) async {
    setState(() => _saving = true);
    try {
      final period = _period ?? 'Toutes périodes';
      final summary = 'Classe ${data.workspace.className} · $period · ${data.assessments.length} évaluations';
      final synced = await SchoolRegistersRepository().save(
        recordType: 'synoptic_assessment',
        title: 'Tableau synoptique · ${data.workspace.className} · $period',
        recordDate: DateTime.now(),
        period: period,
        status: 'finalized',
        classId: data.workspace.classId,
        schoolYearId: data.workspace.schoolYearId,
        schoolYearLabel: data.workspace.yearLabel,
        className: data.workspace.className,
        studentId: null,
        data: {
          'summary': summary,
          'rows': data.rows.map((row) => row.toMap()).toList(),
          'assessment_count': data.assessments.length,
          'generated_at': DateTime.now().toIso8601String(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(synced
            ? 'Le tableau a été ajouté aux archives.'
            : 'Le tableau est archivé sur cet appareil; synchronisation en attente.'),
      ));
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Archivage impossible : $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Tableau synoptique'),
      actions: [IconButton(tooltip: 'Actualiser', onPressed: _reload, icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder<_SynopticData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Impossible de préparer le tableau. Vérifiez la connexion et la migration 020.\n${snapshot.error}', textAlign: TextAlign.center)));
        final data = snapshot.requireData;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(child: Text('${data.workspace.className} · ${data.workspace.yearLabel}', style: Theme.of(context).textTheme.titleSmall)),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<String?>(
                      initialValue: _period,
                      decoration: const InputDecoration(labelText: 'Période'),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('Toutes les périodes')),
                        for (final period in data.periods)
                          DropdownMenuItem<String?>(value: period, child: Text(period)),
                      ],
                      onChanged: (value) => setState(() { _period = value; _data = _load(); }),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Les notes sont ramenées sur 10. Une moyenne inférieure à 5 est classée dans « < 5 »; une moyenne égale ou supérieure à 5 dans « ≥ 5 ».', style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: data.rows.isEmpty
                  ? const Center(child: Text('Aucune note enregistrée pour cette période.'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Matière')),
            DataColumn(label: Text('< 5 · G')),
            DataColumn(label: Text('< 5 · F')),
            DataColumn(label: Text('< 5 · T')),
            DataColumn(label: Text('% < 5')),
            DataColumn(label: Text('≥ 5 · G')),
            DataColumn(label: Text('≥ 5 · F')),
            DataColumn(label: Text('≥ 5 · T')),
            DataColumn(label: Text('% ≥ 5')),
                          ],
                          rows: [
                            for (final row in data.rows)
                              DataRow(cells: [
                                DataCell(Text(row.subject)),
                                DataCell(Text('${row.lowBoys}')),
                                DataCell(Text('${row.lowGirls}')),
                                DataCell(Text('${row.lowTotal}')),
                                DataCell(Text(_percent(row.failureRate))),
                                DataCell(Text('${row.highBoys}')),
                                DataCell(Text('${row.highGirls}')),
                                DataCell(Text('${row.highTotal}')),
                                DataCell(Text(_percent(row.successRate))),
                              ]),
                          ],
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(onPressed: data.rows.isEmpty ? null : () => _print(data), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Imprimer / PDF')),
                  FilledButton.icon(onPressed: _saving || data.rows.isEmpty ? null : () => _archive(data), icon: const Icon(Icons.archive_outlined), label: const Text('Valider et archiver')),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class SynopticSubjectRow {
  const SynopticSubjectRow({required this.subject, required this.lowBoys, required this.lowGirls, required this.highBoys, required this.highGirls, required this.assessed});
  final String subject;
  final int lowBoys;
  final int lowGirls;
  final int highBoys;
  final int highGirls;
  final int assessed;
  int get lowTotal => lowBoys + lowGirls;
  int get highTotal => highBoys + highGirls;
  double get successRate => assessed == 0 ? 0 : highTotal / assessed;
  double get failureRate => assessed == 0 ? 0 : lowTotal / assessed;
  Map<String, dynamic> toMap() => {
    'subject': subject,
    'low_boys': lowBoys,
    'low_girls': lowGirls,
    'low_total': lowTotal,
    'high_boys': highBoys,
    'high_girls': highGirls,
    'high_total': highTotal,
    'assessed': assessed,
    'success_rate': successRate,
    'failure_rate': failureRate,
  };
}

class _SynopticData {
  const _SynopticData({required this.workspace, required this.students, required this.assessments, required this.periods, required this.rows});
  final ActiveWorkspace workspace;
  final List<Student> students;
  final List<Assessment> assessments;
  final List<String> periods;
  final List<SynopticSubjectRow> rows;
}

String _percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
