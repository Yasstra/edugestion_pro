import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/supabase/supabase_config.dart';
import '../data/curriculum_schedule.dart';
import '../data/lesson_plan.dart';
import '../data/lesson_plan_pdf_importer.dart';
import '../data/lesson_plans_repository.dart';
import 'planning_page.dart';

class DailyHomeworkPage extends StatefulWidget {
  const DailyHomeworkPage({super.key, this.date});

  final DateTime? date;

  @override
  State<DailyHomeworkPage> createState() => _DailyHomeworkPageState();
}

class _DailyHomeworkPageState extends State<DailyHomeworkPage> {
  final _repository = LessonPlansRepository();
  final _formKey = GlobalKey<FormState>();
  final _instructions = TextEditingController();
  late DateTime _date = widget.date ?? DateTime.now();
  late Future<_DailyHomeworkData> _data;
  String? _selectedTimetableSlotId;
  String? _selectedProgramLessonId;
  String? _selectedSubject;
  Uint8List? _homeworkFileBytes;
  String? _homeworkFileName;
  String? _homeworkFileMimeType;
  bool _showEntryForm = false;
  bool _saving = false;
  bool _importingFile = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  void _reload() => _data = _load();

  Future<_DailyHomeworkData> _load() async {
    final plans = await _repository.fetchPlans();
    if (!SupabaseConfig.isConfigured) {
      return _DailyHomeworkData(plans: plans);
    }

    try {
      final programLessons = await _repository.fetchProgramLessons(date: _date);
      List<TimetableSlot> timetableSlots;
      Object? timetableError;
      try {
        timetableSlots = await _repository.fetchTimetableSlots(date: _date);
      } catch (error) {
        timetableSlots = const [];
        timetableError = error;
      }
      return _DailyHomeworkData(
        plans: plans,
        timetableSlots: timetableSlots,
        programLessons: programLessons,
        timetableError: timetableError,
      );
    } catch (error) {
      return _DailyHomeworkData(plans: plans, planningError: error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Devoirs du jour')),
    body: FutureBuilder<_DailyHomeworkData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _loadError(context);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _buildContent(context, snapshot.data!);
      },
    ),
  );

  Widget _loadError(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Impossible de charger les fiches du jour.',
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

  Widget _buildContent(BuildContext context, _DailyHomeworkData data) {
    final assignments = dailyHomeworkForSchedule(
      plans: data.plans,
      date: _date,
      timetableSlots: data.timetableSlots,
      programLessons: data.programLessons,
    );
    final canAddHomework =
        SupabaseConfig.isConfigured &&
        data.planningError == null &&
        assignments.length < dailyHomeworkLimit &&
        isAcademicProgramMonth(_date.month) &&
        data.programLessons.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _dateControl(context),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${assignments.length} / $dailyHomeworkLimit devoirs saisis',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Les devoirs sont liés aux matières et aux leçons prévues '
                  'pour la classe ce mois-ci. Maximum : deux par jour.',
                ),
                if (assignments.length > dailyHomeworkLimit) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Plus de deux devoirs existent pour cette date. '
                    'Tous restent affichés ; aucun n’est masqué.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                if (assignments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _shareHomeworkWithParents(assignments),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text(
                        'Partager aux parents (WhatsApp / SMS)',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!SupabaseConfig.isConfigured) _configurationNotice(context),
        if (data.planningError != null) _planningLoadNotice(context),
        if (!isAcademicProgramMonth(_date.month))
          _outsideProgramPeriodNotice(context),
        const SizedBox(height: 8),
        _timetableOverview(context, data, assignments),
        const SizedBox(height: 8),
        if (assignments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'Aucun devoir saisi pour cette date.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          )
        else ...[
          for (var index = 0; index < assignments.length; index++) ...[
            DailyHomeworkPreviewCard(
              item: assignments[index].item,
              date: _date,
              timetableSlot: assignments[index].timetableSlot,
              programLesson: assignments[index].programLesson,
              ordinal: index + 1,
            ),
            const SizedBox(height: 12),
          ],
        ],
        if (assignments.length < dailyHomeworkLimit) ...[
          if (_showEntryForm && canAddHomework)
            _entryForm(context, data, assignments)
          else if (canAddHomework)
            FilledButton.icon(
              onPressed: () => _startEntry(data),
              icon: const Icon(Icons.add),
              label: Text(
                'Ajouter le devoir ${assignments.length + 1} par matière',
              ),
            )
          else if (SupabaseConfig.isConfigured &&
              data.planningError == null &&
              isAcademicProgramMonth(_date.month))
            _planningSetupNotice(context, data),
        ],
      ],
    );
  }

  Widget _dateControl(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          _dateLabel(_date),
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      OutlinedButton.icon(
        onPressed: _chooseDate,
        icon: const Icon(Icons.calendar_today_outlined),
        label: const Text('Changer'),
      ),
    ],
  );

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';

  void _shareHomeworkWithParents(List<ScheduledDailyHomework> assignments) {
    final buffer = StringBuffer();
    const dayNames = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    final day = dayNames[_date.weekday - 1];
    final dateStr = '$day ${_date.day}/${_date.month}/${_date.year}';

    buffer.writeln('📚 *Devoirs de maison ($dateStr)*');
    buffer.writeln('');
    for (final assignment in assignments) {
      final plan = assignment.item.plan;
      final phase = assignment.item.phase;
      final subject = plan.subject;
      final title = plan.title ?? plan.theme;
      final consigne = phase.learnerActivity.isNotEmpty
          ? phase.learnerActivity
          : (phase.teacherActivity.isNotEmpty
                ? phase.teacherActivity
                : 'Consigne du jour');
      buffer.writeln('• *$subject* ($title) :');
      buffer.writeln('   $consigne');
      buffer.writeln('');
    }
    buffer.writeln('Bonne application et bon travail aux enfants !');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Texte des devoirs copié ! Collez-le dans votre groupe WhatsApp ou par SMS aux parents.',
        ),
        duration: Duration(seconds: 4),
      ),
    );
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return;
    setState(() {
      _date = date;
      _selectedTimetableSlotId = null;
      _selectedProgramLessonId = null;
      _selectedSubject = null;
      _showEntryForm = false;
      _instructions.clear();
      _clearHomeworkFile();
      _reload();
    });
  }

  Widget _configurationNotice(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'Cette installation n’est pas connectée à Supabase. '
        'Les fiches en cache restent visibles, mais le programme, '
        'l’emploi du temps et l’enregistrement des devoirs ne sont '
        'pas disponibles.',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );

  Widget _planningLoadNotice(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Le programme annuel de cette classe n’a pas pu être chargé. '
            'Les devoirs existants restent consultables ; réessayez avant '
            'd’en ajouter un.',
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );

  Widget _outsideProgramPeriodNotice(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'La programmation des devoirs suit la période scolaire du 1er octobre '
        'au 31 mai. Aucune matière du programme annuel ne peut être proposée '
        'pour ce mois.',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );

  Widget _timetableOverview(
    BuildContext context,
    _DailyHomeworkData data,
    List<ScheduledDailyHomework> assignments,
  ) {
    if (data.timetableSlots.isEmpty) {
      return ListTile(
        leading: const Icon(Icons.schedule_outlined),
        title: Text(
          data.timetableError == null
              ? 'Aucun créneau enregistré pour ce jour.'
              : 'Emploi du temps momentanément indisponible.',
        ),
        subtitle: const Text(
          'Le créneau aide à situer le devoir, mais il n’est pas obligatoire.',
        ),
      );
    }

    return ExpansionTile(
      leading: const Icon(Icons.schedule_outlined),
      title: const Text('Emploi du temps enregistré'),
      subtitle: Text('${data.timetableSlots.length} créneau(x) pour ce jour'),
      children: [
        for (final slot in data.timetableSlots)
          ListTile(
            dense: true,
            title: Text(slot.subject),
            subtitle: Text(
              '${slot.displayStartsAt}–${slot.displayEndsAt} · '
              '${slot.discipline}',
            ),
            trailing:
                assignments.any(
                  (assignment) => assignment.timetableSlot?.id == slot.id,
                )
                ? const Icon(Icons.assignment_turned_in_outlined)
                : const Text('Sans devoir'),
          ),
      ],
    );
  }

  Widget _planningSetupNotice(BuildContext context, _DailyHomeworkData data) {
    final message = data.programLessons.isEmpty
        ? 'Aucune leçon du programme annuel n’est enregistrée pour cette '
              'classe et ce mois. Ajoutez ou importez la répartition annuelle.'
        : 'Les données du programme annuel ne sont pas disponibles.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(builder: (_) => const PlanningPage()),
              ),
              icon: const Icon(Icons.edit_calendar_outlined),
              label: const Text('Vérifier programme et emploi du temps'),
            ),
          ],
        ),
      ),
    );
  }

  void _startEntry(_DailyHomeworkData data) {
    final lesson = data.programLessons.first;
    final matchingSlots = data.timetableSlots
        .where((slot) => slot.subject == lesson.subject)
        .toList();
    setState(() {
      _selectedSubject = lesson.subject;
      _selectedProgramLessonId = lesson.id;
      _selectedTimetableSlotId = matchingSlots.firstOrNull?.id;
      _showEntryForm = true;
    });
  }

  Widget _entryForm(
    BuildContext context,
    _DailyHomeworkData data,
    List<ScheduledDailyHomework> assignments,
  ) {
    final subjects = data.programLessons
        .map((lesson) => lesson.subject)
        .toSet();
    final matchingLessons = data.programLessons
        .where((lesson) => lesson.subject == _selectedSubject)
        .toList();
    final matchingSlots = data.timetableSlots
        .where((slot) => slot.subject == _selectedSubject)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Devoir ${assignments.length + 1} sur $dailyHomeworkLimit',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: subjects.contains(_selectedSubject)
                    ? _selectedSubject
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Matière'),
                items: [
                  for (final subject in subjects)
                    DropdownMenuItem(value: subject, child: Text(subject)),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(() {
                        _selectedSubject = value;
                        final lessons = data.programLessons
                            .where((lesson) => lesson.subject == value)
                            .toList();
                        _selectedProgramLessonId = lessons.firstOrNull?.id;
                        _selectedTimetableSlotId = data.timetableSlots
                            .where((slot) => slot.subject == value)
                            .firstOrNull
                            ?.id;
                      }),
                validator: (value) =>
                    value == null ? 'Choisissez une matière.' : null,
              ),
              const SizedBox(height: 12),
              if (matchingLessons.isEmpty)
                const Text('Aucune leçon annuelle n’est prévue pour ce mois.')
              else
                DropdownButtonFormField<String>(
                  key: ValueKey('program-lesson-$_selectedSubject'),
                  initialValue:
                      matchingLessons.any(
                        (lesson) => lesson.id == _selectedProgramLessonId,
                      )
                      ? _selectedProgramLessonId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Leçon prévue ce mois',
                  ),
                  items: [
                    for (final lesson in matchingLessons)
                      DropdownMenuItem(
                        value: lesson.id,
                        child: Text(
                          '${lesson.title} · ${lesson.theme}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) =>
                            setState(() => _selectedProgramLessonId = value),
                  validator: (value) => value == null
                      ? 'Choisissez une leçon du programme.'
                      : null,
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('timetable-slot-$_selectedSubject'),
                initialValue:
                    matchingSlots.any(
                      (slot) => slot.id == _selectedTimetableSlotId,
                    )
                    ? _selectedTimetableSlotId
                    : '',
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Créneau correspondant (facultatif)',
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Sans créneau'),
                  ),
                  for (final slot in matchingSlots)
                    DropdownMenuItem(
                      value: slot.id,
                      child: Text(
                        slot.displayLabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) => setState(
                        () => _selectedTimetableSlotId =
                            value == null || value.isEmpty ? null : value,
                      ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _saving || _importingFile ? null : _pickHomeworkFile,
                icon: _importingFile
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file),
                label: const Text('Charger un PDF ou une image'),
              ),
              const SizedBox(height: 4),
              Text(
                'Le texte d’un PDF lisible est prérempli et reste modifiable. '
                'Pour une image ou un scan, le fichier est joint mais sans OCR : '
                'saisissez la consigne ci-dessous.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_homeworkFileName != null) ...[
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      _homeworkFileMimeType?.startsWith('image/') == true &&
                          _homeworkFileBytes != null
                      ? Image.memory(
                          _homeworkFileBytes!,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.description_outlined),
                  title: Text(
                    _homeworkFileName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: const Text('Fichier prêt à joindre au devoir'),
                  trailing: IconButton(
                    tooltip: 'Retirer le fichier',
                    onPressed: _saving
                        ? null
                        : () => setState(_clearHomeworkFile),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructions,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Consigne du devoir',
                  alignLabelWithHint: true,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Saisissez la consigne réellement donnée.'
                    : null,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed:
                        _saving ||
                            matchingLessons.isEmpty ||
                            _selectedProgramLessonId == null
                        ? null
                        : () => _saveHomework(assignments, data),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: const Text('Enregistrer le devoir'),
                  ),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            _showEntryForm = false;
                            _instructions.clear();
                            _selectedSubject = null;
                            _selectedProgramLessonId = null;
                            _selectedTimetableSlotId = null;
                            _clearHomeworkFile();
                          }),
                    child: const Text('Annuler'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickHomeworkFile() async {
    final selection = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (selection == null || selection.files.isEmpty || !mounted) return;
    final file = selection.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      _showMessage('Impossible de lire le fichier sélectionné.');
      return;
    }
    if (bytes.length > 15 * 1024 * 1024) {
      _showMessage('Le fichier dépasse la limite de 15 Mo.');
      return;
    }
    final extension = file.extension?.toLowerCase();
    final mimeType = switch (extension) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
    if (mimeType == null) {
      _showMessage('Format non pris en charge.');
      return;
    }

    if (mimeType == 'application/pdf' && _instructions.text.trim().isNotEmpty) {
      final replaceText = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remplacer la consigne actuelle ?'),
          content: const Text(
            'Si le PDF contient du texte lisible, il remplacera la consigne '
            'déjà saisie. Votre réponse est nécessaire avant de continuer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Garder ma saisie'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remplacer'),
            ),
          ],
        ),
      );
      if (replaceText != true || !mounted) return;
    }

    setState(() {
      _importingFile = true;
      _homeworkFileBytes = bytes;
      _homeworkFileName = file.name;
      _homeworkFileMimeType = mimeType;
    });
    try {
      if (mimeType == 'application/pdf') {
        final drafts = await LessonPlanPdfImporter.extract(
          bytes: bytes,
          sourceName: file.name,
        );
        final extractedText = drafts
            .map((draft) => draft.text.trim())
            .where((text) => text.isNotEmpty)
            .join('\n\n');
        if (extractedText.isNotEmpty) {
          _instructions.text = extractedText;
          _instructions.selection = TextSelection.collapsed(
            offset: _instructions.text.length,
          );
          _showMessage(
            'Texte importé dans la consigne. Relisez-le et corrigez-le avant '
            'd’enregistrer.',
          );
        } else {
          _showMessage(
            'Aucun texte lisible dans ce PDF. Le fichier est joint ; '
            'saisissez la consigne manuellement.',
          );
        }
      } else {
        _showMessage(
          'Image jointe. L’OCR n’est pas disponible ; saisissez la consigne '
          'manuellement.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Lecture du PDF impossible : $error');
      }
    } finally {
      if (mounted) setState(() => _importingFile = false);
    }
  }

  void _clearHomeworkFile() {
    _homeworkFileBytes = null;
    _homeworkFileName = null;
    _homeworkFileMimeType = null;
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _saveHomework(
    List<ScheduledDailyHomework> assignments,
    _DailyHomeworkData data,
  ) async {
    if (assignments.length >= dailyHomeworkLimit ||
        !_formKey.currentState!.validate()) {
      return;
    }
    final slot = data.timetableSlots
        .where((item) => item.id == _selectedTimetableSlotId)
        .firstOrNull;
    final lesson = data.programLessons
        .where((item) => item.id == _selectedProgramLessonId)
        .firstOrNull;
    if (lesson == null || lesson.subject != _selectedSubject) return;
    setState(() => _saving = true);
    try {
      final result = await _repository.createPlan(
        subject: lesson.subject,
        disciplinaryField: lesson.disciplinaryField,
        theme: lesson.theme,
        title: lesson.title,
        discipline: lesson.discipline,
        lessonDate: _date,
        objective: '',
        learningObjectives: const [],
        lessonPhases: [
          {
            'name': 'Prolongement / transfert / devoir',
            'teacher_activity': '',
            'learner_activity': _instructions.text.trim(),
            'observations': '',
          },
        ],
        duration: '',
        techniques: '',
        materials: '',
        procedure: '',
        assessment: '',
        observations: '',
        phaseIntroduction: '',
        phaseDevelopment: '',
        phaseClosure: '',
        resourceIds: const [],
        programLessonId: lesson.id,
        timetableSlotId: slot?.id,
        homeworkAttachmentBytes: _homeworkFileBytes,
        homeworkAttachmentName: _homeworkFileName,
        homeworkAttachmentMimeType: _homeworkFileMimeType,
      );
      if (!mounted) return;
      setState(() {
        _showEntryForm = false;
        _instructions.clear();
        _selectedSubject = null;
        _selectedTimetableSlotId = null;
        _selectedProgramLessonId = null;
        _clearHomeworkFile();
        _reload();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.synced
                ? 'Devoir enregistré pour ${lesson.subject}.'
                : 'Devoir enregistré sur cet appareil ; synchronisation en attente.',
          ),
        ),
      );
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

class DailyHomeworkPreviewCard extends StatelessWidget {
  const DailyHomeworkPreviewCard({
    required this.item,
    required this.date,
    this.timetableSlot,
    this.programLesson,
    this.ordinal,
    super.key,
  });

  final DailyHomeworkItem item;
  final DateTime date;
  final TimetableSlot? timetableSlot;
  final ProgramLesson? programLesson;
  final int? ordinal;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              if (ordinal != null) 'Devoir $ordinal',
              item.plan.title?.trim().isNotEmpty == true
                  ? item.plan.title!
                  : item.plan.theme,
            ].join(' · '),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(_metadata),
          if (programLesson != null) ...[
            const SizedBox(height: 4),
            Text(
              'Programme annuel : ${programLesson!.title} · ${programLesson!.theme}',
            ),
          ],
          if (timetableSlot == null || programLesson == null) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (timetableSlot == null) 'Créneau non rattaché',
                if (programLesson == null) 'Leçon annuelle non rattachée',
              ].join(' · '),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const Divider(height: 24),
          Text(item.phase.name, style: Theme.of(context).textTheme.titleSmall),
          if (item.phase.learnerActivity.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Activités / attitudes des apprenants',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(item.phase.learnerActivity),
          ],
          if (item.phase.teacherActivity.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Rôle / activités de l’enseignant',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(item.phase.teacherActivity),
          ],
          if (item.phase.observations.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Observations', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(item.phase.observations),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _showPagePreview(context),
            icon: const Icon(Icons.preview_outlined),
            label: const Text('Aperçu de la page'),
          ),
          if (item.plan.homeworkAttachmentPath != null) ...[
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                item.plan.homeworkAttachmentMimeType?.startsWith('image/') ==
                        true
                    ? Icons.image_outlined
                    : Icons.picture_as_pdf_outlined,
              ),
              title: Text(
                item.plan.homeworkAttachmentName ?? 'Document joint',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: 'Ouvrir le document joint',
                onPressed: () => _openAttachment(context),
                icon: const Icon(Icons.open_in_new),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  String get _metadata => [
    _dateLabel(date),
    if (timetableSlot != null)
      '${timetableSlot!.displayStartsAt}–${timetableSlot!.displayEndsAt}',
    item.plan.subject,
    if (timetableSlot == null) item.plan.discipline,
  ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');

  Future<void> _openAttachment(BuildContext context) async {
    try {
      final url = await Supabase.instance.client.storage
          .from('daily-homework')
          .createSignedUrl(item.plan.homeworkAttachmentPath!, 60);
      if (!await launchUrl(Uri.parse(url))) {
        throw StateError('Aucune application ne peut ouvrir ce document.');
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ouverture du document impossible : $error')),
        );
      }
    }
  }

  void _showPagePreview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
          child: Column(
            children: [
              AppBar(
                title: const Text('Aperçu du devoir'),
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
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            'DEVOIR DU JOUR',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _pageLine('Date et matière', _metadata),
                        _pageLine('Thème', item.plan.theme),
                        if (item.plan.title?.trim().isNotEmpty == true)
                          _pageLine('Titre de la fiche', item.plan.title!),
                        const Divider(height: 32),
                        Text(
                          item.phase.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (item.phase.learnerActivity.trim().isNotEmpty)
                          _pageLine(
                            'Activités / attitudes des apprenants',
                            item.phase.learnerActivity,
                          ),
                        if (item.phase.teacherActivity.trim().isNotEmpty)
                          _pageLine(
                            'Rôle / activités de l’enseignant',
                            item.phase.teacherActivity,
                          ),
                        if (item.phase.observations.trim().isNotEmpty)
                          _pageLine('Observations', item.phase.observations),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageLine(String label, String? value) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(value == null || value.trim().isEmpty ? '—' : value),
      ],
    ),
  );

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _DailyHomeworkData {
  const _DailyHomeworkData({
    required this.plans,
    this.timetableSlots = const [],
    this.programLessons = const [],
    this.planningError,
    this.timetableError,
  });

  final List<LessonPlan> plans;
  final List<TimetableSlot> timetableSlots;
  final List<ProgramLesson> programLessons;
  final Object? planningError;
  final Object? timetableError;
}
