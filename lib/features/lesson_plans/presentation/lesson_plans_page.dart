import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/utils/web_link_launcher.dart';
import '../../library/presentation/library_page.dart';
import '../../library/data/library_grade_level.dart';
import 'lesson_plan_review_page.dart';
import 'daily_homework_page.dart';
import 'planning_page.dart';
import '../data/curriculum_taxonomy.dart';
import '../data/curriculum_schedule.dart';
import '../data/lesson_plan.dart';
import '../data/lesson_plan_pdf_importer.dart';
import 'lesson_plan_pdf_import_review_dialog.dart';
import '../data/lesson_plans_repository.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';

class LessonPlansPage extends StatefulWidget {
  const LessonPlansPage({super.key});

  @override
  State<LessonPlansPage> createState() => _LessonPlansPageState();
}

class _LessonPlansPageState extends State<LessonPlansPage> {
  final _repository = LessonPlansRepository();
  final _search = TextEditingController();
  late Future<List<LessonPlan>> _plans;
  late Future<bool> _isSchoolAdmin;

  @override
  void initState() {
    super.initState();
    _reload();
    _isSchoolAdmin = _repository.isSchoolAdmin();
  }

  void _reload() => _plans = _repository.fetchPlans();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LessonPlan>>(
      future: _plans,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Impossible de charger les fiches. Vérifiez la connexion puis réessayez.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => setState(_reload),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      _officialFichesButton(),
                      _administrativeDocumentsButton(),
                    ],
                  ),
                  _adminReviewButton(context),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.menu_book_outlined, size: 44),
                  const SizedBox(height: 12),
                  Text(
                    'Commencez par préparer une fiche ou consulter le programme de la classe.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Créer ma première fiche'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openPlanning(context),
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Programme et horaires'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openDailyHomework,
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Devoirs du jour'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openLibrary(context),
                        icon: const Icon(Icons.library_books_outlined),
                        label: const Text('Bibliothèque'),
                      ),
                      _officialFichesButton(),
                      _administrativeDocumentsButton(),
                      _adminReviewButton(context),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
        final query = _search.text.trim().toLowerCase();
        final plans = snapshot.data!.where((plan) {
          if (query.isEmpty) return true;
          return [
            plan.title,
            plan.theme,
            plan.subject,
            plan.discipline,
            plan.disciplinaryField,
          ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
        }).toList()..sort((a, b) => b.lessonDate.compareTo(a.lessonDate));
        final folderRows = <Object>[];
        DateTime? lastFolderDay;
        for (final plan in plans) {
          final folderDay = DateTime(plan.lessonDate.year, plan.lessonDate.month, plan.lessonDate.day);
          if (lastFolderDay != folderDay) {
            folderRows.add(folderDay);
            lastFolderDay = folderDay;
          }
          folderRows.add(plan);
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(
                        'Mes fiches pédagogiques',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      FilledButton.icon(
                        onPressed: () => _openForm(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Nouvelle fiche'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: 'Rechercher une fiche',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isEmpty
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _adminReviewButton(context),
                      OutlinedButton.icon(
                        onPressed: _openDailyHomework,
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Devoirs du jour'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openPlanning(context),
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Programme et horaires'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openLibrary(context),
                        icon: const Icon(Icons.library_books_outlined),
                        label: const Text('Bibliothèque'),
                      ),
                      _officialFichesButton(),
                      _administrativeDocumentsButton(),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: plans.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              query.isEmpty
                                  ? Icons.note_add_outlined
                                  : Icons.search_off_rounded,
                              size: 40,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              query.isEmpty
                                  ? 'Aucune fiche pédagogique pour le moment.'
                                  : 'Aucune fiche ne correspond à « ${_search.text.trim()} ».',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            if (query.isEmpty)
                              FilledButton.icon(
                                onPressed: () => _openForm(context),
                                icon: const Icon(Icons.add),
                                label: const Text('Créer ma première fiche'),
                              )
                            else
                              TextButton.icon(
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                                label: const Text('Effacer la recherche'),
                              ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: folderRows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final row = folderRows[index];
                        if (row is DateTime) {
                          final folderPlans = plans.where((plan) =>
                            plan.lessonDate.year == row.year &&
                            plan.lessonDate.month == row.month &&
                            plan.lessonDate.day == row.day).length;
                          return Card(
                            color: Theme.of(context).colorScheme.secondaryContainer,
                            child: ListTile(
                              leading: const Icon(Icons.folder_outlined),
                              title: Text('${_weekdayName(row.weekday)} ${_formatFolderDate(row)}'),
                              subtitle: Text('$folderPlans fiche(s) dans ce dossier'),
                            ),
                          );
                        }
                        final plan = row as LessonPlan;
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.menu_book),
                            ),
                            title: Text(plan.title ?? plan.theme),
                            subtitle: Text(
                              '${plan.disciplinaryField == null ? '' : '${plan.disciplinaryField} • '}${plan.subject}'
                              '${plan.discipline == null ? '' : ' • ${plan.discipline}'} • '
                              '${plan.lessonDate.day.toString().padLeft(2, '0')}/'
                              '${plan.lessonDate.month.toString().padLeft(2, '0')}/'
                              '${plan.lessonDate.year}'
                              '${plan.approvalStatus == 'changes_requested' && plan.approvalComment != null ? '\nCommentaire du directeur : ${plan.approvalComment}' : ''}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ApprovalChip(status: plan.approvalStatus),
                                if (plan.approvalStatus != 'submitted')
                                  PopupMenuButton<String>(
                                    tooltip: 'Actions sur la fiche',
                                    onSelected: (action) {
                                      if (action == 'delete') {
                                        _deletePlanFromList(plan);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Supprimer la fiche'),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            onTap: () => _openForm(context, plan: plan),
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

  String _formatFolderDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _weekdayName(int weekday) => const [
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche',
  ][weekday - 1];

  Future<void> _openPlanning(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const PlanningPage()),
  );

  Future<void> _openDailyHomework() => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const DailyHomeworkPage()),
  );

  Widget _adminReviewButton(BuildContext context) => FutureBuilder<bool>(
    future: _isSchoolAdmin,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Tooltip(
          message:
              'Impossible de vérifier les droits du compte : ${snapshot.error}',
          child: const Icon(
            Icons.warning_amber_rounded,
            semanticLabel: 'Vérification des droits impossible',
          ),
        );
      }
      if (snapshot.data != true) return const SizedBox.shrink();
      return OutlinedButton.icon(
        onPressed: () async {
          await Navigator.push<void>(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const LessonPlanReviewPage(),
            ),
          );
          if (mounted) setState(_reload);
        },
        icon: const Icon(Icons.inbox_outlined),
        label: const Text('Fiches à valider'),
      );
    },
  );

  Widget _officialFichesButton() => Tooltip(
    message: 'Fiches officielles sur Faso e-éducation · Internet requis',
    child: OutlinedButton.icon(
      onPressed: () => openExternalWebLink(
        context,
        LibraryGradeLevel.officialIndexPage,
        unavailableMessage: 'Impossible d’ouvrir cette page web.',
      ),
      icon: const Icon(Icons.public_outlined),
      label: const Text('Fiches web Faso'),
    ),
  );

  Widget _administrativeDocumentsButton() => Tooltip(
    message: 'Consulter les documents administratifs sur le portail Alias',
    child: OutlinedButton.icon(
      onPressed: () => openExternalWebLink(
        context,
        Uri.parse('https://alias.gov.bf/login'),
        unavailableMessage:
            'Impossible d’ouvrir le portail des documents administratifs.',
      ),
      icon: const Icon(Icons.account_balance_outlined),
      label: const Text('Documents administratifs'),
    ),
  );

  Future<void> _openLibrary(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
  );

  Future<void> _openForm(BuildContext context, {LessonPlan? plan}) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LessonPlanForm(repository: _repository, plan: plan),
    );
    if (result == true && mounted) setState(_reload);
  }

  Future<void> _deletePlanFromList(LessonPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette fiche ?'),
        content: const Text('Cette action est définitive.'),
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
      final synced = await _repository.deletePlan(plan.id);
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Fiche supprimée.'
                : 'Fiche supprimée de cet appareil ; synchronisation en attente.',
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

class _LessonPlanForm extends StatefulWidget {
  const _LessonPlanForm({required this.repository, this.plan});

  final LessonPlansRepository repository;
  final LessonPlan? plan;

  @override
  State<_LessonPlanForm> createState() => _LessonPlanFormState();
}

class _LessonPlanFormState extends State<_LessonPlanForm> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _field = TextEditingController();
  final _theme = TextEditingController();
  final _title = TextEditingController();
  final _discipline = TextEditingController();
  final _objective = TextEditingController();
  final _duration = TextEditingController(text: '45');
  final _techniques = TextEditingController();
  final _materials = TextEditingController();
  final _procedure = TextEditingController();
  final _assessment = TextEditingController();
  final _observations = TextEditingController();
  final _phaseIntroduction = TextEditingController();
  final _phaseDevelopment = TextEditingController();
  final _phaseClosure = TextEditingController();
  final _objectives = <TextEditingController>[];
  final _phases = <_PhaseDraft>[];
  final _selectedResources = <Map<String, dynamic>>[];
  String? _subjectChoice;
  String? _fieldChoice;
  String? _disciplineChoice;
  bool _saving = false;
  bool _importingPdf = false;
  bool _loadingResources = false;
  bool _resourceLinksReady = true;
  ActiveWorkspace? _activeWorkspace;
  late DateTime _lessonDate;
  List<ProgramLesson> _programLessons = const [];
  List<TimetableSlot> _timetableSlots = const [];
  String? _selectedProgramLessonId;
  String? _selectedTimetableSlotId;
  String? _scheduleOptionsError;
  bool _scheduleOptionsLoading = true;

  static const _taxonomy = CurriculumTaxonomy.fields;

  static const _initialPhaseNames = [
    'Rappels / prérequis',
    'Motivation',
    'Situation d’apprentissage',
    'Analyse / échanges et production',
    'Synthèse et application',
    'Évaluation des acquis',
    'Prolongement / transfert / devoir',
  ];

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 2; i++) {
      _objectives.add(TextEditingController());
    }
    _phases.addAll(_initialPhaseNames.map(_PhaseDraft.new));
    _lessonDate = widget.plan?.lessonDate ?? DateTime.now();
    _loadActiveWorkspace();
    final plan = widget.plan;
    if (plan == null) return;
    _subject.text = plan.subject;
    _field.text = plan.disciplinaryField ?? '';
    _fieldChoice = _taxonomy.containsKey(plan.disciplinaryField)
        ? plan.disciplinaryField
        : 'Autre';
    _theme.text = plan.theme;
    _title.text = plan.title ?? '';
    _discipline.text = plan.discipline ?? '';
    _objective.text = plan.objective ?? '';
    _duration.text = '${plan.durationMinutes ?? 45}';
    _techniques.text = plan.techniques ?? '';
    _materials.text = plan.materials ?? '';
    _procedure.text = plan.procedure ?? '';
    _assessment.text = plan.assessment ?? '';
    _observations.text = plan.observations ?? '';
    _phaseIntroduction.text = plan.phaseIntroduction ?? '';
    _phaseDevelopment.text = plan.phaseDevelopment ?? '';
    _phaseClosure.text = plan.phaseClosure ?? '';
    _subjectChoice = _taxonomy[_fieldChoice]?.containsKey(plan.subject) == true
        ? plan.subject
        : 'Autre';
    _disciplineChoice =
        _taxonomy[_fieldChoice]?[_subjectChoice]?.contains(plan.discipline) ==
            true
        ? plan.discipline
        : 'Autre';
    final savedObjectives = plan.learningObjectives.isEmpty
        ? (plan.objective ?? '')
              .split('\n')
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)
              .toList()
        : plan.learningObjectives;
    for (final objective in savedObjectives) {
      if (_objectives.every((controller) => controller.text.isNotEmpty)) {
        _objectives.add(TextEditingController());
      }
      _objectives.firstWhere((controller) => controller.text.isEmpty).text =
          objective;
    }
    if (plan.lessonPhases.isNotEmpty) {
      _phases
        ..clear()
        ..addAll(
          plan.lessonPhases.map(
            (phase) => _PhaseDraft(
              phase.name,
              step: phase.step,
              teacherActivity: phase.teacherActivity,
              learnerActivity: phase.learnerActivity,
              observations: phase.observations,
            ),
          ),
        );
    } else {
      _phases[0].teacherController.text = plan.phaseIntroduction ?? '';
      _phases[2].teacherController.text = plan.phaseDevelopment ?? '';
      _phases[5].teacherController.text = plan.phaseClosure ?? '';
    }
    _resourceLinksReady = false;
    _loadLinkedResources(plan.id);
  }

  Future<void> _loadActiveWorkspace() async {
    try {
      final workspace = await WorkspaceRepository().fetchActiveWorkspace();
      if (!mounted) return;
      setState(() => _activeWorkspace = workspace);
      await _loadPlanningOptions();
    } catch (error) {
      if (mounted) {
        setState(() {
          _scheduleOptionsLoading = false;
          _scheduleOptionsError = error.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Classe active indisponible : $error')),
        );
      }
    }
  }

  Future<void> _loadPlanningOptions() async {
    setState(() {
      _scheduleOptionsLoading = true;
      _scheduleOptionsError = null;
    });
    try {
      final results = await Future.wait([
        widget.repository.fetchProgramLessons(date: _lessonDate),
        widget.repository.fetchTimetableSlots(date: _lessonDate),
      ]);
      if (!mounted) return;
      setState(() {
        _programLessons = results[0] as List<ProgramLesson>;
        _timetableSlots = results[1] as List<TimetableSlot>;
        _scheduleOptionsLoading = false;
        if (!_programLessons.any(
          (lesson) => lesson.id == _selectedProgramLessonId,
        )) {
          _selectedProgramLessonId = null;
        }
        if (!_timetableSlots.any(
          (slot) => slot.id == _selectedTimetableSlotId,
        )) {
          _selectedTimetableSlotId = null;
        }
        if (widget.plan != null) {
          if (_selectedProgramLessonId == null &&
              _programLessons.any(
                (lesson) => lesson.id == widget.plan!.programLessonId,
              )) {
            _selectedProgramLessonId = widget.plan!.programLessonId;
          }
          if (_selectedTimetableSlotId == null &&
              _timetableSlots.any(
                (slot) => slot.id == widget.plan!.timetableSlotId,
              )) {
            _selectedTimetableSlotId = widget.plan!.timetableSlotId;
          }
        }
      });
      if (widget.plan == null && _timetableSlots.length == 1) {
        _selectTimetableSlot(_timetableSlots.single.id);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _scheduleOptionsLoading = false;
        _scheduleOptionsError = error.toString();
        _programLessons = const [];
        _timetableSlots = const [];
      });
    }
  }

  Future<void> _chooseLessonDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _lessonDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date != null && mounted) {
      setState(() {
        _lessonDate = date;
        _selectedProgramLessonId = null;
        _selectedTimetableSlotId = null;
      });
      final workspace = _activeWorkspace;
      if (workspace != null) await _loadPlanningOptions();
    }
  }

  Future<void> _importPdf() async {
    if (_importingPdf) return;
    if (_hasFormContent()) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remplacer la saisie actuelle ?'),
          content: const Text(
            'Les champs reconnus seront mis à jour. Ceux que le PDF ne permet pas de lire resteront inchangés.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continuer'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }

    setState(() => _importingPdf = true);
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      if (selection == null || selection.files.isEmpty) return;
      final file = selection.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw StateError('Impossible de lire le fichier PDF sélectionné.');
      }
      final candidates = await LessonPlanPdfImporter.extract(
        bytes: bytes,
        sourceName: file.name,
      );
      if (!mounted) return;
      if (candidates.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Aucun texte lisible trouvé. Ce PDF semble être un scan ; les images ne sont pas reconnues par cette importation.',
            ),
          ),
        );
        return;
      }
      final draft = candidates.length == 1
          ? candidates.single
          : await _choosePdfCandidate(file.name, candidates);
      if (draft == null || !mounted) return;
      final currentValues = _currentPdfImportValues();
      final activeLevel = _activeWorkspace?.level.trim();
      String normalizeLevel(String value) =>
          value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final contextWarnings = [
        if (draft.classLevel != null &&
            activeLevel != null &&
            activeLevel.isNotEmpty &&
            normalizeLevel(draft.classLevel!) != normalizeLevel(activeLevel))
          'Le PDF indique ${draft.classLevel}, alors que la classe active est '
              '$activeLevel. Vérifiez le contenu avant de l’appliquer.',
        if (draft.sourceDate != null)
          'Une date apparaît dans le PDF (${draft.sourceDate}) ; la date '
              'actuellement choisie dans la fiche restera inchangée.',
      ];
      final reviewedPatch = await showDialog<LessonPlanPdfImportPatch>(
        context: context,
        builder: (_) => LessonPlanPdfImportReviewDialog(
          draft: draft,
          currentValues: currentValues,
          contextWarnings: contextWarnings,
          currentObjectives: _objectives
              .map((controller) => controller.text)
              .toList(),
          currentPhases: {
            for (final phase in _phases)
              lessonPlanPdfPhaseKey(phase.name): [
                phase.teacherController.text,
                phase.learnerController.text,
                phase.observationsController.text,
              ].any((value) => value.trim().isNotEmpty),
          },
        ),
      );
      if (reviewedPatch == null || !mounted) return;
      _applyPdfImportPatch(reviewedPatch);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sélection vérifiée appliquée depuis ${file.name}, pages ${draft.firstPage} à ${draft.lastPage}.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import du PDF impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _importingPdf = false);
    }
  }

  bool _hasFormContent() =>
      [
        _subject,
        _field,
        _theme,
        _title,
        _discipline,
        _objective,
        _techniques,
        _materials,
        _procedure,
        _assessment,
        _observations,
      ].any((controller) => controller.text.trim().isNotEmpty) ||
      _objectives.any((controller) => controller.text.trim().isNotEmpty);

  Future<LessonPlanPdfDraft?> _choosePdfCandidate(
    String fileName,
    List<LessonPlanPdfDraft> candidates,
  ) => showDialog<LessonPlanPdfDraft>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Choisir la fiche à importer'),
      content: SizedBox(
        width: 520,
        height: 420,
        child: ListView.builder(
          itemCount: candidates.length,
          itemBuilder: (context, index) {
            final candidate = candidates[index];
            final heading =
                candidate.title ??
                candidate.theme ??
                'Fiche détectée ${index + 1}';
            final detail =
                [
                      candidate.subject,
                      candidate.discipline,
                      if (candidate.classLevel != null)
                        'classe ${candidate.classLevel}',
                      'pages ${candidate.firstPage}–${candidate.lastPage}',
                    ]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' · ');
            return ListTile(
              title: Text(heading),
              subtitle: Text(
                '$detail\n$fileName',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              onTap: () => Navigator.pop(context, candidate),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
      ],
    ),
  );

  Map<String, String> _currentPdfImportValues() => {
    'disciplinaryField': _field.text,
    'subject': _subject.text,
    'discipline': _discipline.text,
    'theme': _theme.text,
    'title': _title.text,
    'durationMinutes': _duration.text,
    'techniques': _techniques.text,
    'materials': _materials.text,
    'procedure': _procedure.text,
  };

  void _applyPdfImportPatch(LessonPlanPdfImportPatch patch) {
    final importedSubject = patch.fields['subject']?.trim() ?? '';
    final importedDiscipline = patch.fields['discipline']?.trim() ?? '';
    final importedField = patch.fields['disciplinaryField']?.trim() ?? '';
    final selectedField = patch.fields.containsKey('disciplinaryField');
    final selectedSubject = patch.fields.containsKey('subject');
    final fieldMatches = selectedField
        ? _taxonomy.entries
              .where(
                (entry) =>
                    entry.key.toLowerCase() == importedField.toLowerCase(),
              )
              .toList()
        : _taxonomy.entries
              .where((entry) => entry.key == _fieldChoice)
              .toList();
    final matchingField = fieldMatches.length == 1 ? fieldMatches.single : null;
    final subjectEntries = matchingField == null
        ? const <MapEntry<String, Map<String, List<String>>>>[]
        : [matchingField];
    final subjectMatches = importedSubject.isEmpty
        ? const <MapEntry<String, String>>[]
        : subjectEntries
              .expand(
                (entry) => entry.value.keys
                    .where(
                      (value) =>
                          value.toLowerCase() == importedSubject.toLowerCase(),
                    )
                    .map((value) => MapEntry(entry.key, value)),
              )
              .toList();
    final matchingSubject = subjectMatches.length == 1
        ? subjectMatches.single.value
        : null;
    final effectiveField =
        matchingField?.key ?? (selectedField ? null : _fieldChoice);
    final effectiveSubject =
        matchingSubject ??
        (selectedSubject || selectedField ? null : _subjectChoice);
    final disciplineOptions = effectiveSubject == null
        ? null
        : _taxonomy[effectiveField]?[effectiveSubject];
    final matchingDiscipline = disciplineOptions
        ?.where(
          (value) => value.toLowerCase() == importedDiscipline.toLowerCase(),
        )
        .firstOrNull;

    if (patch.objectives != null) {
      for (final controller in _objectives) {
        controller.dispose();
      }
      _objectives
        ..clear()
        ..addAll(
          List.generate(
            patch.objectives!.length < 2 ? 2 : patch.objectives!.length,
            (index) => TextEditingController(
              text: index < patch.objectives!.length
                  ? patch.objectives![index]
                  : '',
            ),
          ),
        );
    }
    for (final entry in patch.phases.entries) {
      final importedPhase = entry.value;
      final existingIndex = _phases.indexWhere(
        (phase) => lessonPlanPdfPhaseKey(phase.name) == entry.key,
      );
      if (existingIndex < 0) {
        _phases.add(
          _PhaseDraft(
            importedPhase.name,
            teacherActivity: importedPhase.teacherActivity,
            learnerActivity: importedPhase.learnerActivity,
            observations: importedPhase.observations,
          ),
        );
      } else {
        final phase = _phases[existingIndex];
        phase.name = importedPhase.name;
        phase.teacherController.text = importedPhase.teacherActivity;
        phase.learnerController.text = importedPhase.learnerActivity;
        phase.observationsController.text = importedPhase.observations;
      }
    }
    setState(() {
      if (patch.fields.containsKey('disciplinaryField') &&
          matchingField != null) {
        _fieldChoice = matchingField.key;
        _field.text = matchingField.key;
      } else if (importedField.isNotEmpty) {
        _fieldChoice = 'Autre';
        _field.text = importedField;
      }
      if (patch.fields.containsKey('subject') && importedSubject.isNotEmpty) {
        _subjectChoice = matchingSubject ?? 'Autre';
        _subject.text = matchingSubject ?? importedSubject;
      }
      if (patch.fields.containsKey('discipline') &&
          importedDiscipline.isNotEmpty) {
        _disciplineChoice = matchingDiscipline ?? 'Autre';
        _discipline.text = matchingDiscipline ?? importedDiscipline;
      }
      if (selectedField &&
          !selectedSubject &&
          !(_taxonomy[_fieldChoice]?.containsKey(_subjectChoice) ?? false)) {
        _subjectChoice = 'Autre';
      }
      if ((selectedField || selectedSubject) &&
          !patch.fields.containsKey('discipline') &&
          !(_taxonomy[_fieldChoice]?[_subjectChoice]?.contains(
                _disciplineChoice,
              ) ??
              false)) {
        _disciplineChoice = 'Autre';
      }
      if (patch.fields.containsKey('theme')) {
        _theme.text = patch.fields['theme']!.trim();
      }
      if (patch.fields.containsKey('title')) {
        _title.text = patch.fields['title']!.trim();
      }
      if (patch.fields.containsKey('durationMinutes')) {
        _duration.text = patch.fields['durationMinutes']!.trim();
      }
      if (patch.fields.containsKey('techniques')) {
        _techniques.text = patch.fields['techniques']!.trim();
      }
      if (patch.fields.containsKey('materials')) {
        _materials.text = patch.fields['materials']!.trim();
      }
      if (patch.fields.containsKey('procedure')) {
        _procedure.text = patch.fields['procedure']!.trim();
      }
    });
    final notes = patch.unmappedText?.trim() ?? '';
    if (notes.isNotEmpty && !_procedure.text.contains(notes)) {
      _procedure.text = [
        if (_procedure.text.trim().isNotEmpty) _procedure.text.trim(),
        notes,
      ].join('\n\n');
    }
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  ProgramLesson? get _selectedProgramLesson {
    for (final lesson in _programLessons) {
      if (lesson.id == _selectedProgramLessonId) return lesson;
    }
    return null;
  }

  void _selectProgramLesson(String? id) {
    setState(() {
      _selectedProgramLessonId = id;
      final lesson = _selectedProgramLesson;
      if (lesson == null) return;

      _field.text = lesson.disciplinaryField;
      _fieldChoice = _taxonomy.containsKey(lesson.disciplinaryField)
          ? lesson.disciplinaryField
          : 'Autre';
      _subject.text = lesson.discipline;
      _subjectChoice =
          _taxonomy[_fieldChoice]?.containsKey(lesson.discipline) == true
          ? lesson.discipline
          : 'Autre';
      _discipline.text = lesson.subject;
      _disciplineChoice =
          _taxonomy[_fieldChoice]?[_subjectChoice]?.contains(lesson.subject) ==
              true
          ? lesson.subject
          : 'Autre';
      _theme.text = lesson.theme;
      _title.text = lesson.title;
      _selectedResources.clear();
      _selectedTimetableSlotId = _timetableSlots
          .where(
            (slot) =>
                slot.disciplinaryField == lesson.disciplinaryField &&
                slot.discipline == lesson.discipline &&
                slot.subject == lesson.subject,
          )
          .firstOrNull
          ?.id;
    });
  }

  void _selectTimetableSlot(String? id) {
    final slot = _timetableSlots.where((item) => item.id == id).firstOrNull;
    if (slot == null) {
      setState(() => _selectedTimetableSlotId = null);
      return;
    }

    final suggestedLesson = suggestProgramLessonForSlot(_programLessons, slot);

    if (suggestedLesson != null) {
      _selectProgramLesson(suggestedLesson.id);
      setState(() => _selectedTimetableSlotId = slot.id);
      return;
    }

    setState(() {
      _selectedTimetableSlotId = slot.id;
      final selectedLesson = _selectedProgramLesson;
      if (selectedLesson != null &&
          (selectedLesson.disciplinaryField != slot.disciplinaryField ||
              selectedLesson.discipline != slot.discipline ||
              selectedLesson.subject != slot.subject)) {
        _selectedProgramLessonId = null;
      }
    });
  }

  String _monthName(int month) => const [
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
  ][month - 1];

  String _dayName(int day) => const [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ][day - 1];

  Future<void> _loadLinkedResources(String planId) async {
    try {
      final resources = await widget.repository.fetchPlanResources(planId);
      if (!mounted) return;
      setState(() {
        _selectedResources
          ..clear()
          ..addAll(resources);
        _resourceLinksReady = true;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ressources liées non chargées ; enregistrement désactivé pour éviter de les perdre. $error',
          ),
        ),
      );
    }
  }

  Widget _phaseCard(BuildContext context, int index, _PhaseDraft phase) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: CircleAvatar(
          radius: 15,
          child: Text('${index + 1}', style: const TextStyle(fontSize: 12)),
        ),
        title: Text(phase.name),
        subtitle: Text(
          phase.teacherController.text.isEmpty &&
                  phase.learnerController.text.isEmpty
              ? 'À compléter'
              : 'Étape renseignée',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          TextFormField(
            initialValue: phase.name,
            decoration: const InputDecoration(labelText: 'Nom de l’étape'),
            onChanged: (value) => phase.name = value,
          ),
          const SizedBox(height: 8),
          _phaseTextField(
            controller: phase.teacherController,
            label: 'Rôle / activités de l’enseignant',
          ),
          const SizedBox(height: 8),
          _phaseTextField(
            controller: phase.learnerController,
            label: 'Activités / attitudes des apprenants',
          ),
          const SizedBox(height: 8),
          _phaseTextField(
            controller: phase.observationsController,
            label: 'Observations',
            required: false,
          ),
          if (_phases.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _phases.removeAt(index).dispose();
                }),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Retirer cette étape'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _phaseTextField({
    required TextEditingController controller,
    required String label,
    bool required = false,
  }) => TextFormField(
    controller: controller,
    minLines: 2,
    maxLines: 5,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      border: const OutlineInputBorder(),
    ),
    validator: required
        ? (value) =>
              value == null || value.trim().isEmpty ? 'Champ obligatoire' : null
        : null,
  );

  Future<void> _chooseResources() async {
    final field = _field.text.trim();
    final subject = _subject.text.trim();
    final discipline = _discipline.text.trim();
    if (field.isEmpty || subject.isEmpty || discipline.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choisissez d’abord le champ, la discipline et le sous-domaine.',
          ),
        ),
      );
      return;
    }
    setState(() => _loadingResources = true);
    try {
      final resources = await widget.repository.fetchLibraryResources(
        subject: subject,
        disciplinaryField: field,
        discipline: discipline,
        theme: _theme.text.trim(),
        lessonTitle: _title.text.trim(),
        programLessonId: _selectedProgramLessonId,
      );
      if (!mounted) return;
      final selected = _selectedResources
          .map((resource) => resource['id'] as String)
          .toSet();
      final result = await showDialog<List<Map<String, dynamic>>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Ressources adaptées à cette leçon'),
            content: SizedBox(
              width: 560,
              child: resources.isEmpty
                  ? const Text(
                      'Aucune ressource ne correspond encore à cette classe '
                      'et à cette discipline. Vous pourrez les ajouter à la bibliothèque.',
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: resources.map((resource) {
                        final id = resource['id'] as String;
                        final title =
                            resource['title'] as String? ?? 'Sans titre';
                        final detail =
                            [
                                  resource['resource_type'] as String?,
                                  resource['subject'] as String?,
                                ]
                                .whereType<String>()
                                .where((value) => value.isNotEmpty)
                                .join(' · ');
                        final webUri = _webResourceUri(
                          resource['file_url'] as String?,
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CheckboxListTile(
                              value: selected.contains(id),
                              title: Text(title),
                              subtitle: detail.isEmpty ? null : Text(detail),
                              onChanged: (checked) => setDialogState(() {
                                if (checked == true) {
                                  selected.add(id);
                                } else {
                                  selected.remove(id);
                                }
                              }),
                            ),
                            if (webUri != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => _openWebResource(webUri),
                                  icon: const Icon(Icons.open_in_new, size: 18),
                                  label: const Text('Ouvrir la ressource web'),
                                ),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  resources
                      .where(
                        (resource) =>
                            selected.contains(resource['id'] as String),
                      )
                      .toList(),
                ),
                child: const Text('Valider la sélection'),
              ),
            ],
          ),
        ),
      );
      if (result != null && mounted) {
        setState(() {
          _selectedResources
            ..clear()
            ..addAll(result);
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bibliothèque indisponible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingResources = false);
    }
  }

  Future<void> _openWebResource(Uri uri) => openExternalWebLink(context, uri);

  void _showPreview() {
    if (!_formKey.currentState!.validate()) return;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850, maxHeight: 800),
          child: Column(
            children: [
              AppBar(
                title: const Text('Aperçu de la fiche pédagogique'),
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    tooltip: 'Fermer l’aperçu',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          'FICHE PÉDAGOGIQUE',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _previewLine(
                        'Classe',
                        '${_activeWorkspace?.level ?? ''} ${_activeWorkspace?.className ?? ''} • ${_formatDate(_lessonDate)} • ${_field.text} • ${_subject.text} • ${_discipline.text}',
                      ),
                      _previewLine('Thème', _theme.text),
                      _previewLine('Titre', _title.text),
                      _previewLine('Durée', '${_duration.text} minutes'),
                      _previewLine('Matériels / supports', _materials.text),
                      _previewLine('Méthodes', _techniques.text),
                      const Divider(height: 28),
                      Text(
                        'Objectifs d’apprentissage',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      ..._objectives.indexed
                          .where((entry) => entry.$2.text.trim().isNotEmpty)
                          .map(
                            (entry) =>
                                _previewLine('O${entry.$1 + 1}', entry.$2.text),
                          ),
                      const Divider(height: 28),
                      Text(
                        'Déroulement de la séance',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ..._phases.map(
                        (phase) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  phase.name,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                _previewLine(
                                  'Enseignant',
                                  phase.teacherController.text,
                                ),
                                _previewLine(
                                  'Apprenants',
                                  phase.learnerController.text,
                                ),
                                _previewLine(
                                  'Observations',
                                  phase.observationsController.text,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_selectedResources.isNotEmpty) ...[
                        const Divider(height: 28),
                        Text(
                          'Ressources liées',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        ..._selectedResources.map((resource) {
                          final webUri = _webResourceUri(
                            resource['file_url'] as String?,
                          );
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.menu_book_outlined),
                            title: Text(
                              resource['title'] as String? ?? 'Ressource',
                            ),
                            trailing: webUri == null
                                ? null
                                : IconButton(
                                    tooltip: 'Ouvrir la ressource web',
                                    onPressed: () => _openWebResource(webUri),
                                    icon: const Icon(Icons.open_in_new),
                                  ),
                          );
                        }),
                      ],
                      _previewLine('Évaluation', _assessment.text),
                      _previewLine('Notes complémentaires', _procedure.text),
                      _previewLine(
                        'Observations générales',
                        _observations.text,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 155,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value.isEmpty ? '—' : value)),
      ],
    ),
  );

  @override
  void dispose() {
    _subject.dispose();
    _field.dispose();
    _theme.dispose();
    _title.dispose();
    _discipline.dispose();
    _objective.dispose();
    _duration.dispose();
    _techniques.dispose();
    _materials.dispose();
    _procedure.dispose();
    _assessment.dispose();
    _observations.dispose();
    _phaseIntroduction.dispose();
    _phaseDevelopment.dispose();
    _phaseClosure.dispose();
    for (final objective in _objectives) {
      objective.dispose();
    }
    for (final phase in _phases) {
      phase.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.plan == null
                    ? 'Nouvelle fiche pédagogique'
                    : 'Modifier la fiche pédagogique',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (widget.plan == null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _importingPdf ? null : _importPdf,
                    icon: _importingPdf
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      _importingPdf
                          ? 'Lecture du PDF...'
                          : 'Importer les informations d’un PDF',
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Le texte du PDF est lu sur cet appareil. Les PDF scannés en image nécessitent une reconnaissance de texte qui n’est pas encore disponible. Vérifiez les champs extraits avant de continuer.',
                  ),
                ),
              ],
              if (widget.plan?.approvalStatus == 'submitted') ...[
                const SizedBox(height: 8),
                const ListTile(
                  leading: Icon(Icons.hourglass_top_rounded),
                  title: Text('Fiche envoyée au directeur'),
                  subtitle: Text(
                    'La suppression est désactivée pendant la validation. Vous pourrez agir après le retour du directeur.',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _sectionTitle(context, 'En-tête de la fiche'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(
                    _activeWorkspace == null
                        ? 'Classe active'
                        : '${_activeWorkspace!.level} · ${_activeWorkspace!.className}',
                  ),
                  subtitle: Text(
                    [
                          'Date : ${_formatDate(_lessonDate)}',
                          _activeWorkspace?.schoolName,
                          _activeWorkspace?.teacherName,
                        ]
                        .whereType<String>()
                        .where((value) => value.isNotEmpty)
                        .join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: 'Modifier la date',
                    onPressed: _chooseLessonDate,
                    icon: const Icon(Icons.edit_calendar_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _sectionTitle(context, 'Leçon prévue et emploi du temps'),
              if (_scheduleOptionsLoading)
                const LinearProgressIndicator()
              else if (_scheduleOptionsError != null)
                Text(
                  'Le programme et l’emploi du temps ne sont pas encore disponibles. '
                  'Vérifiez que les migrations 010 et 012 sont appliquées et que le programme est chargé.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                )
              else ...[
                DropdownButtonFormField<String?>(
                  initialValue: _selectedProgramLessonId,
                  decoration: InputDecoration(
                    labelText:
                        'Leçon du programme — ${_monthName(_lessonDate.month)}',
                    helperText: _programLessons.isEmpty
                        ? 'Aucune leçon ${_activeWorkspace?.level ?? ''} importée pour ce mois ; vous pourrez compléter les champs manuellement.'
                        : _selectedTimetableSlotId == null
                        ? 'Choisissez un créneau ci-dessous pour proposer une leçon correspondante.'
                        : 'Leçon proposée d’après le créneau sélectionné ; vérifiez-la avant l’enregistrement.',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Saisie manuelle'),
                    ),
                    ..._programLessons.map(
                      (lesson) => DropdownMenuItem<String?>(
                        value: lesson.id,
                        child: Text(
                          '${lesson.discipline} · ${lesson.subject} · ${lesson.title}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _selectProgramLesson,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedTimetableSlotId,
                  decoration: InputDecoration(
                    labelText: 'Créneau de l’emploi du temps',
                    helperText: _timetableSlots.isEmpty
                        ? 'Aucun créneau ${_activeWorkspace?.level ?? ''} enregistré pour ${_dayName(_lessonDate.weekday)} ; vous pourrez saisir la date sans créneau.'
                        : 'Choisissez le créneau du ${_dayName(_lessonDate.weekday)} ; une leçon correspondante non réalisée sera proposée.',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Aucun créneau associé'),
                    ),
                    ..._timetableSlots.map(
                      (slot) => DropdownMenuItem<String?>(
                        value: slot.id,
                        child: Text(
                          slot.displayLabel,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _selectTimetableSlot,
                ),
                if (_selectedProgramLessonId != null &&
                    _programLessons.any(
                      (lesson) => lesson.id == _selectedProgramLessonId,
                    ))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Source : ${_selectedProgramLesson!.sourceDocument ?? 'programme annuel'}'
                      '${_selectedProgramLesson!.sourcePage == null ? '' : ', page ${_selectedProgramLesson!.sourcePage}'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              _sectionTitle(context, '1. Classe et classement pédagogique'),
              _choice(
                label: 'Champ disciplinaire',
                value: _fieldChoice,
                items: [..._taxonomy.keys, 'Autre'],
                onChanged: (value) => setState(() {
                  _fieldChoice = value;
                  _field.text = value == 'Autre' ? '' : value ?? '';
                  _subjectChoice = null;
                  _subject.clear();
                  _disciplineChoice = null;
                  _discipline.clear();
                  _selectedResources.clear();
                }),
              ),
              if (_fieldChoice == 'Autre')
                _input(
                  _field,
                  'Champ disciplinaire à préciser',
                  required: true,
                ),
              _choice(
                label: 'Discipline',
                value: _subjectChoice,
                items: [...?_taxonomy[_fieldChoice]?.keys, 'Autre'],
                onChanged: (value) => setState(() {
                  _subjectChoice = value;
                  _subject.text = value == 'Autre' ? '' : value ?? '';
                  _disciplineChoice = null;
                  _discipline.clear();
                  _selectedResources.clear();
                }),
              ),
              if (_subjectChoice == 'Autre')
                _input(_subject, 'Discipline à préciser', required: true),
              _choice(
                label: 'Sous-domaine / matière',
                value: _disciplineChoice,
                items: [...?_taxonomy[_fieldChoice]?[_subjectChoice], 'Autre'],
                onChanged: (value) => setState(() {
                  _disciplineChoice = value;
                  _discipline.text = value == 'Autre' ? '' : value ?? '';
                  _selectedResources.clear();
                }),
              ),
              if (_disciplineChoice == 'Autre')
                _input(_discipline, 'Sous-domaine à préciser', required: true),
              const SizedBox(height: 8),
              _sectionTitle(context, '2. Préparation de la leçon'),
              _input(_theme, 'Thème', required: true),
              const SizedBox(height: 10),
              _input(_title, 'Titre de la leçon', required: true),
              const SizedBox(height: 10),
              _input(
                _duration,
                'Durée en minutes',
                keyboard: TextInputType.number,
                required: true,
              ),
              const SizedBox(height: 8),
              _sectionTitle(context, 'Objectifs d’apprentissage'),
              ..._objectives.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _input(
                          entry.value,
                          'O${entry.key + 1} — À la fin, l’élève sera capable de…',
                          maxLines: 2,
                        ),
                      ),
                      if (_objectives.length > 1)
                        IconButton(
                          tooltip: 'Retirer cet objectif',
                          onPressed: () => setState(() {
                            _objectives.removeAt(entry.key).dispose();
                          }),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _objectives.add(TextEditingController())),
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter un objectif'),
                ),
              ),
              _input(_techniques, 'Techniques / méthodes', maxLines: 2),
              const SizedBox(height: 10),
              _input(_materials, 'Matériels et supports', maxLines: 2),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bibliothèque pédagogique',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ressources filtrées selon la discipline choisie. '
                        'Les ressources sélectionnées seront liées à cette fiche.',
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _loadingResources ? null : _chooseResources,
                        icon: _loadingResources
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.library_books_outlined),
                        label: Text(
                          _selectedResources.isEmpty
                              ? 'Parcourir les ressources'
                              : '${_selectedResources.length} ressource(s) liée(s)',
                        ),
                      ),
                      if (_selectedResources.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          children: _selectedResources
                              .map(
                                (resource) => Chip(
                                  label: Text(
                                    resource['title'] as String? ??
                                        'Ressource liée',
                                  ),
                                  onDeleted: () => setState(
                                    () => _selectedResources.remove(resource),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _sectionTitle(context, '3. Déroulement de la séance'),
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Pour chaque étape, précisez séparément ce que fait '
                    'l’enseignant et ce que font les apprenants.',
                  ),
                ),
              ),
              ..._phases.asMap().entries.map(
                (entry) => _phaseCard(context, entry.key, entry.value),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(
                    () => _phases.add(_PhaseDraft('Nouvelle étape')),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter une étape'),
                ),
              ),
              _input(_procedure, 'Notes complémentaires', maxLines: 3),
              _input(
                _assessment,
                'Critères ou modalités d’évaluation',
                maxLines: 2,
              ),
              _input(_observations, 'Observations générales', maxLines: 2),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _showPreview,
                  icon: const Icon(Icons.preview_outlined),
                  label: const Text('Aperçu de la fiche'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed:
                      _saving || widget.plan?.approvalStatus == 'submitted'
                      ? null
                      : _save,
                  child: Text(
                    _saving
                        ? 'Enregistrement...'
                        : widget.plan?.approvalStatus == 'submitted'
                        ? 'En attente du directeur'
                        : widget.plan == null
                        ? 'Enregistrer la fiche'
                        : 'Enregistrer les modifications',
                  ),
                ),
              ),
              if (widget.plan != null)
                if (widget.plan!.approvalStatus == 'draft' ||
                    widget.plan!.approvalStatus == 'changes_requested')
                  TextButton.icon(
                    onPressed: _saving ? null : _submit,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Envoyer au directeur'),
                  ),
              if (widget.plan != null &&
                  widget.plan!.approvalStatus != 'submitted')
                TextButton.icon(
                  onPressed: _saving ? null : _delete,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text(
                    'Supprimer la fiche',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    TextInputType? keyboard,
    int maxLines = 1,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      minLines: maxLines > 1 ? 2 : 1,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) => value == null || value.trim().isEmpty
                ? 'Champ obligatoire'
                : null
          : null,
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _choice({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: items
            .map((item) => DropdownMenuItem(value: item, child: Text(item)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _save() async {
    if (widget.plan?.approvalStatus == 'submitted') return;
    if (!_formKey.currentState!.validate()) return;
    if (!_resourceLinksReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Attendez le chargement des ressources liées avant d’enregistrer.',
          ),
        ),
      );
      return;
    }
    final learningObjectives = _objectives
        .map((controller) => controller.text.trim())
        .where((objective) => objective.isNotEmpty)
        .toList();
    if (learningObjectives.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Renseignez au moins un objectif d’apprentissage.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await widget.repository.createPlan(
        subject: _subject.text.trim(),
        disciplinaryField: _field.text.trim(),
        theme: _theme.text.trim(),
        title: _title.text.trim(),
        discipline: _discipline.text.trim(),
        lessonDate: _lessonDate,
        objective: learningObjectives.join('\n'),
        learningObjectives: learningObjectives,
        lessonPhases: _phases
            .map(
              (phase) => {
                'name': phase.name.trim(),
                'step': phase.step,
                'teacher_activity': phase.teacherController.text.trim(),
                'learner_activity': phase.learnerController.text.trim(),
                'observations': phase.observationsController.text.trim(),
              },
            )
            .toList(),
        duration: _duration.text.trim(),
        techniques: _techniques.text.trim(),
        materials: _materials.text.trim(),
        procedure: _procedure.text.trim(),
        assessment: _assessment.text.trim(),
        observations: _observations.text.trim(),
        phaseIntroduction: _legacyPhaseText(0, 2),
        phaseDevelopment: _legacyPhaseText(2, 5),
        phaseClosure: _legacyPhaseText(5, _phases.length),
        resourceIds: _selectedResources
            .map((resource) => resource['id'] as String)
            .toList(),
        programLessonId: _selectedProgramLessonId,
        timetableSlotId: _selectedTimetableSlotId,
        id: widget.plan?.id,
        resetApproval: widget.plan?.approvalStatus == 'approved',
      );
      if (!result.synced && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _selectedResources.isEmpty
                  ? 'Fiche enregistrée sur cet appareil. Synchronisation en attente.'
                  : 'Fiche enregistrée sur cet appareil. Les ressources liées devront être rattachées après reconnexion.',
            ),
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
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

  String _legacyPhaseText(int start, int end) {
    return _phases
        .skip(start)
        .take(end - start)
        .map(
          (phase) => [
            phase.name,
            'Enseignant : ${phase.teacherController.text.trim()}',
            'Apprenants : ${phase.learnerController.text.trim()}',
            if (phase.observationsController.text.trim().isNotEmpty)
              'Observations : ${phase.observationsController.text.trim()}',
          ].join('\n'),
        )
        .join('\n\n');
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette fiche ?'),
        content: const Text('Cette action est définitive.'),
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
    setState(() => _saving = true);
    try {
      final synced = await widget.repository.deletePlan(widget.plan!.id);
      if (!mounted) return;
      if (!synced) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Fiche supprimée de cet appareil ; synchronisation en attente.',
            ),
          ),
        );
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await widget.repository.submitForApproval(widget.plan!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Envoi impossible : $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ApprovalChip extends StatelessWidget {
  const _ApprovalChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'submitted' => ('En attente', Colors.orange),
      'approved' => ('Validée', Colors.green),
      'changes_requested' => ('À corriger', Colors.red),
      _ => ('Brouillon', Colors.grey),
    };
    return Chip(
      label: Text(label),
      labelStyle: TextStyle(color: color, fontSize: 11),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _PhaseDraft {
  _PhaseDraft(
    this.name, {
    this.step,
    String teacherActivity = '',
    String learnerActivity = '',
    String observations = '',
  }) : teacherController = TextEditingController(text: teacherActivity),
       learnerController = TextEditingController(text: learnerActivity),
       observationsController = TextEditingController(text: observations);

  String name;
  final String? step;
  final TextEditingController teacherController;
  final TextEditingController learnerController;
  final TextEditingController observationsController;

  void dispose() {
    teacherController.dispose();
    learnerController.dispose();
    observationsController.dispose();
  }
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
