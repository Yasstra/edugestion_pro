import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../settings/data/settings_repository.dart';
import '../../students/data/student.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../../communications/presentation/supervisor_whatsapp_page.dart';
import '../data/attendance_repository.dart';

class MonthlyAttendancePage extends StatefulWidget {
  const MonthlyAttendancePage({super.key});

  @override
  State<MonthlyAttendancePage> createState() => _MonthlyAttendancePageState();
}

class _MonthlyAttendancePageState extends State<MonthlyAttendancePage> {
  final _repository = AttendanceRepository();
  late DateTime _month;
  late Future<MonthlyAttendanceReport> _summary;
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _reload();
  }

  void _reload() => _summary = _repository.fetchMonthlySummary(month: _month);

  void _changeMonth(int difference) {
    setState(() {
      _month = DateTime(_month.year, _month.month + difference);
      _reload();
    });
  }

  Future<void> _shareReportWithSupervisor() async {
    try {
      final report = await _summary;
      final workspace = await WorkspaceRepository().fetchActiveWorkspace();
      final lateCount = report.rows.fold<int>(0, (sum, row) => sum + row.late);
      final text = [
        'École : ${workspace.schoolName}',
        'Classe : ${workspace.className} (${workspace.level})',
        'Année : ${workspace.yearLabel}',
        'Période : ${_monthLabel(_month)}',
        'Élèves : ${report.total.studentCount}',
        'Absences : ${report.total.absences}',
        'Retards : $lateCount',
        'Présences effectives : ${report.total.effectiveAttendances} / ${report.total.possibleAttendances}',
        'Taux de présence : ${_percent(report.total.presenceRate)}',
      ].join('\n');
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => SupervisorWhatsAppPage(initialReport: text),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Préparation du rapport impossible : $error')),
        );
      }
    }
  }

  Future<void> _exportCsv() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final report = await _summary;
      final buffer = StringBuffer();
      final monthName = _monthLabel(_month).toUpperCase();
      buffer.writeln('BILAN MENSUEL DE FRÉQUENTATION SCOLAIRE - $monthName');
      buffer.writeln('Demi-journées enregistrées : ${report.recordedHalfDays}');
      buffer.writeln('');
      buffer.writeln(
        'Matricule,Nom,Genre,Séances possibles,Présences,Absences,Retards,Excusés,Taux de présence,Taux d\'absence',
      );
      for (final row in report.rows) {
        final gender = row.student.gender == StudentGender.girl
            ? 'Fille'
            : 'Garçon';
        final reg = row.student.registration;
        final name = '"${row.student.fullName.replaceAll('"', '""')}"';
        final pRate = row.presenceRate != null
            ? '${(row.presenceRate! * 100).toStringAsFixed(1)}%'
            : '—';
        final aRate = row.absenceRate != null
            ? '${(row.absenceRate! * 100).toStringAsFixed(1)}%'
            : '—';
        buffer.writeln(
          '$reg,$name,$gender,${row.possibleSessions},${row.present},${row.absent},${row.late},${row.excused},$pRate,$aRate',
        );
      }
      buffer.writeln('');
      buffer.writeln('SYNTHÈSE DU MOIS');
      buffer.writeln(
        'Catégorie,Effectif,Présences possibles,Absences totales,Présences effectives,Taux de présence',
      );
      buffer.writeln(
        'Garçons,${report.boys.studentCount},${report.boys.possibleAttendances},${report.boys.absences},${report.boys.effectiveAttendances},${_percent(report.boys.presenceRate)}',
      );
      buffer.writeln(
        'Filles,${report.girls.studentCount},${report.girls.possibleAttendances},${report.girls.absences},${report.girls.effectiveAttendances},${_percent(report.girls.presenceRate)}',
      );
      buffer.writeln(
        'Total Général,${report.total.studentCount},${report.total.possibleAttendances},${report.total.absences},${report.total.effectiveAttendances},${_percent(report.total.presenceRate)}',
      );

      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Tableau CSV copié dans le presse-papier ! Vous pouvez le coller directement dans Excel.',
          ),
          duration: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Impossible d’exporter en CSV : $e')),
      );
    }
  }

  Future<void> _printPdf() async {
    setState(() => _isPrinting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final report = await _summary;
      final settings = await const SettingsRepository().fetchCurrentSettings();
      final workspace = await WorkspaceRepository().fetchActiveWorkspace();
      final logoBytes = await const SettingsRepository().downloadSchoolLogo(
        settings.schoolLogoPath,
      );

      await Printing.layoutPdf(
        format: PdfPageFormat.a4.landscape,
        onLayout: (format) =>
            _buildPdf(format, report, settings, workspace, logoBytes),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Impossible d’imprimer le bilan mensuel : $e')),
      );
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<Uint8List> _buildPdf(
    PdfPageFormat format,
    MonthlyAttendanceReport report,
    CurrentSettings settings,
    ActiveWorkspace workspace,
    Uint8List? logoBytes,
  ) async {
    final pdf = pw.Document();
    final monthName = _monthLabel(_month);

    final summaryRows = [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Catégorie',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Effectif',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Présences possibles',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Absences totales',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Présences effectives',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              'Taux de présence',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            ),
          ),
        ],
      ),
      pw.TableRow(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text('Garçons', style: const pw.TextStyle(fontSize: 8)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.boys.studentCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.boys.possibleAttendances}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.boys.absences}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.boys.effectiveAttendances}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              _percent(report.boys.presenceRate),
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
      pw.TableRow(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text('Filles', style: const pw.TextStyle(fontSize: 8)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.girls.studentCount}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.girls.possibleAttendances}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.girls.absences}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.girls.effectiveAttendances}',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              _percent(report.girls.presenceRate),
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey100),
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              'Total Général',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.total.studentCount}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.total.possibleAttendances}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.total.absences}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              '${report.total.effectiveAttendances}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              _percent(report.total.presenceRate),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
            ),
          ),
        ],
      ),
    ];

    pdf.addPage(
      pw.Page(
        pageFormat: format,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        settings.schoolName.isNotEmpty
                            ? settings.schoolName.toUpperCase()
                            : 'ÉCOLE PRIMAIRE',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      if (settings.territorialHierarchy.isNotEmpty)
                        pw.Text(
                          settings.territorialHierarchy,
                          style: const pw.TextStyle(fontSize: 9),
                        )
                      else if (settings.district.isNotEmpty)
                        pw.Text(
                          'CEB / Circonscription : ${settings.district}',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      pw.Text(
                        'Classe : ${workspace.className.isNotEmpty ? workspace.className : workspace.level}   •   Année scolaire : ${settings.yearLabel}',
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
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'ÉTAT MENSUEL DE FRÉQUENTATION SCOLAIRE — ${monthName.toUpperCase()}',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Nombre de demi-journées d’enseignement enregistrées : ${report.recordedHalfDays}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontStyle: pw.FontStyle.italic,
                  ),
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                '1. Tableau récapitulatif officiel',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400),
                children: summaryRows,
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                '2. Élèves ayant cumulé le plus d’absences',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              pw.SizedBox(height: 4),
              ...report.rows.where((r) => r.totalAbsences > 0).take(5).map((r) {
                return pw.Bullet(
                  text:
                      '${r.student.fullName} : ${r.totalAbsences} absence(s) (dont ${r.excused} excusée(s))  •  Taux de présence : ${_percent(r.presenceRate)}',
                  style: const pw.TextStyle(fontSize: 8),
                );
              }),
              pw.Spacer(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'L’Enseignant(e) titulaire',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        settings.teacherName,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Visa du Directeur de l’École',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.SizedBox(height: 28),
                      pw.Text(
                        settings.directorName,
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Bilan mensuel des présences'),
      actions: [
        IconButton(
          onPressed: _exportCsv,
          icon: const Icon(Icons.table_chart_outlined),
          tooltip: 'Exporter en tableau CSV (Excel)',
        ),
        IconButton(
          onPressed: _shareReportWithSupervisor,
          icon: const Icon(Icons.send_to_mobile_outlined),
          tooltip: 'Partager la synthèse par WhatsApp',
        ),
        IconButton(
          onPressed: _isPrinting ? null : _printPdf,
          icon: _isPrinting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.print_outlined),
          tooltip: 'Imprimer le bilan officiel (PDF)',
        ),
        IconButton(
          onPressed: () => setState(_reload),
          icon: const Icon(Icons.refresh),
          tooltip: 'Actualiser le bilan',
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _changeMonth(-1),
                tooltip: 'Mois précédent',
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _monthLabel(_month),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                tooltip: 'Mois suivant',
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<MonthlyAttendanceReport>(
            future: _summary,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Impossible de charger le bilan. Vérifiez la connexion et la migration des présences.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => setState(_reload),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final report = snapshot.data!;
              final rows = report.rows;
              if (rows.isEmpty) {
                return const Center(
                  child: Text('Aucun élève dans cette classe.'),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length + 4,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _RegisterSummaryHeader(report: report);
                  }
                  if (index < 4) {
                    final groups = [
                      ('Garçons', report.boys),
                      ('Filles', report.girls),
                      ('Total', report.total),
                    ];
                    final (label, summary) = groups[index - 1];
                    return _AttendanceGroupCard(
                      label: label,
                      summary: summary,
                      recordedHalfDays: report.recordedHalfDays,
                    );
                  }
                  final row = rows[index - 4];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          row.student.lastName.isEmpty
                              ? '?'
                              : row.student.lastName[0].toUpperCase(),
                        ),
                      ),
                      title: Text(row.student.fullName),
                      subtitle: Text(
                        '${row.recordedSessions} appel(s) renseigné(s)\n'
                        'Présent : ${row.present} · Absent : ${row.absent} · '
                        'Retard : ${row.late} · Excusé : ${row.excused}\n'
                        'Effectif : ${row.effectiveSessions} / '
                        '${row.possibleSessions} · Présence : '
                        '${_percent(row.presenceRate)} · Absence : '
                        '${_percent(row.absenceRate)}',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );

  String _monthLabel(DateTime month) {
    const names = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    return '${names[month.month - 1]} ${month.year}';
  }

  String _percent(double? rate) =>
      rate == null ? '—' : '${(rate * 100).toStringAsFixed(1)} %';
}

class _RegisterSummaryHeader extends StatelessWidget {
  const _RegisterSummaryHeader({required this.report});

  final MonthlyAttendanceReport report;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registre du mois',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${report.recordedHalfDays} demi-journée(s) avec appel enregistré',
          ),
          const SizedBox(height: 4),
          Text(
            'Une ancienne entrée « journée » compte pour deux demi-journées. '
            'Les absences excusées sont incluses; les retards comptent comme présence.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class _AttendanceGroupCard extends StatelessWidget {
  const _AttendanceGroupCard({
    required this.label,
    required this.summary,
    required this.recordedHalfDays,
  });

  final String label;
  final AttendanceGroupSummary summary;
  final int recordedHalfDays;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text('Effectif : ${summary.studentCount}'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Présences possibles : ${summary.possibleAttendances} '
            '(${summary.studentCount} × $recordedHalfDays demi-journées)',
          ),
          const SizedBox(height: 8),
          Text(
            'Présences effectives : ${summary.effectiveAttendances} · '
            'Taux : ${_percent(summary.presenceRate)}',
          ),
          Text(
            'Absences (dont excusées) : ${summary.absences} · '
            'Taux : ${_percent(summary.absenceRate)}',
          ),
        ],
      ),
    ),
  );

  String _percent(double? rate) =>
      rate == null ? '—' : '${(rate * 100).toStringAsFixed(1)} %';
}
