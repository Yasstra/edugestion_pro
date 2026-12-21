import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../workspace/data/active_workspace.dart';
import '../data/school_register.dart';

class EnrollmentSummaryPage extends StatefulWidget {
  const EnrollmentSummaryPage({required this.workspace, super.key});
  final ActiveWorkspace workspace;

  @override
  State<EnrollmentSummaryPage> createState() => _EnrollmentSummaryPageState();
}

class _EnrollmentSummaryPageState extends State<EnrollmentSummaryPage> {
  late Future<_EnrollmentSummary> _summary;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _summary = _load();
  }

  Future<_EnrollmentSummary> _load() async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Connectez-vous pour consulter les effectifs.');
    }
    final profile = await client
        .from('profiles')
        .select('school_id, role')
        .eq('id', userId)
        .maybeSingle();
    if (profile?['role'] != 'admin' || profile?['school_id'] == null) {
      throw StateError('Le tableau des effectifs est réservé à la direction.');
    }
    final activeYears = await client
        .from('school_years')
        .select('id, label')
        .eq('school_id', profile!['school_id'] as String)
        .eq('is_active', true)
        .order('starts_on', ascending: false)
        .limit(1);
    final activeYear = (activeYears as List).isEmpty ? null : activeYears.first;
    final schoolYearId =
        activeYear?['id'] as String? ?? widget.workspace.schoolYearId;
    final yearLabel =
        activeYear?['label'] as String? ?? widget.workspace.yearLabel;
    final rows = await client
        .from('classes')
        .select(
          'id, name, level, school_year_id, students(gender, is_active, exit_on)',
        )
        .eq('school_id', profile['school_id'] as String)
        .eq('school_year_id', schoolYearId ?? '')
        .order('name');
    final classes = <EnrollmentClassRow>[];
    for (final row in rows as List) {
      final record = row as Map<String, dynamic>;
      final today = DateTime.now();
      final students = (record['students'] as List? ?? [])
          .whereType<Map>()
          .where((student) => student['is_active'] != false)
          .where((student) {
            final exitDate = DateTime.tryParse('${student['exit_on'] ?? ''}');
            return exitDate == null ||
                exitDate.isAfter(DateTime(today.year, today.month, today.day));
          })
          .toList();
      final boys = students
          .where((student) => student['gender'] == 'boy')
          .length;
      final girls = students
          .where((student) => student['gender'] == 'girl')
          .length;
      classes.add(
        EnrollmentClassRow(
          name:
              record['name'] as String? ??
              record['level'] as String? ??
              'Classe',
          boys: boys,
          girls: girls,
        ),
      );
    }
    return _EnrollmentSummary(
      schoolName: widget.workspace.schoolName,
      yearLabel: yearLabel,
      schoolYearId: schoolYearId,
      rows: classes,
    );
  }

  Future<void> _archive(_EnrollmentSummary summary) async {
    setState(() => _saving = true);
    try {
      final synced = await SchoolRegistersRepository().save(
        recordType: 'enrollment_summary',
        title: 'Tableau des effectifs · ${summary.yearLabel}',
        recordDate: DateTime.now(),
        period: summary.yearLabel,
        data: {
          'summary':
              'Inscrits : ${summary.total} · Garçons : ${summary.boys} · Filles : ${summary.girls}',
          'rows': summary.rows.map((row) => row.toMap()).toList(),
          'boys': summary.boys,
          'girls': summary.girls,
          'total': summary.total,
          'generated_at': DateTime.now().toIso8601String(),
        },
        status: 'finalized',
        classId: null,
        schoolYearId: summary.schoolYearId,
        schoolYearLabel: summary.yearLabel,
        className: null,
        studentId: null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Le tableau est archivé.'
                : 'Le tableau est archivé sur cet appareil; synchronisation en attente.',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivage impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _print(_EnrollmentSummary summary) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              summary.schoolName,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('Année scolaire : ${summary.yearLabel}'),
            pw.SizedBox(height: 16),
            pw.Text(
              'TABLEAU DES EFFECTIFS',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey500),
              children: [
                _pdfRow(['Classe', 'Garçons', 'Filles', 'Total'], header: true),
                for (final row in summary.rows)
                  _pdfRow([
                    row.name,
                    '${row.boys}',
                    '${row.girls}',
                    '${row.total}',
                  ]),
                _pdfRow([
                  'Total école',
                  '${summary.boys}',
                  '${summary.girls}',
                  '${summary.total}',
                ], header: true),
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Text('Vérifié à partir des listes nominatives actualisées.'),
            pw.SizedBox(height: 28),
            pw.Text(
              'Direction : ____________________________    Date / visa : __________________',
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(
      onLayout: (_) async => Uint8List.fromList(await pdf.save()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tableau des effectifs')),
    body: FutureBuilder<_EnrollmentSummary>(
      future: _summary,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Impossible de calculer les effectifs. Vérifiez votre rôle admin, la classe et l’année scolaire active.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final summary = snapshot.requireData;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${summary.schoolName} · ${summary.yearLabel}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Les effectifs sont calculés depuis les élèves actifs de chaque classe. Vérifiez les listes et les départs avant validation.',
            ),
            const SizedBox(height: 16),
            for (final row in summary.rows)
              Card(
                child: ListTile(
                  title: Text(row.name),
                  subtitle: Text('Garçons ${row.boys} · Filles ${row.girls}'),
                  trailing: Text(
                    '${row.total}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                title: const Text('Total de l’école'),
                subtitle: Text(
                  'Garçons ${summary.boys} · Filles ${summary.girls}',
                ),
                trailing: Text(
                  '${summary.total}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _print(summary),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Imprimer / PDF'),
                ),
                FilledButton.icon(
                  onPressed: _saving ? null : () => _archive(summary),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Valider et archiver'),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

class EnrollmentClassRow {
  const EnrollmentClassRow({
    required this.name,
    required this.boys,
    required this.girls,
  });
  final String name;
  final int boys;
  final int girls;
  int get total => boys + girls;
  Map<String, dynamic> toMap() => {
    'class': name,
    'boys': boys,
    'girls': girls,
    'total': total,
  };
}

class _EnrollmentSummary {
  const _EnrollmentSummary({
    required this.schoolName,
    required this.yearLabel,
    required this.schoolYearId,
    required this.rows,
  });
  final String schoolName;
  final String yearLabel;
  final String? schoolYearId;
  final List<EnrollmentClassRow> rows;
  int get boys => rows.fold(0, (sum, row) => sum + row.boys);
  int get girls => rows.fold(0, (sum, row) => sum + row.girls);
  int get total => boys + girls;
}

pw.TableRow _pdfRow(List<String> values, {bool header = false}) => pw.TableRow(
  decoration: header ? const pw.BoxDecoration(color: PdfColors.grey300) : null,
  children: [
    for (final value in values)
      pw.Padding(
        padding: const pw.EdgeInsets.all(7),
        child: pw.Text(
          value,
          style: pw.TextStyle(
            fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ),
  ],
);
