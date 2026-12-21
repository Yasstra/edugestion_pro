import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/offline/offline_store.dart';

class ClassMaterialsPage extends StatefulWidget {
  const ClassMaterialsPage({super.key});

  @override
  State<ClassMaterialsPage> createState() => _ClassMaterialsPageState();
}

class _ClassMaterialsPageState extends State<ClassMaterialsPage> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _materials = [];
  String? _classFilter;
  String? _typeFilter;
  String _subjectFilter = '';
  bool _loading = true;
  bool _saving = false;

  static const _types = <String, String>{
    'homework': 'Devoir',
    'quarterly_assessment': 'Évaluation trimestrielle',
    'mock_exam_cm2': 'Examen blanc CM2',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final schoolId = await _schoolId();
      final userId = _client.auth.currentUser!.id;
      final profile = await _client
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .single();
      var classQuery = _client
          .from('classes')
          .select('id, name, level, school_year_id, school_years(label)')
          .eq('school_id', schoolId);
      if (profile['role'] != 'admin') {
        classQuery = classQuery.eq('teacher_id', userId);
      }
      final classes = await classQuery.order('name');
      final rows = await _client
          .from('class_materials')
          .select('*, classes(name, level), school_years(label)')
          .order('material_date', ascending: false)
          .limit(500);
      if (!mounted) return;
      setState(() {
        _classes = List<Map<String, dynamic>>.from(classes);
        _materials = List<Map<String, dynamic>>.from(rows);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('Chargement impossible : $error');
    }
  }

  Future<String> _schoolId() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Connectez-vous pour continuer.');
    final profile = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', user.id)
        .single();
    final schoolId = profile['school_id'] as String?;
    if (schoolId == null) throw StateError('Aucune école liée à ce compte.');
    return schoolId;
  }

  List<Map<String, dynamic>> get _visibleMaterials => _materials.where((item) {
    if (_classFilter != null && item['class_id'] != _classFilter) return false;
    if (_typeFilter != null && item['material_type'] != _typeFilter) {
      return false;
    }
    if (_subjectFilter.trim().isNotEmpty &&
        !(item['subject'] as String).toLowerCase().contains(
          _subjectFilter.trim().toLowerCase(),
        )) {
      return false;
    }
    return true;
  }).toList();

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addMaterial() async {
    if (_classes.isEmpty) {
      _message('Aucune classe disponible pour votre école.');
      return;
    }
    final result = await showDialog<_MaterialDraft>(
      context: context,
      barrierDismissible: !_saving,
      builder: (_) => _MaterialDialog(classes: _classes),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    String? uploadedPath;
    try {
      final schoolId = await _schoolId();
      final id = _client.auth.currentUser == null
          ? throw StateError('Session expirée.')
          : _client.auth.currentUser!.id;
      String? filePath;
      if (result.file != null) {
        final file = result.file!;
        final ext = file.extension?.toLowerCase();
        if (file.bytes == null || (ext != 'pdf' && ext != 'docx')) {
          throw StateError('Choisissez un fichier PDF ou Word (.docx) valide.');
        }
        final mime = ext == 'pdf'
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
        final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
        uploadedPath = '$schoolId/${result.classId}/${result.id}/$safeName';
        await _client.storage
            .from('class-materials')
            .uploadBinary(
              uploadedPath,
              file.bytes!,
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
        filePath = uploadedPath;
      }
      final selectedClass = _classes.firstWhere(
        (c) => c['id'] == result.classId,
      );
      await _client.from('class_materials').insert({
        'id': result.id,
        'school_id': schoolId,
        'school_year_id': selectedClass['school_year_id'],
        'class_id': result.classId,
        'teacher_id': id,
        'material_type': result.type,
        'subject': result.subject,
        'title': result.title,
        'period': result.period.isEmpty ? null : result.period,
        'material_date': result.date.toIso8601String().substring(0, 10),
        'content': result.content.trim().isEmpty ? null : result.content.trim(),
        'file_path': filePath,
        'file_name': result.file?.name,
        'file_mime_type': result.file == null
            ? null
            : result.file!.extension?.toLowerCase() == 'pdf'
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'file_size': result.file?.size,
      });
      if (mounted) _message('Document ajouté à l’archive.');
      await _load();
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await _client.storage.from('class-materials').remove([uploadedPath]);
        } catch (_) {}
      }
      if (mounted) _message('Enregistrement impossible : $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openFile(String path) async {
    try {
      final url = await _client.storage
          .from('class-materials')
          .createSignedUrl(path, 300);
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('Aucune application ne peut ouvrir ce fichier.');
      }
    } catch (error) {
      _message('Ouverture impossible : $error');
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette archive ?'),
        content: Text('« ${item['title']} » sera supprimé définitivement.'),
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
    if (confirm != true) return;
    try {
      await _client.from('class_materials').delete().eq('id', item['id']);
      final path = item['file_path'] as String?;
      if (path != null) {
        await _client.storage.from('class-materials').remove([path]);
      }
      await _load();
    } catch (error) {
      _message('Suppression impossible : $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleMaterials;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devoirs et évaluations'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _addMaterial,
        icon: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String?>(
                        initialValue: _classFilter,
                        decoration: const InputDecoration(
                          labelText: 'Classe',
                          prefixIcon: Icon(Icons.class_outlined),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Toutes les classes'),
                          ),
                          ..._classes.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c['id'] as String,
                              child: Text('${c['name']} · ${c['level']}'),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _classFilter = value),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: _typeFilter,
                              decoration: const InputDecoration(
                                labelText: 'Type de document',
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('Tous les types'),
                                ),
                                ..._types.entries.map(
                                  (e) => DropdownMenuItem<String?>(
                                    value: e.key,
                                    child: Text(e.value),
                                  ),
                                ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _typeFilter = value),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              decoration: const InputDecoration(
                                labelText: 'Matière',
                                prefixIcon: Icon(Icons.search),
                              ),
                              onChanged: (value) =>
                                  setState(() => _subjectFilter = value),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: visible.isEmpty
                      ? const Center(
                          child: Text('Aucun document dans cette sélection.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                          itemCount: visible.length,
                          itemBuilder: (context, index) =>
                              _materialCard(visible[index]),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _materialCard(Map<String, dynamic> item) {
    final filePath = item['file_path'] as String?;
    final cls = item['classes'] as Map<String, dynamic>?;
    final year = item['school_years'] as Map<String, dynamic>?;
    final date = DateTime.tryParse(item['material_date'] as String? ?? '');
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            filePath == null ? Icons.edit_note : Icons.description_outlined,
          ),
        ),
        title: Text(item['title'] as String),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${_types[item['material_type']]} · ${item['subject']}'),
            Text(
              '${cls?['name'] ?? ''} (${cls?['level'] ?? ''}) · ${year?['label'] ?? ''}${date == null ? '' : ' · ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'}',
            ),
            if ((item['period'] as String?)?.isNotEmpty == true)
              Text('Période : ${item['period']}'),
            if ((item['content'] as String?)?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  item['content'] as String,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (item['file_name'] != null)
              Text('Fichier : ${item['file_name']}'),
          ],
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'open' && filePath != null) _openFile(filePath);
            if (value == 'delete') _delete(item);
          },
          itemBuilder: (_) => [
            if (filePath != null)
              const PopupMenuItem(
                value: 'open',
                child: Text('Ouvrir le fichier'),
              ),
            const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
          ],
        ),
      ),
    );
  }
}

class _MaterialDraft {
  const _MaterialDraft({
    required this.id,
    required this.classId,
    required this.type,
    required this.subject,
    required this.title,
    required this.period,
    required this.date,
    required this.content,
    this.file,
  });
  final String id, classId, type, subject, title, period, content;
  final DateTime date;
  final PlatformFile? file;
}

class _MaterialDialog extends StatefulWidget {
  const _MaterialDialog({required this.classes});
  final List<Map<String, dynamic>> classes;
  @override
  State<_MaterialDialog> createState() => _MaterialDialogState();
}

class _MaterialDialogState extends State<_MaterialDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _subject = TextEditingController();
  final _period = TextEditingController();
  final _content = TextEditingController();
  String? _classId;
  String _type = 'homework';
  DateTime _date = DateTime.now();
  PlatformFile? _file;
  static const _types = _ClassMaterialsPageState._types;

  @override
  void initState() {
    super.initState();
    _classId = widget.classes.first['id'] as String;
  }

  @override
  void dispose() {
    _title.dispose();
    _subject.dispose();
    _period.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx'],
      withData: true,
    );
    if (selection == null || selection.files.isEmpty || !mounted) return;
    final file = selection.files.single;
    if (file.bytes == null || file.bytes!.isEmpty) {
      _msg('Lecture du fichier impossible.');
      return;
    }
    if (file.size > 20 * 1024 * 1024) {
      _msg('Le fichier doit faire 20 Mo maximum.');
      return;
    }
    setState(() => _file = file);
  }

  void _msg(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ajouter un document'),
    content: SizedBox(
      width: 540,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _classId,
                decoration: const InputDecoration(labelText: 'Classe'),
                items: widget.classes
                    .map(
                      (c) => DropdownMenuItem(
                        value: c['id'] as String,
                        child: Text('${c['name']} · ${c['level']}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _classId = value;
                  final level =
                      widget.classes.firstWhere(
                            (c) => c['id'] == value,
                          )['level']
                          as String;
                  if (!level.toUpperCase().contains('CM2') &&
                      _type == 'mock_exam_cm2') {
                    _type = 'homework';
                  }
                }),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: _types.entries
                    .where(
                      (e) =>
                          e.key != 'mock_exam_cm2' ||
                          (widget.classes.firstWhere(
                                    (c) => c['id'] == _classId,
                                  )['level']
                                  as String)
                              .toUpperCase()
                              .contains('CM2'),
                    )
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _type = value ?? 'homework'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _subject,
                decoration: const InputDecoration(
                  labelText: 'Matière *',
                  hintText: 'Ex. : Mathématiques',
                ),
                validator: _required,
              ),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Titre *'),
                validator: _required,
              ),
              TextFormField(
                controller: _period,
                decoration: const InputDecoration(
                  labelText: 'Trimestre / période',
                  hintText: 'Ex. : 2e trimestre',
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (selected != null) setState(() => _date = selected);
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    'Date : ${_date.day}/${_date.month}/${_date.year}',
                  ),
                ),
              ),
              TextFormField(
                controller: _content,
                minLines: 3,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Énoncé / contenu',
                  alignLabelWithHint: true,
                  hintText:
                      'Saisissez ici le devoir ou les questions. Vous pouvez aussi joindre un document.',
                ),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) && _file == null
                    ? 'Saisissez le contenu ou joignez un fichier.'
                    : null,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file),
                label: Text(_file?.name ?? 'Joindre PDF ou Word (20 Mo max)'),
              ),
              if (_file != null)
                TextButton(
                  onPressed: () => setState(() => _file = null),
                  child: const Text('Retirer le fichier'),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate() || _classId == null) return;
          final level =
              widget.classes.firstWhere((c) => c['id'] == _classId)['level']
                  as String;
          if (_type == 'mock_exam_cm2' &&
              !level.toUpperCase().contains('CM2')) {
            _msg(
              'Un examen blanc ne peut être associé qu’à une classe de CM2.',
            );
            return;
          }
          Navigator.pop(
            context,
            _MaterialDraft(
              id: OfflineStore.instance.newLocalId(),
              classId: _classId!,
              type: _type,
              subject: _subject.text.trim(),
              title: _title.text.trim().isEmpty
                  ? _subject.text.trim()
                  : _title.text.trim(),
              period: _period.text.trim(),
              date: _date,
              content: _content.text,
              file: _file,
            ),
          );
        },
        child: const Text('Enregistrer'),
      ),
    ],
  );

  String? _required(String? value) =>
      value?.trim().isNotEmpty == true ? null : 'Champ obligatoire.';
}
