import 'package:flutter/material.dart';

import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/curriculum_schedule.dart';
import '../data/curriculum_taxonomy.dart';
import '../data/planning_repository.dart';

class PlanningPage extends StatefulWidget {
  const PlanningPage({super.key});

  @override
  State<PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends State<PlanningPage>
    with SingleTickerProviderStateMixin {
  final _repository = const PlanningRepository();
  late final TabController _tabs;
  late Future<ActiveWorkspace> _workspace;
  late Future<List<Map<String, dynamic>>> _lessons;
  late Future<List<Map<String, dynamic>>> _slots;
  int _selectedDay = DateTime.now().weekday.clamp(1, 5).toInt();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(_handleTabChange);
    _reload();
  }

  void _handleTabChange() {
    if (mounted && !_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.removeListener(_handleTabChange);
    _tabs.dispose();
    super.dispose();
  }

  void _reload() {
    _workspace = Future.sync(WorkspaceRepository().fetchActiveWorkspace);
    _lessons = Future.sync(_repository.fetchProgramLessons);
    _slots = Future.sync(_repository.fetchTimetableSlots);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Programme et emploi du temps'),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () => setState(_reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Programme annuel', icon: Icon(Icons.menu_book_outlined)),
          Tab(text: 'Emploi du temps', icon: Icon(Icons.schedule_outlined)),
        ],
      ),
    ),
    body: TabBarView(
      controller: _tabs,
      children: [_programTab(), _timetableTab()],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _tabs.index == 0
          ? _addLesson
          : () => _addSlot(initialDay: _selectedDay),
      icon: const Icon(Icons.add),
      label: Text(
        _tabs.index == 0 ? 'Ajouter une leçon' : 'Ajouter un créneau',
      ),
    ),
  );

  Widget _programTab() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _lessons,
    builder: (context, snapshot) {
      if (snapshot.hasError) return _error(snapshot.error!);
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final grouped = <int, List<Map<String, dynamic>>>{};
      for (final lesson in snapshot.data!) {
        grouped
            .putIfAbsent(lesson['planned_month'] as int, () => [])
            .add(lesson);
      }
      final orderedMonths = [
        ...academicProgramMonths,
        ...grouped.keys.where((month) => !isAcademicProgramMonth(month)),
      ];
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          _progressSummary(snapshot.data!),
          for (final month in orderedMonths) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(children: [
                Expanded(child: Text(_monthName(month), style: Theme.of(context).textTheme.titleLarge)),
                if (isAcademicProgramMonth(month))
                  IconButton(
                    tooltip: 'Ajouter une leçon en ${_monthName(month)}',
                    onPressed: () => _addLesson(initialMonth: month),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
              ]),
            ),
            if ((grouped[month] ?? const []).isEmpty)
              Card(child: ListTile(
                leading: const Icon(Icons.inbox_outlined),
                title: const Text('Aucune leçon planifiée'),
                subtitle: const Text('Ajoutez les contenus de ce mois pour suivre leur réalisation.'),
                onTap: () => _addLesson(initialMonth: month),
              )),
            for (final lesson in grouped[month] ?? const <Map<String, dynamic>>[])
              _lessonCard(lesson),
          ],
        ],
      );
    },
  );

  Widget _progressSummary(List<Map<String, dynamic>> lessons) {
    if (lessons.isEmpty) return const SizedBox.shrink();

    final completed = lessons
        .where(
          (lesson) =>
              lesson['progress_status'] ==
              ProgramLessonProgress.completed.databaseValue,
        )
        .length;
    final inProgress = lessons
        .where(
          (lesson) =>
              lesson['progress_status'] ==
              ProgramLessonProgress.inProgress.databaseValue,
        )
        .length;
    final total = lessons.length;
    final progressRate = total == 0 ? 0.0 : completed / total;
    final percent = (progressRate * 100).round();

    final byDiscipline = <String, List<Map<String, dynamic>>>{};
    for (final lesson in lessons) {
      final d = (lesson['discipline'] as String? ?? 'Autres').trim();
      byDiscipline.putIfAbsent(d.isEmpty ? 'Autres' : d, () => []).add(lesson);
    }

    final sortedDisciplines = byDiscipline.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFD5E0EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: Color(0xFF175CD3)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Baromètre de couverture des programmes',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: percent >= 70
                        ? Colors.green.withValues(alpha: 0.15)
                        : (percent >= 40
                            ? const Color(0xFF175CD3).withValues(alpha: 0.15)
                            : Colors.orange.withValues(alpha: 0.15)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$percent %',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: percent >= 70
                          ? Colors.green.shade800
                          : (percent >= 40
                              ? const Color(0xFF175CD3)
                              : Colors.orange.shade900),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$completed leçon${completed == 1 ? '' : 's'} achevée${completed == 1 ? '' : 's'} • $inProgress en cours sur $total prévues au programme national',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progressRate,
                minHeight: 8,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: AlwaysStoppedAnimation(
                  percent >= 70 ? Colors.green : const Color(0xFF175CD3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              'Avancement par discipline :',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            const SizedBox(height: 8),
            ...sortedDisciplines.take(4).map((entry) {
              final discName = entry.key;
              final discTotal = entry.value.length;
              final discDone = entry.value
                  .where(
                    (l) =>
                        l['progress_status'] ==
                        ProgramLessonProgress.completed.databaseValue,
                  )
                  .length;
              final discRate = discTotal == 0 ? 0.0 : discDone / discTotal;
              final discPercent = (discRate * 100).round();

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          discName,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Text(
                          '$discDone / $discTotal ($discPercent %)',
                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: discRate,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation(
                          discPercent >= 70 ? Colors.green : const Color(0xFF146B63),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _timetableTab() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _slots,
    builder: (context, slotsSnapshot) {
      if (slotsSnapshot.hasError) return _error(slotsSnapshot.error!);
      if (!slotsSnapshot.hasData) return _timetableLoading();
      return FutureBuilder<ActiveWorkspace>(
        future: _workspace,
        builder: (context, workspaceSnapshot) {
          if (workspaceSnapshot.hasError) {
            return _error(workspaceSnapshot.error!);
          }
          if (!workspaceSnapshot.hasData) return _timetableLoading();
          final slots = slotsSnapshot.data!.map(TimetableSlot.fromMap).toList();
          final grouped = groupTimetableSlotsByDay(slots);
          final daySlots = grouped[_selectedDay] ?? const <TimetableSlot>[];
          return _timetableDayView(workspaceSnapshot.data!, grouped, daySlots);
        },
      );
    },
  );

  Widget _timetableLoading() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
    children: [
      const LinearProgressIndicator(),
      const SizedBox(height: 20),
      Container(
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      const SizedBox(height: 16),
      for (var index = 0; index < 3; index++) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );

  Widget _timetableDayView(
    ActiveWorkspace workspace,
    Map<int, List<TimetableSlot>> grouped,
    List<TimetableSlot> daySlots,
  ) {
    final theme = Theme.of(context);
    final schoolDays = List.generate(5, (index) => index + 1);
    final subtitle = [
      workspace.className,
      workspace.yearLabel,
    ].where((value) => value.isNotEmpty).join(' · ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ActionChip(
            avatar: const Icon(Icons.school_outlined, size: 18),
            label: Text(
              subtitle.isEmpty ? workspace.level : subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: _chooseWorkspace,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                _dayName(_selectedDay),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (DateTime.now().weekday == _selectedDay)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Aujourd’hui',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          daySlots.isEmpty
              ? 'Aucun cours enregistré pour ce jour.'
              : '${daySlots.length} séance${daySlots.length == 1 ? '' : 's'} au programme',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: schoolDays.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final day = schoolDays[index];
              final selected = day == _selectedDay;
              final isToday = DateTime.now().weekday == day;
              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                label: SizedBox(
                  width: 78,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _shortDayName(day),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isToday
                            ? 'Aujourd’hui'
                            : '${grouped[day]?.length ?? 0} séance${grouped[day]?.length == 1 ? '' : 's'}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                selectedColor: theme.colorScheme.primaryContainer,
                onSelected: (_) => setState(() => _selectedDay = day),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (daySlots.isEmpty)
          _EmptyPlanning(
            icon: Icons.event_available_outlined,
            message:
                'Ajoutez les horaires de ${_dayName(_selectedDay).toLowerCase()} '
                'pour ${workspace.className}. Vous pourrez ensuite préparer '
                'les fiches depuis chaque séance.',
            actionLabel: 'Ajouter un créneau',
            onPressed: () => _addSlot(initialDay: _selectedDay),
          )
        else
          for (var index = 0; index < daySlots.length; index++)
            _slotTimelineItem(daySlots[index]),
      ],
    );
  }

  Widget _slotTimelineItem(TimetableSlot slot) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slot.displayStartsAt,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    slot.displayEndsAt,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 17, right: 10),
            child: Icon(
              Icons.circle,
              size: 10,
              color: theme.colorScheme.primary,
            ),
          ),
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slot.subject,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${slot.discipline} · ${slot.disciplinaryField}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (slot.sourceDocument != null)
                            Text(
                              'Source : ${slot.sourceDocument}'
                              '${slot.sourcePage == null ? '' : ' · p. ${slot.sourcePage}'}',
                              style: theme.textTheme.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Actions sur le créneau',
                      onSelected: (action) {
                        if (action == 'edit') {
                          _addSlot(
                            existing: {
                              'id': slot.id,
                              'day_of_week': slot.dayOfWeek,
                              'starts_at': slot.startsAt,
                              'ends_at': slot.endsAt,
                              'disciplinary_field': slot.disciplinaryField,
                              'discipline': slot.discipline,
                              'subject': slot.subject,
                              'source_document': slot.sourceDocument,
                              'source_page': slot.sourcePage,
                            },
                          );
                        }
                        if (action == 'delete') {
                          _deleteSlot({
                            'id': slot.id,
                            'day_of_week': slot.dayOfWeek,
                            'starts_at': slot.displayStartsAt,
                          });
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Supprimer'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseWorkspace() async {
    try {
      final current = await _workspace;
      if (!mounted) return;
      final selection = await showModalBottomSheet<ActiveWorkspace>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: FutureBuilder<List<ActiveWorkspace>>(
            future: WorkspaceRepository().fetchAvailableWorkspaces(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Impossible de charger vos classes : ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 180,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: Text(
                      'Choisir une classe',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  for (final workspace in snapshot.data!)
                    ListTile(
                      leading: Icon(
                        workspace.classId == current.classId
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      title: Text(
                        '${workspace.className} · ${workspace.yearLabel}',
                      ),
                      subtitle: Text(workspace.schoolName),
                      onTap: () => Navigator.pop(sheetContext, workspace),
                    ),
                ],
              );
            },
          ),
        ),
      );
      if (selection == null || selection.classId == current.classId) return;
      await WorkspaceRepository().selectActiveWorkspace(
        selection.classId,
      );
      if (!mounted) return;
      setState(() {
        _selectedDay = DateTime.now().weekday.clamp(1, 5).toInt();
        _reload();
      });
    } catch (error) {
      _showError('Changement de classe impossible : $error');
    }
  }

  Widget _lessonCard(Map<String, dynamic> lesson) => Card(
    child: ListTile(
      leading: CircleAvatar(child: Text('${lesson['sequence']}')),
      title: Text(lesson['title'] as String),
      subtitle: Text(
        '${lesson['disciplinary_field']} · ${lesson['discipline']} · '
        '${lesson['subject']}\nThème : ${lesson['theme']}'
        '\nProgression : ${ProgramLessonProgress.fromDatabase(lesson['progress_status'] as String).label}'
        '${lesson['progress_completed_on'] == null ? '' : ' · réalisée le ${_formatProgressDate(lesson['progress_completed_on'] as String)}'}'
        '${lesson['source_page'] == null ? '' : '\nSource : ${lesson['source_document'] ?? 'document'} p. ${lesson['source_page']}'}',
      ),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (action) {
          if (action == 'edit') _addLesson(existing: lesson);
          if (action == 'delete') _deleteLesson(lesson);
          if (action.startsWith('progress:')) {
            final value = action.substring('progress:'.length);
            final progress = ProgramLessonProgress.values.firstWhere(
              (status) => status.databaseValue == value,
            );
            _updateProgress(lesson, progress);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
            enabled: false,
            child: Text('Progression après le cours'),
          ),
          for (final status in ProgramLessonProgress.values)
            PopupMenuItem(
              value: 'progress:${status.databaseValue}',
              child: Text(status.label),
            ),
          const PopupMenuDivider(),
          const PopupMenuItem(value: 'edit', child: Text('Modifier')),
          const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
        ],
      ),
    ),
  );

  String _formatProgressDate(String value) {
    final date = DateTime.parse(value);
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _updateProgress(
    Map<String, dynamic> lesson,
    ProgramLessonProgress progress,
  ) async {
    try {
      await _repository.updateProgramLessonProgress(
        id: lesson['id'] as String,
        progress: progress,
      );
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Progression mise à jour : ${progress.label}.')),
      );
    } catch (error) {
      _showError('Mise à jour de la progression impossible : $error');
    }
  }

  Widget _error(Object error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40),
          const SizedBox(height: 12),
          Text(
            'Impossible de charger le programme ou l’emploi du temps.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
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

  Future<void> _addLesson({Map<String, dynamic>? existing, int? initialMonth}) async {
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProgramLessonForm(existing: existing, initialMonth: initialMonth),
    );
    if (values == null) return;
    try {
      await _repository.saveProgramLesson(
        id: existing?['id'] as String?,
        field: values['field'] as String,
        discipline: values['discipline'] as String,
        subject: values['subject'] as String,
        theme: values['theme'] as String,
        title: values['title'] as String,
        month: values['month'] as int,
        sequence: values['sequence'] as int,
        sourceDocument: values['source_document'] as String,
        sourcePage: values['source_page'] as String,
      );
      if (mounted) setState(_reload);
    } catch (error) {
      _showError('Enregistrement impossible : $error');
    }
  }

  Future<void> _addSlot({
    Map<String, dynamic>? existing,
    int? initialDay,
  }) async {
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) =>
          _TimetableSlotForm(existing: existing, initialDay: initialDay),
    );
    if (values == null) return;
    try {
      await _repository.saveTimetableSlot(
        id: existing?['id'] as String?,
        dayOfWeek: values['day'] as int,
        startsAt: values['starts_at'] as String,
        endsAt: values['ends_at'] as String,
        field: values['field'] as String,
        discipline: values['discipline'] as String,
        subject: values['subject'] as String,
        sourceDocument: values['source_document'] as String,
        sourcePage: values['source_page'] as String,
      );
      if (mounted) setState(_reload);
    } catch (error) {
      _showError('Enregistrement impossible : $error');
    }
  }

  Future<void> _deleteLesson(Map<String, dynamic> lesson) async {
    if (!await _confirmDelete(lesson['title'] as String)) return;
    try {
      await _repository.deleteProgramLesson(lesson['id'] as String);
      if (mounted) setState(_reload);
    } catch (error) {
      _showError('Suppression impossible : $error');
    }
  }

  Future<void> _deleteSlot(Map<String, dynamic> slot) async {
    if (!await _confirmDelete(
      '${_dayName(slot['day_of_week'] as int)} ${slot['starts_at']}',
    )) {
      return;
    }
    try {
      await _repository.deleteTimetableSlot(slot['id'] as String);
      if (mounted) setState(_reload);
    } catch (error) {
      _showError('Suppression impossible : $error');
    }
  }

  Future<bool> _confirmDelete(String label) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: Text('Supprimer « $label » ?'),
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
      ) ??
      false;

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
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
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ][day - 1];

  String _shortDayName(int day) => const [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ][day - 1];
}

class _ProgramLessonForm extends StatefulWidget {
  const _ProgramLessonForm({this.existing, this.initialMonth});

  final Map<String, dynamic>? existing;
  final int? initialMonth;

  @override
  State<_ProgramLessonForm> createState() => _ProgramLessonFormState();
}

class _ProgramLessonFormState extends State<_ProgramLessonForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _theme;
  late final TextEditingController _title;
  late final TextEditingController _sequence;
  late final TextEditingController _source;
  late final TextEditingController _page;
  String? _field;
  String? _discipline;
  String? _subject;
  late int _month;

  @override
  void initState() {
    super.initState();
    final row = widget.existing;
    _theme = TextEditingController(text: row?['theme'] as String? ?? '');
    _title = TextEditingController(text: row?['title'] as String? ?? '');
    _sequence = TextEditingController(text: '${row?['sequence'] as int? ?? 1}');
    _source = TextEditingController(
      text: row?['source_document'] as String? ?? '',
    );
    _page = TextEditingController(text: row?['source_page']?.toString() ?? '');
    _field = row?['disciplinary_field'] as String?;
    _discipline = row?['discipline'] as String?;
    _subject = row?['subject'] as String?;
    final currentMonth = DateTime.now().month;
    final savedMonth = row?['planned_month'] as int?;
    _month = widget.initialMonth ??
        (savedMonth != null && isAcademicProgramMonth(savedMonth)
            ? savedMonth
            : isAcademicProgramMonth(currentMonth) ? currentMonth : 10);
  }

  @override
  void dispose() {
    _theme.dispose();
    _title.dispose();
    _sequence.dispose();
    _source.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null ? 'Ajouter une leçon' : 'Modifier la leçon',
    ),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _fieldDropdown(
                label: 'Champ disciplinaire',
                value: _field,
                options: CurriculumTaxonomy.fields.keys.toList(),
                onChanged: (value) => setState(() {
                  _field = value;
                  _discipline = null;
                  _subject = null;
                }),
              ),
              _fieldDropdown(
                label: 'Discipline',
                value: _discipline,
                options: [...?CurriculumTaxonomy.fields[_field]?.keys],
                onChanged: (value) => setState(() {
                  _discipline = value;
                  _subject = null;
                }),
              ),
              _fieldDropdown(
                label: 'Matière',
                value: _subject,
                options: [...?CurriculumTaxonomy.fields[_field]?[_discipline]],
                onChanged: (value) => setState(() => _subject = value),
              ),
              DropdownButtonFormField<int>(
                initialValue: _month,
                decoration: const InputDecoration(labelText: 'Mois prévu'),
                items: [
                  for (final month in [
                    ...academicProgramMonths,
                  ])
                    DropdownMenuItem(
                      value: month,
                      child: Text(_monthName(month)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _month = value);
                },
              ),
              TextFormField(
                controller: _theme,
                decoration: const InputDecoration(labelText: 'Thème'),
                validator: _required,
              ),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Titre de la leçon',
                ),
                validator: _required,
              ),
              TextFormField(
                controller: _sequence,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Ordre dans le mois',
                ),
                validator: (value) => int.tryParse(value ?? '') == null
                    ? 'Saisissez un numéro'
                    : null,
              ),
              _sourceFields(_source, _page),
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
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );

  Widget _fieldDropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    initialValue: options.contains(value) ? value : null,
    decoration: InputDecoration(labelText: label),
    items: options
        .map((item) => DropdownMenuItem(value: item, child: Text(item)))
        .toList(),
    onChanged: onChanged,
    validator: (value) => value == null ? 'Choisissez $label' : null,
  );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'field': _field,
      'discipline': _discipline,
      'subject': _subject,
      'theme': _theme.text.trim(),
      'title': _title.text.trim(),
      'month': _month,
      'sequence': int.parse(_sequence.text),
      'source_document': _source.text.trim(),
      'source_page': _page.text.trim(),
    });
  }

  String _monthName(int month) => const [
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
  ][month - 1];
}

class _TimetableSlotForm extends StatefulWidget {
  const _TimetableSlotForm({this.existing, this.initialDay});

  final Map<String, dynamic>? existing;
  final int? initialDay;

  @override
  State<_TimetableSlotForm> createState() => _TimetableSlotFormState();
}

class _TimetableSlotFormState extends State<_TimetableSlotForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _start;
  late final TextEditingController _end;
  late final TextEditingController _source;
  late final TextEditingController _page;
  String? _field;
  String? _discipline;
  String? _subject;
  late int _day;
  late String _period;

  @override
  void initState() {
    super.initState();
    final row = widget.existing;
    _start = TextEditingController(text: _timeOnly(row?['starts_at'] as String? ?? ''));
    _end = TextEditingController(text: _timeOnly(row?['ends_at'] as String? ?? ''));
    _source = TextEditingController(
      text: row?['source_document'] as String? ?? '',
    );
    _page = TextEditingController(text: row?['source_page']?.toString() ?? '');
    _field = row?['disciplinary_field'] as String?;
    _discipline = row?['discipline'] as String?;
    _subject = row?['subject'] as String?;
    _period = (row?['starts_at'] as String? ?? '07:30').compareTo('12:00') < 0
        ? 'morning'
        : 'evening';
    _day =
        row?['day_of_week'] as int? ??
        widget.initialDay ??
        DateTime.now().weekday.clamp(1, 5).toInt();
    _day = _day.clamp(1, 5).toInt();
    if (_start.text.isEmpty) _start.text = _period == 'morning' ? '07:30' : '15:00';
    if (_end.text.isEmpty) _end.text = _period == 'morning' ? '08:15' : '15:45';
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _source.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null ? 'Ajouter un créneau' : 'Modifier le créneau',
    ),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _day,
                decoration: const InputDecoration(labelText: 'Jour'),
                items: List.generate(
                  5,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text(_dayName(index + 1)),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) setState(() => _day = value);
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: _period,
                decoration: const InputDecoration(labelText: 'Période'),
                items: const [
                  DropdownMenuItem(value: 'morning', child: Text('Matin · 07:30–12:00')),
                  DropdownMenuItem(value: 'evening', child: Text('Soir · 15:00–17:00')),
                ],
                onChanged: (value) => setState(() {
                  _period = value ?? 'morning';
                  _start.text = _period == 'morning' ? '07:30' : '15:00';
                  _end.text = _period == 'morning' ? '08:15' : '15:45';
                }),
              ),
              TextFormField(
                controller: _start,
                decoration: InputDecoration(
                  labelText: 'Début (HH:MM)',
                  hintText: _period == 'morning' ? '07:30' : '15:00',
                ),
                validator: _timeValidator,
              ),
              TextFormField(
                controller: _end,
                decoration: InputDecoration(
                  labelText: 'Fin (HH:MM)',
                  hintText: _period == 'morning' ? '08:15' : '15:45',
                ),
                validator: _timeValidator,
              ),
              _fieldDropdown(
                label: 'Champ disciplinaire',
                value: _field,
                options: CurriculumTaxonomy.fields.keys.toList(),
                onChanged: (value) => setState(() {
                  _field = value;
                  _discipline = null;
                  _subject = null;
                }),
              ),
              _fieldDropdown(
                label: 'Discipline',
                value: _discipline,
                options: [...?CurriculumTaxonomy.fields[_field]?.keys],
                onChanged: (value) => setState(() {
                  _discipline = value;
                  _subject = null;
                }),
              ),
              _fieldDropdown(
                label: 'Matière',
                value: _subject,
                options: [...?CurriculumTaxonomy.fields[_field]?[_discipline]],
                onChanged: (value) => setState(() => _subject = value),
              ),
              _sourceFields(_source, _page),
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
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );

  Widget _fieldDropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    initialValue: options.contains(value) ? value : null,
    decoration: InputDecoration(labelText: label),
    items: options
        .map((item) => DropdownMenuItem(value: item, child: Text(item)))
        .toList(),
    onChanged: onChanged,
    validator: (value) => value == null ? 'Choisissez $label' : null,
  );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final start = _minuteOfDay(_start.text);
    final end = _minuteOfDay(_end.text);
    final inPeriod = _period == 'morning'
        ? start >= 450 && end <= 720
        : start >= 900 && end <= 1020;
    if (start >= end || !inPeriod) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vérifiez les heures : matin 07:30–12:00 ou soir 15:00–17:00.'),
        ),
      );
      return;
    }
    Navigator.pop(context, {
      'day': _day,
      'starts_at': _start.text.trim(),
      'ends_at': _end.text.trim(),
      'field': _field,
      'discipline': _discipline,
      'subject': _subject,
      'source_document': _source.text.trim(),
      'source_page': _page.text.trim(),
    });
  }

  String? _timeValidator(String? value) =>
      value != null && RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value)
      ? null
      : 'Saisissez une heure au format HH:MM';

  int _minuteOfDay(String value) {
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  String _timeOnly(String value) => value.length >= 5 ? value.substring(0, 5) : value;

  String _dayName(int day) => const [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
  ][day - 1];
}

Widget _sourceFields(
  TextEditingController source,
  TextEditingController page,
) => Column(
  children: [
    TextFormField(
      controller: source,
      decoration: const InputDecoration(
        labelText: 'Document source (facultatif)',
      ),
    ),
    TextFormField(
      controller: page,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(labelText: 'Page source (facultatif)'),
      validator: (value) =>
          value == null || value.trim().isEmpty || int.tryParse(value) != null
          ? null
          : 'Saisissez un numéro de page',
    ),
  ],
);

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Champ obligatoire' : null;

class _EmptyPlanning extends StatelessWidget {
  const _EmptyPlanning({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onPressed,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onPressed != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}
