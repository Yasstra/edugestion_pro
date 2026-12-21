import 'package:flutter/material.dart';

import '../data/lesson_plan_pdf_parser.dart';

class LessonPlanPdfImportPatch {
  const LessonPlanPdfImportPatch({
    required this.fields,
    required this.objectives,
    required this.phases,
    this.unmappedText,
  });

  final Map<String, String> fields;
  final List<String>? objectives;
  final Map<String, LessonPlanPdfPhase> phases;
  final String? unmappedText;
}

class LessonPlanPdfImportReviewDialog extends StatefulWidget {
  const LessonPlanPdfImportReviewDialog({
    required this.draft,
    required this.currentValues,
    required this.currentObjectives,
    required this.currentPhases,
    this.contextWarnings = const [],
    super.key,
  });

  final LessonPlanPdfDraft draft;
  final Map<String, String> currentValues;
  final List<String> currentObjectives;
  final Map<String, bool> currentPhases;
  final List<String> contextWarnings;

  @override
  State<LessonPlanPdfImportReviewDialog> createState() =>
      _LessonPlanPdfImportReviewDialogState();
}

class _LessonPlanPdfImportReviewDialogState
    extends State<LessonPlanPdfImportReviewDialog> {
  late final Map<String, TextEditingController> _fields;
  late final Map<String, bool> _selectedFields;
  late final List<TextEditingController> _objectives;
  late final List<_ReviewPhaseDraft> _phases;
  late final TextEditingController _unmappedText;
  late final TextEditingController _sourceText;
  late bool _applyObjectives;
  late bool _applyUnmappedText;
  bool _applySourceText = false;

  static const _fieldLabels = <String, String>{
    'disciplinaryField': 'Champ disciplinaire',
    'subject': 'Discipline',
    'discipline': 'Sous-domaine / matière',
    'theme': 'Thème',
    'title': 'Titre de la leçon',
    'durationMinutes': 'Durée en minutes',
    'techniques': 'Techniques / méthodes',
    'materials': 'Matériels et supports',
    'procedure': 'Notes complémentaires',
  };

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    final values = <String, String>{
      'disciplinaryField': draft.disciplinaryField ?? '',
      'subject': draft.subject ?? '',
      'discipline': draft.discipline ?? '',
      'theme': draft.theme ?? '',
      'title': draft.title ?? '',
      'durationMinutes': draft.durationMinutes?.toString() ?? '',
      'techniques': draft.techniques ?? '',
      'materials': draft.materials ?? '',
      'procedure': draft.procedure ?? '',
    };
    _fields = {
      for (final entry in values.entries)
        entry.key: TextEditingController(text: entry.value),
    };
    _selectedFields = {
      for (final entry in values.entries)
        entry.key:
            entry.value.trim().isNotEmpty &&
            !entry.value.contains('\uFFFD') &&
            (widget.currentValues[entry.key] ?? '').trim().isEmpty,
    };
    _objectives = [
      for (final objective in draft.objectives)
        TextEditingController(text: objective),
    ];
    _applyObjectives =
        draft.objectives.isNotEmpty &&
        !draft.objectives.any((value) => value.contains('\uFFFD')) &&
        widget.currentObjectives.every((value) => value.trim().isEmpty);
    _phases = [
      for (final phase in draft.phases)
        _ReviewPhaseDraft(
          phase,
          selected:
              !(widget.currentPhases[lessonPlanPdfPhaseKey(phase.name)] ??
                  false) &&
              ![
                phase.name,
                phase.teacherActivity,
                phase.learnerActivity,
                phase.observations,
                phase.unmappedText,
              ].any((value) => value.contains('\uFFFD')),
        ),
    ];
    _unmappedText = TextEditingController(text: draft.unmappedText ?? '');
    _applyUnmappedText =
        ![
          draft.unmappedText ?? '',
          ...draft.phases.map((phase) => phase.unmappedText),
        ].any((value) => value.contains('\uFFFD')) &&
        ((draft.unmappedText ?? '').trim().isNotEmpty ||
            draft.phases.any((phase) => phase.unmappedText.trim().isNotEmpty));
    _sourceText = TextEditingController(text: draft.text);
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    for (final controller in _objectives) {
      controller.dispose();
    }
    for (final phase in _phases) {
      phase.dispose();
    }
    _unmappedText.dispose();
    _sourceText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return AlertDialog(
      title: const Text('Vérifier les informations importées'),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.sizeOf(context).height * .68,
        ),
        child: SizedBox(
          width: 720,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (draft.classLevel != null || draft.sourceDate != null)
                  Text(
                    '${[if (draft.classLevel != null) 'Classe lue : ${draft.classLevel}', if (draft.sourceDate != null) 'Date lue : ${draft.sourceDate}'].join(' · ')}. Ces informations ne modifient pas la classe ni la date déjà sélectionnées.',
                  ),
                if (draft.classLevel != null || draft.sourceDate != null)
                  const SizedBox(height: 8),
                Text(
                  'PDF · pages ${draft.firstPage} à ${draft.lastPage}. '
                  'Corrigez les champs puis choisissez lesquels appliquer. '
                  'Les valeurs déjà saisies ne seront remplacées que si vous '
                  'activez explicitement leur case.',
                ),
                if (draft.warnings.isNotEmpty ||
                    widget.contextWarnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vérification nécessaire avant application',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onTertiaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          for (final warning in [
                            ...draft.warnings,
                            ...widget.contextWarnings,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '• $warning',
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const SizedBox(height: 12),
                for (final entry in _fieldLabels.entries)
                  _fieldEditor(entry.key, entry.value),
                const Divider(height: 24),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _applyObjectives,
                  title: const Text('Appliquer les objectifs'),
                  subtitle: _hasCurrentObjectives
                      ? const Text('Remplacera les objectifs déjà saisis.')
                      : null,
                  onChanged: _objectives.isEmpty
                      ? null
                      : (value) =>
                            setState(() => _applyObjectives = value ?? false),
                ),
                for (var index = 0; index < _objectives.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _objectives[index],
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Objectif ${index + 1}',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                if (_phases.isNotEmpty) ...[
                  const Divider(height: 24),
                  Text(
                    'Déroulement de la séance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Chaque étape est éditable. Le texte sans rôle clairement '
                    'identifié reste séparé jusqu’à votre vérification.',
                  ),
                  const SizedBox(height: 8),
                  for (final phase in _phases) _phaseEditor(phase),
                ],
                const Divider(height: 24),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _applyUnmappedText,
                  title: const Text(
                    'Conserver le texte du déroulement non classé dans les notes',
                  ),
                  subtitle: const Text(
                    'Décochez uniquement après avoir vérifié ce texte.',
                  ),
                  onChanged: !_hasUnmappedText
                      ? null
                      : (value) =>
                            setState(() => _applyUnmappedText = value ?? false),
                ),
                if (_unmappedText.text.trim().isNotEmpty)
                  TextField(
                    controller: _unmappedText,
                    minLines: 3,
                    maxLines: 8,
                    decoration: const InputDecoration(
                      labelText: 'Texte du déroulement non classé',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _applySourceText,
                  title: const Text('Ajouter tout le texte extrait aux notes'),
                  subtitle: const Text(
                    'Inclut aussi les informations déjà reconnues et peut '
                    'donc créer des doublons.',
                  ),
                  onChanged: (value) =>
                      setState(() => _applySourceText = value ?? false),
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Texte intégral extrait — modifiable'),
                  subtitle: const Text(
                    'Gardez-le sous les yeux pour corriger les champs ambigus.',
                  ),
                  children: [
                    TextField(
                      controller: _sourceText,
                      minLines: 6,
                      maxLines: 14,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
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
        FilledButton.icon(
          onPressed: _apply,
          icon: const Icon(Icons.check),
          label: const Text('Appliquer la sélection'),
        ),
      ],
    );
  }

  bool get _hasCurrentObjectives =>
      widget.currentObjectives.any((value) => value.trim().isNotEmpty);

  bool get _hasUnmappedText =>
      _unmappedText.text.trim().isNotEmpty ||
      _phases.any((phase) => phase.unmapped.text.trim().isNotEmpty);

  Widget _fieldEditor(String key, String label) {
    final controller = _fields[key]!;
    if (controller.text.trim().isEmpty) return const SizedBox.shrink();
    final hasCurrentValue = (widget.currentValues[key] ?? '').trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _selectedFields[key],
          title: Text('Appliquer : $label'),
          subtitle: hasCurrentValue
              ? const Text('Remplacer la valeur déjà saisie.')
              : null,
          onChanged: (value) =>
              setState(() => _selectedFields[key] = value ?? false),
        ),
        TextField(
          controller: controller,
          minLines: key == 'materials' || key == 'procedure' ? 2 : 1,
          maxLines: key == 'materials' || key == 'procedure' ? 5 : 2,
          keyboardType: key == 'durationMinutes'
              ? TextInputType.number
              : TextInputType.text,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _phaseEditor(_ReviewPhaseDraft phase) {
    final hasCurrentValue =
        widget.currentPhases[lessonPlanPdfPhaseKey(phase.value.name)] ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: phase.selected,
            title: Text('Appliquer : ${phase.name.text}'),
            subtitle: hasCurrentValue
                ? const Text('Remplacer le contenu de cette étape.')
                : null,
            onChanged: (value) =>
                setState(() => phase.selected = value ?? false),
          ),
          TextField(
            controller: phase.name,
            decoration: const InputDecoration(
              labelText: 'Nom de l’étape',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: phase.teacher,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Activités de l’enseignant',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: phase.learners,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Activités des apprenants',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: phase.observations,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Observations de l’étape',
              border: OutlineInputBorder(),
            ),
          ),
          if (phase.unmapped.text.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            TextField(
              controller: phase.unmapped,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Texte de cette étape sans rôle identifié',
                helperText:
                    'Il sera conservé dans les notes si le texte non classé est appliqué.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _apply() {
    final duration = _fields['durationMinutes']!.text.trim();
    if (_selectedFields['durationMinutes'] == true &&
        duration.isNotEmpty &&
        int.tryParse(duration) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La durée doit être un nombre entier.')),
      );
      return;
    }
    final fields = <String, String>{
      for (final key in _fieldLabels.keys)
        if (_selectedFields[key] == true &&
            _fields[key]!.text.trim().isNotEmpty)
          key: _fields[key]!.text.trim(),
    };
    final objectives = _applyObjectives
        ? _objectives
              .map((controller) => controller.text.trim())
              .where((value) => value.isNotEmpty)
              .toList()
        : null;
    final phases = <String, LessonPlanPdfPhase>{
      for (final phase in _phases)
        if (phase.selected)
          lessonPlanPdfPhaseKey(phase.value.name): LessonPlanPdfPhase(
            name: phase.name.text.trim().isEmpty
                ? phase.value.name
                : phase.name.text.trim(),
            teacherActivity: phase.teacher.text.trim(),
            learnerActivity: phase.learners.text.trim(),
            observations: phase.observations.text.trim(),
            unmappedText: phase.unmapped.text.trim(),
          ),
    };
    final unclassified = [
      if (_applyUnmappedText) _unmappedText.text.trim(),
      if (_applyUnmappedText)
        ..._phases
            .where((phase) => phase.selected)
            .map((phase) => phase.unmapped.text.trim()),
      if (_applySourceText) _sourceText.text.trim(),
    ].where((text) => text.isNotEmpty).toSet().join('\n\n');
    Navigator.pop(
      context,
      LessonPlanPdfImportPatch(
        fields: fields,
        objectives: objectives,
        phases: phases,
        unmappedText: unclassified.isEmpty ? null : unclassified,
      ),
    );
  }
}

class _ReviewPhaseDraft {
  _ReviewPhaseDraft(LessonPlanPdfPhase value, {required this.selected})
    : value = value,
      name = TextEditingController(text: value.name),
      teacher = TextEditingController(text: value.teacherActivity),
      learners = TextEditingController(text: value.learnerActivity),
      observations = TextEditingController(text: value.observations),
      unmapped = TextEditingController(text: value.unmappedText);

  final LessonPlanPdfPhase value;
  final TextEditingController name;
  final TextEditingController teacher;
  final TextEditingController learners;
  final TextEditingController observations;
  final TextEditingController unmapped;
  bool selected;

  void dispose() {
    name.dispose();
    teacher.dispose();
    learners.dispose();
    observations.dispose();
    unmapped.dispose();
  }
}

String lessonPlanPdfPhaseKey(String value) {
  final key = value
      .toLowerCase()
      .replaceAll(RegExp(r'[éèêë]'), 'e')
      .replaceAll(RegExp(r'[àâä]'), 'a')
      .replaceAll(RegExp(r'[îï]'), 'i')
      .replaceAll(RegExp(r'[ôö]'), 'o')
      .replaceAll(RegExp(r'[ùûü]'), 'u')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');
  return switch (key) {
    'rappel' ||
    'rappels' ||
    'prerequis' ||
    'rappelsprerequis' => 'rappelsprerequis',
    'analyse' || 'analyseechangesetproduction' => 'analyseechangesetproduction',
    'synthese' ||
    'application' ||
    'syntheseetapplication' => 'syntheseetapplication',
    'evaluation' || 'evaluationdesacquis' => 'evaluationdesacquis',
    'prolongement' ||
    'transfert' ||
    'devoir' ||
    'prolongementtransfertdevoir' => 'prolongementtransfertdevoir',
    _ => key,
  };
}
