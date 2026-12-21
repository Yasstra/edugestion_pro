import 'package:flutter/material.dart';

import '../../../core/utils/web_link_launcher.dart';
import '../data/lesson_plan.dart';
import '../data/lesson_plans_repository.dart';

class LessonPlanReviewPage extends StatefulWidget {
  const LessonPlanReviewPage({super.key});

  @override
  State<LessonPlanReviewPage> createState() => _LessonPlanReviewPageState();
}

class _LessonPlanReviewPageState extends State<LessonPlanReviewPage> {
  final _repository = LessonPlansRepository();
  late Future<List<Map<String, dynamic>>> _submittedPlans;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _submittedPlans = _repository.fetchSubmittedPlans();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Fiches à valider'),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () => setState(_reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _submittedPlans,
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
                    'Impossible de charger les fiches à valider : ${snapshot.error}',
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
        final plans = snapshot.data!;
        if (plans.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inbox_outlined, size: 44),
                  const SizedBox(height: 12),
                  Text(
                    'Aucune fiche en attente. Les fiches envoyées par les enseignants apparaîtront ici.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: plans.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final row = plans[index];
            final plan = LessonPlan.fromMap(row);
            final teacher = row['teacher'] as Map<String, dynamic>?;
            final classInfo = row['school_class'] as Map<String, dynamic>?;
            final teacherName = [
              teacher?['first_name'] as String?,
              teacher?['last_name'] as String?,
            ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
            final className = [
              classInfo?['level'] as String?,
              classInfo?['name'] as String?,
            ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.menu_book_outlined),
                ),
                title: Text(plan.title ?? plan.theme),
                subtitle: Text(
                  [
                    if (teacherName.isNotEmpty) teacherName,
                    if (className.isNotEmpty) className,
                    plan.subject,
                    _formatDate(plan.lessonDate),
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openReview(row, plan),
              ),
            );
          },
        );
      },
    ),
  );

  Future<void> _openReview(Map<String, dynamic> row, LessonPlan plan) async {
    final reviewed = await showDialog<bool>(
      context: context,
      builder: (_) => _LessonPlanReviewDialog(
        plan: plan,
        row: row,
        repository: _repository,
      ),
    );
    if (reviewed == true && mounted) setState(_reload);
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _LessonPlanReviewDialog extends StatefulWidget {
  const _LessonPlanReviewDialog({
    required this.plan,
    required this.row,
    required this.repository,
  });

  final LessonPlan plan;
  final Map<String, dynamic> row;
  final LessonPlansRepository repository;

  @override
  State<_LessonPlanReviewDialog> createState() =>
      _LessonPlanReviewDialogState();
}

class _LessonPlanReviewDialogState extends State<_LessonPlanReviewDialog> {
  final _comment = TextEditingController();
  late final Future<List<Map<String, dynamic>>> _resources;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _resources = widget.repository.fetchPlanResources(widget.plan.id);
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final teacher = widget.row['teacher'] as Map<String, dynamic>?;
    final classInfo = widget.row['school_class'] as Map<String, dynamic>?;
    final teacherName = [
      teacher?['first_name'] as String?,
      teacher?['last_name'] as String?,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    final className = [
      classInfo?['level'] as String?,
      classInfo?['name'] as String?,
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    return AlertDialog(
      title: Text(plan.title ?? plan.theme),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.sizeOf(context).height * .62,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                [
                  if (teacherName.isNotEmpty) teacherName,
                  if (className.isNotEmpty) className,
                  plan.subject,
                  _formatDate(plan.lessonDate),
                ].join(' · '),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Divider(height: 24),
              _detail('Thème', plan.theme),
              _detail('Objectif', plan.objective),
              if (plan.learningObjectives.isNotEmpty) ...[
                Text(
                  'Objectifs d’apprentissage',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                ...plan.learningObjectives.map(
                  (objective) => Padding(
                    padding: const EdgeInsets.only(top: 4, left: 8),
                    child: Text('• $objective'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _detail('Durée', '${plan.durationMinutes ?? 45} minutes'),
              _detail('Matériels / supports', plan.materials),
              _detail('Méthodes', plan.techniques),
              if (plan.lessonPhases.isNotEmpty) ...[
                Text(
                  'Déroulement de la séance',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                ...plan.lessonPhases.map(
                  (phase) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          phase.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        _detail('Enseignant', phase.teacherActivity),
                        _detail('Apprenants', phase.learnerActivity),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                _detail('Introduction', plan.phaseIntroduction),
                _detail('Développement', plan.phaseDevelopment),
                _detail('Clôture', plan.phaseClosure),
              ],
              _detail('Évaluation', plan.assessment),
              _detail('Notes complémentaires', plan.procedure),
              _detail('Observations', plan.observations),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _resources,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'Les ressources liées n’ont pas pu être chargées : ${snapshot.error}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(height: 24),
                      Text(
                        'Ressources liées',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      ...snapshot.data!.map((resource) {
                        final uri = _webResourceUri(
                          resource['file_url'] as String?,
                        );
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.menu_book_outlined),
                          title: Text(
                            resource['title'] as String? ?? 'Ressource',
                          ),
                          trailing: uri == null
                              ? null
                              : IconButton(
                                  tooltip: 'Ouvrir la ressource web',
                                  onPressed: () => _openWebResource(uri),
                                  icon: const Icon(Icons.open_in_new),
                                ),
                        );
                      }),
                    ],
                  );
                },
              ),
              const Divider(height: 24),
              TextField(
                controller: _comment,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Commentaire au besoin',
                  hintText: 'Indispensable pour demander une correction.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => _saveReview('changes_requested'),
          child: const Text('Demander une correction'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : () => _saveReview('approved'),
          icon: _saving
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(_saving ? 'Enregistrement…' : 'Valider la fiche'),
        ),
      ],
    );
  }

  Widget _detail(String label, String? value) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(value),
        ],
      ),
    );
  }

  Future<void> _saveReview(String status) async {
    final comment = _comment.text.trim();
    if (status == 'changes_requested' && comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ajoutez un commentaire pour préciser les corrections.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.reviewPlan(
        id: widget.plan.id,
        status: status,
        comment: comment.isEmpty ? null : comment,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Traitement de la fiche impossible : $error')),
      );
    }
  }

  Future<void> _openWebResource(Uri uri) => openExternalWebLink(context, uri);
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

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/'
    '${date.year}';
