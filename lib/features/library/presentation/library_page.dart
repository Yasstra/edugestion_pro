import 'package:flutter/material.dart';

import '../../../core/utils/web_link_launcher.dart';
import '../../lesson_plans/data/planning_repository.dart';
import '../../lesson_plans/data/curriculum_taxonomy.dart';
import '../../learning_assistant/presentation/learning_assistant_page.dart';
import '../data/library_grade_level.dart';
import '../data/library_repository.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _repository = const LibraryRepository();
  final _search = TextEditingController();
  late Future<List<Map<String, dynamic>>> _resources;
  String? _filterField;
  String? _filterDiscipline;
  String? _filterSubject;
  String? _filterTheme;
  String? _filterLesson;
  String? _filterGradeLevel;

  bool get _hasActiveFilters =>
      _filterField != null ||
      _filterDiscipline != null ||
      _filterSubject != null ||
      _filterTheme != null ||
      _filterLesson != null ||
      _filterGradeLevel != null;

  void _clearFilters() {
    setState(() {
      _filterField = null;
      _filterDiscipline = null;
      _filterSubject = null;
      _filterTheme = null;
      _filterLesson = null;
      _filterGradeLevel = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => _resources = _repository.fetchResources();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Bibliothèque pédagogique'),
      actions: [
        IconButton(
          tooltip: 'Dictionnaire et recherche IA',
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const LearningAssistantPage(),
            ),
          ),
          icon: const Icon(Icons.translate_outlined),
        ),
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () => setState(_reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _addResource,
      icon: const Icon(Icons.add),
      label: const Text('Ajouter une ressource'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _resources,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Impossible de charger la bibliothèque : ${snapshot.error}',
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final query = _search.text.trim().toLowerCase();
        final resources = snapshot.data!.where((resource) {
          final matchesClassification =
              (_filterGradeLevel == null ||
                  (_filterGradeLevel == 'Autres ressources'
                      ? !LibraryGradeLevel.all.contains(resource['grade_level'])
                      : resource['grade_level'] == _filterGradeLevel)) &&
              (_filterField == null ||
                  resource['disciplinary_field'] == _filterField) &&
              (_filterDiscipline == null ||
                  resource['subject'] == _filterDiscipline) &&
              (_filterSubject == null ||
                  resource['discipline'] == _filterSubject) &&
              (_filterTheme == null || resource['theme'] == _filterTheme) &&
              (_filterLesson == null ||
                  resource['lesson_title'] == _filterLesson);
          final searchText = [
            resource['title'],
            resource['subject'],
            resource['discipline'],
            resource['tags'],
            resource['theme'],
            resource['lesson_title'],
          ].whereType<String>().join(' ').toLowerCase();
          return matchesClassification &&
              (query.isEmpty || searchText.contains(query));
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: 'Rechercher une ressource',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              onPressed: () {
                                _search.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: ExpansionTile(
                      title: const Text('Filtres pédagogiques'),
                      subtitle: Text(
                        [
                          _filterField,
                          _filterDiscipline,
                          _filterSubject,
                          _filterTheme,
                          _filterLesson,
                          _filterGradeLevel,
                        ].whereType<String>().join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      children: [
                        DropdownButtonFormField<String?>(
                          initialValue: _filterField,
                          decoration: const InputDecoration(
                            labelText: 'Champ disciplinaire',
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Tous les champs'),
                            ),
                            ...CurriculumTaxonomy.fields.keys.map(
                              (field) => DropdownMenuItem<String?>(
                                value: field,
                                child: Text(field),
                              ),
                            ),
                          ],
                          onChanged: (value) => setState(() {
                            _filterField = value;
                            _filterDiscipline = null;
                            _filterSubject = null;
                            _filterTheme = null;
                            _filterLesson = null;
                          }),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          key: ValueKey('library-discipline-$_filterField'),
                          initialValue: _filterDiscipline,
                          decoration: const InputDecoration(
                            labelText: 'Discipline',
                          ),
                          items: _filterItems(
                            snapshot.data!,
                            value: 'subject',
                            parentField: _filterField,
                            parentKey: 'disciplinary_field',
                          ),
                          onChanged: (value) => setState(() {
                            _filterDiscipline = value;
                            _filterSubject = null;
                            _filterTheme = null;
                            _filterLesson = null;
                          }),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          key: ValueKey(
                            'library-subject-$_filterField-$_filterDiscipline',
                          ),
                          initialValue: _filterSubject,
                          decoration: const InputDecoration(
                            labelText: 'Matière',
                          ),
                          items: _filterItems(
                            snapshot.data!,
                            value: 'discipline',
                            parentField: _filterField,
                            parentDiscipline: _filterDiscipline,
                          ),
                          onChanged: (value) => setState(() {
                            _filterSubject = value;
                            _filterTheme = null;
                            _filterLesson = null;
                          }),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          key: ValueKey(
                            'library-theme-$_filterField-$_filterDiscipline-$_filterSubject',
                          ),
                          initialValue: _filterTheme,
                          decoration: const InputDecoration(labelText: 'Thème'),
                          items: _filterItems(
                            snapshot.data!,
                            value: 'theme',
                            parentField: _filterField,
                            parentDiscipline: _filterDiscipline,
                            parentSubject: _filterSubject,
                          ),
                          onChanged: (value) => setState(() {
                            _filterTheme = value;
                            _filterLesson = null;
                          }),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String?>(
                          key: ValueKey(
                            'library-lesson-$_filterField-$_filterDiscipline-$_filterSubject-$_filterTheme',
                          ),
                          initialValue: _filterLesson,
                          decoration: const InputDecoration(labelText: 'Leçon'),
                          items: _filterItems(
                            snapshot.data!,
                            value: 'lesson_title',
                            parentField: _filterField,
                            parentDiscipline: _filterDiscipline,
                            parentSubject: _filterSubject,
                            parentTheme: _filterTheme,
                          ),
                          onChanged: (value) =>
                              setState(() => _filterLesson = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: _filterGradeLevel,
                    decoration: const InputDecoration(
                      labelText: 'Niveau scolaire',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tous les niveaux'),
                      ),
                      ...LibraryGradeLevel.all.map(
                        (level) => DropdownMenuItem<String?>(
                          value: level,
                          child: Text(level),
                        ),
                      ),
                      const DropdownMenuItem<String?>(
                        value: 'Autres ressources',
                        child: Text('Autres ressources'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _filterGradeLevel = value),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${resources.length} ressource${resources.length == 1 ? '' : 's'} affichée${resources.length == 1 ? '' : 's'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (_hasActiveFilters || query.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            _search.clear();
                            _clearFilters();
                          },
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: const Text('Tout effacer'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: resources.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              snapshot.data!.isEmpty
                                  ? Icons.library_books_outlined
                                  : Icons.search_off_rounded,
                              size: 40,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              snapshot.data!.isEmpty
                                  ? 'La bibliothèque est vide. Ajoutez une ressource pour la retrouver dans vos fiches.'
                                  : 'Aucune ressource ne correspond aux critères choisis.',
                              textAlign: TextAlign.center,
                            ),
                            if (snapshot.data!.isNotEmpty &&
                                (_hasActiveFilters || query.isNotEmpty))
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    _search.clear();
                                    _clearFilters();
                                  },
                                  icon: const Icon(
                                    Icons.filter_alt_off_outlined,
                                  ),
                                  label: const Text(
                                    'Effacer la recherche et les filtres',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      children: _resourceGroups(resources),
                    ),
            ),
          ],
        );
      },
    ),
  );

  List<DropdownMenuItem<String?>> _filterItems(
    List<Map<String, dynamic>> resources, {
    required String value,
    String? parentField,
    String? parentDiscipline,
    String? parentSubject,
    String? parentTheme,
    String? parentKey,
  }) {
    final values =
        resources
            .where(
              (resource) =>
                  (parentField == null ||
                      resource['disciplinary_field'] == parentField) &&
                  (parentDiscipline == null ||
                      resource['subject'] == parentDiscipline) &&
                  (parentSubject == null ||
                      resource['discipline'] == parentSubject) &&
                  (parentTheme == null || resource['theme'] == parentTheme) &&
                  (parentKey == null || resource[parentKey] == parentField),
            )
            .map((resource) => resource[value])
            .whereType<String>()
            .where((item) => item.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final label = switch (value) {
      'subject' => 'Toutes les disciplines',
      'discipline' => 'Toutes les matières',
      'theme' => 'Tous les thèmes',
      'lesson_title' => 'Toutes les leçons',
      _ => 'Toutes les options',
    };
    return [
      DropdownMenuItem<String?>(value: null, child: Text(label)),
      ...values.map(
        (item) => DropdownMenuItem<String?>(value: item, child: Text(item)),
      ),
    ];
  }

  Widget _resourceCard(Map<String, dynamic> resource) {
    final webUri = _webResourceUri(resource['file_url'] as String?);
    final classification = [
      resource['disciplinary_field'] as String?,
      resource['subject'] as String?,
      resource['discipline'] as String?,
      resource['theme'] as String?,
      resource['lesson_title'] as String?,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    return ListTile(
      leading: const Icon(Icons.menu_book_outlined),
      title: Text(resource['title'] as String? ?? 'Sans titre'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            [
              resource['resource_type'] as String?,
              classification.isEmpty ? null : classification,
            ].whereType<String>().where((value) => value.isNotEmpty).join('\n'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (webUri != null)
            TextButton.icon(
              onPressed: () => _openOfficialPage(webUri),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Ouvrir la ressource web'),
            ),
        ],
      ),
      isThreeLine: classification.isNotEmpty || webUri != null,
      trailing: IconButton(
        tooltip: 'Supprimer',
        icon: const Icon(Icons.delete_outline),
        onPressed: () => _deleteResource(resource),
      ),
    );
  }

  Uri? _webResourceUri(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return null;
    }
    return uri;
  }

  List<Widget> _resourceGroups(List<Map<String, dynamic>> resources) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final resource in resources) {
      final level = resource['grade_level'] as String?;
      final group = LibraryGradeLevel.all.contains(level)
          ? level!
          : 'Autres ressources';
      grouped.putIfAbsent(group, () => []).add(resource);
    }
    if (_search.text.trim().isEmpty && !_hasActiveFilters) {
      for (final level in LibraryGradeLevel.all) {
        grouped.putIfAbsent(level, () => []);
      }
    }
    final groups = grouped.keys.toList()..sort(LibraryGradeLevel.compare);
    const colors = [Color(0xFFE7F3E8), Color(0xFFFFF0D9)];
    return [
      for (var index = 0; index < groups.length; index++)
        _ResourceGroup(
          title: groups[index] == 'Autres ressources'
              ? groups[index]
              : 'Fiches API ${groups[index]}',
          resources: grouped[groups[index]]!,
          headerColor: colors[index % colors.length],
          resourceBuilder: _resourceCard,
          officialPage: LibraryGradeLevel.officialPage(groups[index]),
          onOpenOfficialPage: _openOfficialPage,
        ),
    ];
  }

  Future<void> _openOfficialPage(Uri uri) => openExternalWebLink(
    context,
    uri,
    unavailableMessage: 'Impossible d’ouvrir cette page web.',
  );

  Future<void> _addResource() async {
    List<Map<String, dynamic>> programLessons = const [];
    try {
      programLessons = await const PlanningRepository().fetchProgramLessons();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Programme indisponible ; la ressource pourra être ajoutée sans leçon liée. $error',
          ),
        ),
      );
    }
    if (!mounted) return;
    final resource = await showDialog<Map<String, String?>>(
      context: context,
      builder: (_) => _ResourceForm(programLessons: programLessons),
    );
    if (resource == null) return;
    try {
      await _repository.createResource(
        title: resource['title']!,
        type: resource['type']!,
        gradeLevel: resource['grade_level']!,
        disciplinaryField: resource['field']!,
        subject: resource['subject']!,
        discipline: resource['discipline']!,
        theme: resource['theme'],
        lessonTitle: resource['lesson_title'],
        programLessonId: resource['program_lesson_id'],
        fileUrl: resource['file_url'],
        tags: resource['tags'],
      );
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ressource ajoutée à la bibliothèque.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ajout impossible : $error')));
    }
  }

  Future<void> _deleteResource(Map<String, dynamic> resource) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette ressource ?'),
        content: Text(
          '« ${resource['title'] as String? ?? 'Sans titre'} » sera retirée de la bibliothèque et des fiches auxquelles elle est liée.',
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
      await _repository.deleteResource(resource['id'] as String);
      if (mounted) setState(_reload);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    }
  }
}

class _ResourceGroup extends StatelessWidget {
  const _ResourceGroup({
    required this.title,
    required this.resources,
    required this.headerColor,
    required this.resourceBuilder,
    this.officialPage,
    this.onOpenOfficialPage,
  });

  final String title;
  final List<Map<String, dynamic>> resources;
  final Color headerColor;
  final Widget Function(Map<String, dynamic>) resourceBuilder;
  final Uri? officialPage;
  final ValueChanged<Uri>? onOpenOfficialPage;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        backgroundColor: Colors.white,
        collapsedBackgroundColor: headerColor,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${resources.length} ${resources.length == 1 ? 'ressource' : 'ressources'}'
          '${officialPage == null ? '' : ' · fiches officielles en ligne'}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        children: [
          if (officialPage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => onOpenOfficialPage?.call(officialPage!),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('Voir les fiches officielles'),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 12, top: 4),
                      child: Text(
                        'Faso e-éducation · connexion Internet requise',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (resources.isEmpty)
            const ListTile(
              title: Text('Aucune ressource locale dans ce dossier.'),
            ),
          for (var index = 0; index < resources.length; index++) ...[
            if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            resourceBuilder(resources[index]),
          ],
        ],
      ),
    );
  }
}

class _ResourceForm extends StatefulWidget {
  const _ResourceForm({required this.programLessons});

  final List<Map<String, dynamic>> programLessons;

  @override
  State<_ResourceForm> createState() => _ResourceFormState();
}

class _ResourceFormState extends State<_ResourceForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _theme = TextEditingController();
  final _lessonTitle = TextEditingController();
  final _url = TextEditingController();
  final _tags = TextEditingController();
  String? _type;
  String? _field;
  String? _subject;
  String? _discipline;
  String? _programLessonId;
  String? _gradeLevel;

  Map<String, dynamic>? get _selectedProgramLesson {
    for (final lesson in widget.programLessons) {
      if (lesson['id'] == _programLessonId) return lesson;
    }
    return null;
  }

  @override
  void dispose() {
    _title.dispose();
    _theme.dispose();
    _lessonTitle.dispose();
    _url.dispose();
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ajouter une ressource'),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Titre'),
                validator: _required,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _gradeLevel,
                decoration: const InputDecoration(labelText: 'Niveau scolaire'),
                items: LibraryGradeLevel.all
                    .map(
                      (level) =>
                          DropdownMenuItem(value: level, child: Text(level)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _gradeLevel = value),
                validator: (value) =>
                    value == null ? 'Choisissez un niveau scolaire' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Type de ressource',
                ),
                items:
                    const [
                          'Fiche pédagogique',
                          'Exercice',
                          'Texte / document',
                          'Livre / guide',
                          'Vidéo',
                          'Autre',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                onChanged: (value) => setState(() => _type = value),
                validator: (value) =>
                    value == null ? 'Choisissez un type' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('resource-field-$_field-$_programLessonId'),
                initialValue: _field,
                decoration: const InputDecoration(
                  labelText: 'Champ disciplinaire',
                ),
                items: [
                  ...CurriculumTaxonomy.fields.keys.map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  ),
                  if (_field != null &&
                      !CurriculumTaxonomy.fields.containsKey(_field))
                    DropdownMenuItem(value: _field, child: Text(_field!)),
                ],
                onChanged: _programLessonId == null
                    ? (value) => setState(() {
                        _field = value;
                        _subject = null;
                        _discipline = null;
                      })
                    : null,
                validator: (value) =>
                    value == null ? 'Choisissez un champ' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(
                  'resource-discipline-$_field-$_subject-$_programLessonId',
                ),
                initialValue: _subject,
                decoration: const InputDecoration(labelText: 'Discipline'),
                items: [
                  ...?CurriculumTaxonomy.fields[_field]?.keys.map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value)),
                  ),
                  if (_subject != null &&
                      !(CurriculumTaxonomy.fields[_field]?.containsKey(
                            _subject,
                          ) ??
                          false))
                    DropdownMenuItem(value: _subject, child: Text(_subject!)),
                ],
                onChanged: _programLessonId == null
                    ? (value) => setState(() {
                        _subject = value;
                        _discipline = null;
                      })
                    : null,
                validator: (value) =>
                    value == null ? 'Choisissez une discipline' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                key: ValueKey(
                  'resource-subject-$_field-$_subject-$_discipline-$_programLessonId',
                ),
                initialValue: _discipline,
                decoration: const InputDecoration(
                  labelText: 'Matière (facultatif)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Aucun sous-domaine'),
                  ),
                  ...?CurriculumTaxonomy.fields[_field]?[_subject]?.map(
                    (value) => DropdownMenuItem<String?>(
                      value: value,
                      child: Text(value),
                    ),
                  ),
                  if (_discipline != null &&
                      !(CurriculumTaxonomy.fields[_field]?[_subject]?.contains(
                            _discipline,
                          ) ??
                          false))
                    DropdownMenuItem<String?>(
                      value: _discipline,
                      child: Text(_discipline!),
                    ),
                ],
                onChanged: _programLessonId == null
                    ? (value) => setState(() => _discipline = value)
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _theme,
                readOnly: _programLessonId != null,
                decoration: const InputDecoration(
                  labelText: 'Thème du programme (facultatif)',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _lessonTitle,
                readOnly: _programLessonId != null,
                decoration: const InputDecoration(
                  labelText: 'Leçon concernée (facultatif)',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: _programLessonId,
                decoration: const InputDecoration(
                  labelText: 'Lier à une leçon du programme (facultatif)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Aucune leçon liée'),
                  ),
                  ...widget.programLessons.map(
                    (lesson) => DropdownMenuItem<String?>(
                      value: lesson['id'] as String,
                      child: Text(
                        '${lesson['title']} · ${lesson['planned_month']}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() {
                  _programLessonId = value;
                  final lesson = _selectedProgramLesson;
                  if (lesson == null) return;
                  _field = lesson['disciplinary_field'] as String;
                  _subject = lesson['discipline'] as String;
                  _discipline = lesson['subject'] as String;
                  _theme.text = lesson['theme'] as String;
                  _lessonTitle.text = lesson['title'] as String;
                }),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _url,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Lien web (facultatif)',
                  hintText: 'https://…',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tags,
                decoration: const InputDecoration(
                  labelText: 'Mots-clés (facultatif)',
                ),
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
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(context, {
            'title': _title.text.trim(),
            'type': _type!,
            'grade_level': _gradeLevel!,
            'field':
                _selectedProgramLesson?['disciplinary_field'] as String? ??
                _field!,
            'subject':
                _selectedProgramLesson?['discipline'] as String? ?? _subject!,
            'discipline':
                _selectedProgramLesson?['subject'] as String? ??
                _discipline ??
                '',
            'theme': _theme.text.trim(),
            'lesson_title': _lessonTitle.text.trim(),
            'program_lesson_id': _programLessonId,
            'file_url': _url.text.trim(),
            'tags': _tags.text.trim(),
          });
        },
        child: const Text('Ajouter'),
      ),
    ],
  );

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Champ obligatoire' : null;
}
