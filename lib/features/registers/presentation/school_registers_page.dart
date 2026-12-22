import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';
import '../../students/data/student.dart';
import '../../students/data/students_repository.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import 'synoptic_page.dart';
import 'enrollment_summary_page.dart';
import '../data/school_register.dart';

class SchoolRegistersPage extends StatefulWidget {
  const SchoolRegistersPage({super.key});

  @override
  State<SchoolRegistersPage> createState() => _SchoolRegistersPageState();
}

class _SchoolRegistersPageState extends State<SchoolRegistersPage> {
  final _repository = SchoolRegistersRepository();
  late Future<_RegisterPageData> _pageData;
  bool _showArchive = false;
  String? _archiveType;
  String? _archiveYear;

  @override
  void initState() {
    super.initState();
    _pageData = _load();
  }

  Future<_RegisterPageData> _load() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) throw StateError('Connectez-vous pour accéder aux registres.');
    Map<String, dynamic>? profile;
    try {
      profile = await client
          .from('profiles')
          .select('role, school_id')
          .eq('id', user.id)
          .maybeSingle();
      if (profile != null) {
        await OfflineStore.instance.writeJson('register_profile_${user.id}', profile);
      }
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson('register_profile_${user.id}');
      if (cached == null) rethrow;
      profile = Map<String, dynamic>.from(cached as Map);
    }
    final isAdmin = profile?['role'] == 'admin';
    ActiveWorkspace workspace;
    try {
      workspace = await WorkspaceRepository().fetchActiveWorkspace();
    } catch (_) {
      if (!isAdmin || profile?['school_id'] == null) rethrow;
      final schoolId = profile!['school_id'] as String;
      final school = await client
          .from('schools')
          .select('name')
          .eq('id', schoolId)
          .maybeSingle();
      final year = await client
          .from('school_years')
          .select('id, label')
          .eq('school_id', schoolId)
          .eq('is_active', true)
          .maybeSingle();
      workspace = ActiveWorkspace(
        classId: '',
        className: '',
        level: '',
        schoolId: schoolId,
        schoolName: school?['name'] as String? ?? '',
        yearLabel: year?['label'] as String? ?? '',
        teacherName: '',
        schoolYearId: year?['id'] as String?,
      );
    }
    final students = workspace.classId.isEmpty
        ? const <Student>[]
        : await StudentsRepository().fetchStudents(classId: workspace.classId);
    final entries = await _repository.fetchEntries();
    return _RegisterPageData(
      workspace: workspace,
      students: students,
      entries: entries,
      isAdmin: isAdmin,
    );
  }

  void _refresh() => setState(() => _pageData = _load());

  Future<void> _openEditor(
    _RegisterPageData pageData,
    RegisterDefinition definition, {
    SchoolRegisterEntry? entry,
  }) async {
    if (definition.id == 'synoptic_assessment') {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const SynopticPage()),
      );
      if (saved == true && mounted) _refresh();
      return;
    }
    if (definition.id == 'enrollment_summary') {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => EnrollmentSummaryPage(workspace: pageData.workspace)),
      );
      if (saved == true && mounted) _refresh();
      return;
    }
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterEntryEditorPage(
          definition: definition,
          workspace: pageData.workspace,
          students: pageData.students,
          entry: entry,
        ),
      ),
    );
    if (saved == true && mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Registres et archives'),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<_RegisterPageData>(
      future: _pageData,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _ErrorView(message: '${snapshot.error}', onRetry: _refresh);
        }
        final pageData = snapshot.requireData;
        final definitions = schoolRegisterDefinitions
            .where((definition) => !definition.adminOnly || pageData.isAdmin)
            .where((definition) => !definition.classScoped || pageData.workspace.classId.isNotEmpty)
            .toList();
        final visibleEntries = pageData.entries
            .where((entry) => _archiveType == null || entry.recordType == _archiveType)
            .where((entry) => _archiveYear == null || entry.yearLabel == _archiveYear)
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, icon: Icon(Icons.edit_note), label: Text('Nouveau document')),
                  ButtonSegment(value: true, icon: Icon(Icons.archive_outlined), label: Text('Archives')),
                ],
                selected: {_showArchive},
                onSelectionChanged: (selection) => setState(() => _showArchive = selection.first),
              ),
            ),
            Expanded(
              child: _showArchive
                  ? _buildArchive(pageData, visibleEntries)
                  : _buildDefinitions(pageData, definitions),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildDefinitions(
    _RegisterPageData pageData,
    List<RegisterDefinition> definitions,
  ) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Card(
        color: Theme.of(context).colorScheme.secondaryContainer,
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Text(
            'Les informations de la classe active sont reprises automatiquement. '
            'Les modèles sont des aides de saisie : vérifiez les formulaires officiels et consignes de votre CEB.',
          ),
        ),
      ),
      const SizedBox(height: 14),
      Text(
        '${pageData.workspace.className.isEmpty ? 'École' : 'Classe : ${pageData.workspace.className}'} · ${pageData.workspace.yearLabel}',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 8),
      ..._definitionSection('Documents de la classe', definitions.where((d) => d.classScoped).toList(), pageData),
      if (pageData.isAdmin) ...[
        const SizedBox(height: 14),
        ..._definitionSection('Documents de la direction', definitions.where((d) => !d.classScoped).toList(), pageData),
      ],
    ],
  );

  List<Widget> _definitionSection(
    String title,
    List<RegisterDefinition> definitions,
    _RegisterPageData pageData,
  ) => [
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
    for (final definition in definitions)
      Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.description_outlined)),
          title: Text(definition.title),
          subtitle: Text(definition.description),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openEditor(pageData, definition),
        ),
      ),
  ];

  Widget _buildArchive(
    _RegisterPageData pageData,
    List<SchoolRegisterEntry> entries,
  ) {
    final definitions = schoolRegisterDefinitions
        .where((definition) => (!definition.adminOnly || pageData.isAdmin)
            && (!definition.classScoped || pageData.workspace.classId.isNotEmpty))
        .toList();
    final years = entries.map((entry) => entry.yearLabel).whereType<String>().toSet().toList()..sort();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<String?>(
                  initialValue: _archiveType,
                  decoration: const InputDecoration(labelText: 'Type de document'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Tous les documents')),
                    for (final definition in definitions)
                      DropdownMenuItem<String?>(value: definition.id, child: Text(definition.title)),
                  ],
                  onChanged: (value) => setState(() => _archiveType = value),
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  initialValue: _archiveYear,
                  decoration: const InputDecoration(labelText: 'Année scolaire'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('Toutes les années')),
                    for (final year in years)
                      DropdownMenuItem<String?>(value: year, child: Text(year)),
                  ],
                  onChanged: (value) => setState(() => _archiveYear = value),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? const Center(child: Text('Aucun document archivé pour le moment.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return Card(
                      child: ListTile(
                        title: Text(entry.title),
                        subtitle: Text(
                          '${entry.definition.title} · ${_dateLabel(entry.recordDate)}'
                          '${entry.className == null ? '' : ' · ${entry.className}'}'
                          '${entry.yearLabel == null ? '' : ' · ${entry.yearLabel}'}'
                          '${entry.period == null ? '' : ' · ${entry.period}'}\n'
                          '${entry.status == 'draft' ? 'Brouillon' : 'Validé'} · version ${entry.revision}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'print') _printEntry(entry, pageData.workspace);
                            if (action == 'history') _showHistory(entry);
                            if (action == 'open' && entry.status == 'draft') {
                              _openEditor(pageData, entry.definition, entry: entry);
                            }
                          },
                          itemBuilder: (_) => [
                            if (entry.status == 'draft') const PopupMenuItem(value: 'open', child: Text('Reprendre le brouillon')),
                            const PopupMenuItem(value: 'print', child: Text('Imprimer / PDF')),
                            const PopupMenuItem(value: 'history', child: Text('Historique des versions')),
                          ],
                        ),
                        onTap: () => _showEntryDetails(entry, pageData),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _studentName(SchoolRegisterEntry entry, _RegisterPageData pageData) {
    for (final student in pageData.students) {
      if (student.id == entry.studentId) return student.fullName;
    }
    return 'Dossier élève';
  }

  Future<void> _showHistory(SchoolRegisterEntry entry) async {
    try {
      final revisions = await _repository.fetchRevisions(entry.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Historique des versions'),
          content: SizedBox(
            width: 520,
            child: revisions.isEmpty
                ? const Text('Aucune correction antérieure enregistrée.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: revisions.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final revision = revisions[index];
                      final snapshot = revision.snapshot;
                      final data = Map<String, dynamic>.from(snapshot['data'] as Map? ?? {});
                      return ListTile(
                        title: Text('Version ${revision.revision} · ${snapshot['status'] == 'finalized' ? 'validée' : 'brouillon'}'),
                        subtitle: Text(
                          '${snapshot['title'] ?? entry.title} · ${_dateLabel(DateTime.parse('${snapshot['record_date']}'))}\n'
                          '${data.entries.map((item) => '${item.key}: ${item.value}').join(' · ')}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Historique indisponible : $error')));
      }
    }
  }

  void _showEntryDetails(SchoolRegisterEntry entry, _RegisterPageData pageData) {
    final savedRows = _snapshotRows(entry);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(entry.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('${entry.definition.title} · ${_dateLabel(entry.recordDate)}'
                '${entry.className == null ? '' : ' · ${entry.className}'}'
                '${entry.yearLabel == null ? '' : ' · ${entry.yearLabel}'} · version ${entry.revision}'),
            const Divider(height: 24),
            if (entry.studentId != null)
              Text('Élève : ${_studentName(entry, pageData)}'),
            for (final field in entry.definition.fields)
              if (entry.data[field.key] != null && '${entry.data[field.key]}'.isNotEmpty) ...[
                Text(field.label, style: Theme.of(context).textTheme.labelLarge),
                Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_fieldValue(field, entry.data[field.key]))),
              ],
            if (entry.recordType == 'staff_evaluation' && entry.data['overall_score'] != null)
              Text('Note globale : ${entry.data['overall_score']}/10', style: Theme.of(context).textTheme.titleMedium),
            if (savedRows.isNotEmpty && entry.recordType == 'synoptic_assessment') ...[
              Text('Résultats par matière', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final row in savedRows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${row['subject']}: < 5 — G ${row['low_boys']}, F ${row['low_girls']}, T ${row['low_total']}; '
                    '${((row['failure_rate'] as num? ?? 0) * 100).toStringAsFixed(1)}% · '
                    '≥ 5 — G ${row['high_boys']}, F ${row['high_girls']}, T ${row['high_total']}; '
                    '${((row['success_rate'] as num? ?? 0) * 100).toStringAsFixed(1)}%',
                  ),
                ),
            ],
            if (savedRows.isNotEmpty && entry.recordType == 'enrollment_summary') ...[
              Text('Effectifs par classe', style: Theme.of(context).textTheme.titleMedium),
              for (final row in savedRows)
                Text('${row['class']}: garçons ${row['boys']}, filles ${row['girls']}, total ${row['total']}'),
            ],
            if (entry.status == 'finalized') const Chip(label: Text('Document validé et archivé')),
          ],
        ),
      ),
    );
  }

  Future<void> _printEntry(SchoolRegisterEntry entry, ActiveWorkspace workspace) async {
    final document = pw.Document();
    final savedRows = _snapshotRows(entry);
    document.addPage(pw.MultiPage(
      pageFormat: entry.recordType == 'synoptic_assessment'
          ? PdfPageFormat.a4.landscape
          : PdfPageFormat.a4,
      build: (_) => [
        pw.Text(workspace.schoolName, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('Année scolaire : ${entry.yearLabel ?? workspace.yearLabel}'
            '${(entry.className ?? workspace.className).isEmpty ? '' : '   Classe : ${entry.className ?? workspace.className}'}'),
        pw.SizedBox(height: 16),
        pw.Text(entry.definition.title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.Text('${entry.title} · ${_dateLabel(entry.recordDate)}${entry.period == null ? '' : ' · ${entry.period}'}'),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400),
          columnWidths: entry.recordType == 'synoptic_assessment'
              ? {0: const pw.FlexColumnWidth(1.5), for (var i = 1; i < 9; i++) i: const pw.FlexColumnWidth(1)}
              : {0: const pw.FlexColumnWidth(1), 1: const pw.FlexColumnWidth(2)},
          children: [
            if (savedRows.isNotEmpty && entry.recordType == 'synoptic_assessment') ...[
              _pdfTableRow(['Matière', '< 5 G', '< 5 F', '< 5 T', '% < 5', '≥ 5 G', '≥ 5 F', '≥ 5 T', '% ≥ 5'], header: true),
              for (final row in savedRows)
                _pdfTableRow([
                  '${row['subject'] ?? ''}',
                  '${row['low_boys'] ?? 0}', '${row['low_girls'] ?? 0}', '${row['low_total'] ?? 0}',
                  '${(((row['failure_rate'] as num?) ?? 0) * 100).toStringAsFixed(1)}%',
                  '${row['high_boys'] ?? 0}', '${row['high_girls'] ?? 0}', '${row['high_total'] ?? 0}',
                  '${(((row['success_rate'] as num?) ?? 0) * 100).toStringAsFixed(1)}%',
                ]),
            ] else if (savedRows.isNotEmpty && entry.recordType == 'enrollment_summary') ...[
              _pdfTableRow(['Classe', 'Garçons', 'Filles', 'Total'], header: true),
              for (final row in savedRows)
                _pdfTableRow(['${row['class'] ?? ''}', '${row['boys'] ?? 0}', '${row['girls'] ?? 0}', '${row['total'] ?? 0}']),
            ] else ...[
            for (final field in entry.definition.fields)
              if (entry.data[field.key] != null && '${entry.data[field.key]}'.isNotEmpty)
                pw.TableRow(children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(field.label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                  pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text(_fieldValue(field, entry.data[field.key]))),
                ]),
            if (entry.recordType == 'staff_evaluation' && entry.data['overall_score'] != null)
              pw.TableRow(children: [
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text('Note globale (/10)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: pw.Text('${entry.data['overall_score']}')),
              ]),
            ],
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text('Statut : ${entry.status == 'finalized' ? 'Validé' : 'Brouillon'} · version ${entry.revision}'),
        pw.SizedBox(height: 28),
        pw.Text('Visa / signature : ____________________________________________'),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) async => Uint8List.fromList(await document.save()));
  }

  List<Map<String, dynamic>> _snapshotRows(SchoolRegisterEntry entry) {
    if (!{'synoptic_assessment', 'enrollment_summary'}.contains(entry.recordType) || entry.data['rows'] is! List) {
      return const [];
    }
    return (entry.data['rows'] as List)
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  String _fieldValue(RegisterField field, dynamic value) =>
      field.kind == RegisterFieldKind.boolean
          ? (value == true ? 'Vérifié' : 'À vérifier')
          : '$value';

  pw.TableRow _pdfTableRow(List<String> values, {bool header = false}) => pw.TableRow(
    decoration: header ? const pw.BoxDecoration(color: PdfColors.grey300) : null,
    children: [
      for (final value in values)
        pw.Padding(
          padding: const pw.EdgeInsets.all(5),
          child: pw.Text(value, style: pw.TextStyle(fontSize: 8, fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ),
    ],
  );
}

class RegisterEntryEditorPage extends StatefulWidget {
  const RegisterEntryEditorPage({
    required this.definition,
    required this.workspace,
    required this.students,
    this.entry,
    super.key,
  });

  final RegisterDefinition definition;
  final ActiveWorkspace workspace;
  final List<Student> students;
  final SchoolRegisterEntry? entry;

  @override
  State<RegisterEntryEditorPage> createState() => _RegisterEntryEditorPageState();
}

class _RegisterEntryEditorPageState extends State<RegisterEntryEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  final _checks = <String, bool>{};
  late final TextEditingController _titleController;
  late final TextEditingController _periodController;
  late DateTime _recordDate;
  String? _studentId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _titleController = TextEditingController(text: entry?.title ?? widget.definition.title);
    _periodController = TextEditingController(text: entry?.period ?? '');
    _recordDate = entry?.recordDate ?? DateTime.now();
    _studentId = entry?.studentId;
    for (final field in widget.definition.fields) {
      if (field.kind == RegisterFieldKind.boolean) {
        _checks[field.key] = entry?.data[field.key] as bool? ?? false;
      } else if (field.kind != RegisterFieldKind.student) {
        _controllers[field.key] = TextEditingController(
          text: '${entry?.data[field.key] ?? ''}',
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _periodController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _selectRecordDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _recordDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _recordDate = selected);
  }

  Future<void> _selectFieldDate(String key) async {
    final controller = _controllers[key]!;
    final initial = DateTime.tryParse(controller.text) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    controller.text = selected.toIso8601String().substring(0, 10);
  }

  Future<void> _save(String status) async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    if (widget.definition.id == 'supplies_stock' && _stockRemaining() < 0) {
      messenger.showSnackBar(const SnackBar(content: Text('La quantité distribuée ne peut pas dépasser le stock disponible.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{};
      for (final field in widget.definition.fields) {
        if (field.kind == RegisterFieldKind.boolean) {
          data[field.key] = _checks[field.key] ?? false;
          continue;
        }
        if (field.kind == RegisterFieldKind.student) {
          for (final student in widget.students) {
            if (student.id == _studentId) {
              data[field.key] = student.fullName;
              break;
            }
          }
          continue;
        }
        final value = _controllers[field.key]!.text.trim();
        if (field.kind == RegisterFieldKind.number && value.isNotEmpty) {
          data[field.key] = double.parse(value.replaceAll(',', '.'));
        } else {
          data[field.key] = value;
        }
      }
      if (widget.definition.id == 'staff_evaluation') {
        final total = _evaluationScore();
        if (total != null) data['overall_score'] = total;
      }
      final synced = await SchoolRegistersRepository().save(
        id: widget.entry?.id,
        recordType: widget.definition.id,
        title: _titleController.text,
        recordDate: _recordDate,
        period: _periodController.text,
        data: data,
        status: status,
      classId: widget.definition.classScoped ? widget.workspace.classId : null,
        schoolYearId: widget.workspace.schoolYearId,
        schoolYearLabel: widget.workspace.yearLabel,
        className: widget.definition.classScoped ? widget.workspace.className : null,
        studentId: _studentId,
      );
      if (mounted) {
        if (!synced) {
          messenger.showSnackBar(const SnackBar(content: Text('Brouillon enregistré sur cet appareil; synchronisation en attente.')));
        }
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Enregistrement impossible : $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final definition = widget.definition;
    final hasStudentField = definition.fields.any((field) => field.kind == RegisterFieldKind.student);
    return Scaffold(
      appBar: AppBar(title: Text(widget.entry == null ? definition.title : 'Reprendre le brouillon')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Les champs sont enregistrés dans le dossier de ${definition.classScoped ? 'la classe ${widget.workspace.className}' : 'l’école ${widget.workspace.schoolName}'}.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Titre du document'),
              validator: (value) => value == null || value.trim().isEmpty ? 'Le titre est obligatoire.' : null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _selectRecordDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('Date : ${_dateLabel(_recordDate)}'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _periodController,
              decoration: const InputDecoration(labelText: 'Période (facultatif)', hintText: 'Ex. octobre, 1er trimestre'),
            ),
            if (hasStudentField) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _studentId,
                decoration: const InputDecoration(labelText: 'Élève'),
                items: [
                  for (final student in widget.students)
                    DropdownMenuItem(value: student.id, child: Text(student.fullName)),
                ],
                onChanged: (value) => setState(() => _studentId = value),
                validator: (value) => value == null ? 'Choisissez un élève.' : null,
              ),
            ],
            const SizedBox(height: 8),
            for (final field in definition.fields)
              if (field.kind == RegisterFieldKind.boolean)
                CheckboxListTile(
                  value: _checks[field.key] ?? false,
                  title: Text(field.label),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) => setState(() => _checks[field.key] = value ?? false),
                )
              else if (field.kind != RegisterFieldKind.student) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _controllers[field.key],
                  readOnly: field.kind == RegisterFieldKind.date,
                  onTap: field.kind == RegisterFieldKind.date
                      ? () => _selectFieldDate(field.key)
                      : null,
                  onChanged: definition.id == 'supplies_stock'
                      ? (_) => setState(() {})
                      : definition.id == 'staff_evaluation'
                      ? (_) => setState(() {})
                      : null,
                  keyboardType: switch (field.kind) {
                    RegisterFieldKind.number => const TextInputType.numberWithOptions(decimal: true),
                    RegisterFieldKind.multiline => TextInputType.multiline,
                    _ => TextInputType.text,
                  },
                  minLines: field.kind == RegisterFieldKind.multiline ? 3 : 1,
                  maxLines: field.kind == RegisterFieldKind.multiline ? 5 : 1,
                  decoration: InputDecoration(labelText: field.label, hintText: field.hint),
                  validator: (value) => _validateField(field, value),
                ),
              ],
            if (definition.id == 'supplies_stock') ...[
              const SizedBox(height: 10),
              Text(
                'Stock restant estimé : ${_stockRemaining().toStringAsFixed(0)} '
                '(initial + reçues − distribuées)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
            if (definition.id == 'staff_evaluation') ...[
              const SizedBox(height: 12),
              Text('Note globale calculée : ${_evaluationTotal()}', style: Theme.of(context).textTheme.titleSmall),
              const Text('Les montants et critères doivent être contrôlés avec la Fiche B officielle en vigueur. Les signatures sont recueillies sur le formulaire officiel.'),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : () => _save('finalized'),
              icon: _saving ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check_circle_outline),
              label: const Text('Valider et archiver'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _save('draft'),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Enregistrer le brouillon'),
            ),
            const SizedBox(height: 16),
            const Text('Un document validé est conservé dans les archives et ne peut plus être modifié. Une correction devra être enregistrée comme un nouveau document.', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  double _stockRemaining() {
    double value(String key) =>
        double.tryParse(_controllers[key]?.text.trim().replaceAll(',', '.') ?? '') ?? 0;
    return value('opening') + value('received') - value('issued');
  }

  String? _validateField(RegisterField field, String? value) {
    final text = value?.trim() ?? '';
    if (field.required && text.isEmpty) return 'Ce champ est obligatoire.';
    if (field.kind != RegisterFieldKind.number || text.isEmpty) return null;
    final number = double.tryParse(text.replaceAll(',', '.'));
    if (number == null || !number.isFinite) return 'Saisissez un nombre valide.';
    final limit = switch (field.key) {
      'professional_skill' => 12.0,
      'professional_conscience' || 'public_service' => 4.0,
      _ => double.infinity,
    };
    if (number < 0 || number > limit) return 'Valeur autorisée : de 0 à ${limit.toStringAsFixed(0)}.';
    return null;
  }

  double? _evaluationScore() {
    double? value(String key) => double.tryParse(
      _controllers[key]?.text.trim().replaceAll(',', '.') ?? '',
    );
    final skill = value('professional_skill');
    final conscience = value('professional_conscience');
    final service = value('public_service');
    if (skill == null || conscience == null || service == null) return null;
    return (skill + conscience + service) / 2;
  }

  String _evaluationTotal() {
    final total = _evaluationScore();
    return total == null ? 'complétez les trois critères' : '${total.toStringAsFixed(2)}/10';
  }
}

class _RegisterPageData {
  const _RegisterPageData({required this.workspace, required this.students, required this.entries, required this.isAdmin});
  final ActiveWorkspace workspace;
  final List<Student> students;
  final List<SchoolRegisterEntry> entries;
  final bool isAdmin;
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined, size: 40),
        const SizedBox(height: 12),
        const Text('Impossible de charger les registres. Vérifiez la connexion et la migration Supabase 020.'),
        const SizedBox(height: 8),
        Text(message, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
      ]),
    ),
  );
}

String _dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
