import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/connectivity_service.dart';
import '../../../core/offline/offline_store.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../students/data/students_repository.dart';
import '../../students/data/student.dart';
import '../../dashboard/presentation/dashboard_page.dart';
import '../../students/presentation/students_page.dart';
import '../../auth/data/auth_repository.dart';
import '../../lesson_plans/presentation/lesson_plans_page.dart';
import '../../assessments/presentation/assessments_page.dart';
import '../../attendance/presentation/attendance_page.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/presentation/monthly_attendance_page.dart';
import '../../lesson_plans/presentation/planning_page.dart';
import '../../lesson_plans/presentation/class_journal_page.dart';
import '../../library/presentation/library_page.dart';
import '../../more/presentation/more_page.dart';
import '../../workspace/data/active_workspace.dart';
import '../../workspace/data/workspace_repository.dart';
import '../../../core/widgets/brand_mark.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.child});

  final Widget? child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabPaths = [
    '/',
    '/students',
    '/lesson-plans',
    '/assessments',
    '/more',
  ];

  int _selectedIndex = 0;
  int _studentsRevision = 0;
  int _dashboardRevision = 0;
  int _workspaceRevision = 0;
  Future<ActiveWorkspace>? _activeWorkspaceFuture;
  bool _online = true;
  bool _connectivityKnown = false;
  late final StreamSubscription<bool> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    OfflineStore.instance.refreshStatus();
    if (SupabaseConfig.isConfigured) {
      _activeWorkspaceFuture = WorkspaceRepository().fetchActiveWorkspace();
    }
    _connectivitySubscription = ConnectivityService.instance.onlineChanges
        .listen((online) {
          if (!mounted) return;
          setState(() {
            _online = online;
            _connectivityKnown = true;
          });
          if (online && SupabaseConfig.isConfigured) {
            _syncPending();
          }
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.child == null) return;

    final path = GoRouterState.of(context).uri.path;
    _selectedIndex = switch (path) {
      '/students' => 1,
      '/lesson-plans' || '/library' => 2,
      '/assessments' => 3,
      '/more' || '/settings' => 4,
      _ => 0,
    };
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  static const _titles = [
    'Tableau de bord',
    'Élèves',
    'Fiches',
    'Notes',
    'Plus',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: BrandMark(size: 34),
        ),
        leadingWidth: 56,
        title: _appBarTitle(),
        actions: [
          if (SupabaseConfig.isConfigured)
            IconButton(
              onPressed: () => const AuthRepository().signOut(),
              icon: const Icon(Icons.logout),
              tooltip: 'Se déconnecter',
            ),
        ],
      ),
      body: Column(
        children: [
          ValueListenableBuilder<OfflineSyncStatus>(
            valueListenable: OfflineStore.instance.status,
            builder: (context, syncStatus, _) {
              if ((!_connectivityKnown || _online) &&
                  !syncStatus.hasPendingOperations &&
                  !syncStatus.isSyncing &&
                  syncStatus.lastError == null) {
                return const SizedBox.shrink();
              }
              return _OfflineStatusBanner(
                online: _connectivityKnown ? _online : null,
                status: syncStatus,
                onRetry:
                    _connectivityKnown && _online && SupabaseConfig.isConfigured
                    ? _syncPending
                    : null,
              );
            },
          ),
          Expanded(child: _shellContent),
        ],
      ),
      floatingActionButton: _selectedIndex == 1 && SupabaseConfig.isConfigured
          ? FloatingActionButton(
              onPressed: () => _showAddStudent(context),
              tooltip: 'Ajouter un élève',
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Élèves',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Fiches',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment),
            label: 'Notes',
          ),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Plus'),
        ],
      ),
    );
  }

  Widget get _currentPage {
    switch (_selectedIndex) {
      case 0:
        return DashboardPage(
          key: ValueKey((_dashboardRevision, _workspaceRevision)),
          onOpenStudents: () => _push(const StudentsPage()),
          onRetryWorkspace: () {
            setState(() {
              _activeWorkspaceFuture = WorkspaceRepository()
                  .fetchActiveWorkspace();
              _dashboardRevision++;
            });
          },
          onChangeWorkspace: _openWorkspacePicker,
          onOpenAttendance: () => _openAttendance(AttendanceSession.morning),
          onOpenEveningAttendance: () =>
              _openAttendance(AttendanceSession.evening),
          onOpenMonthlyAttendance: () => _push(const MonthlyAttendancePage()),
          onOpenClassJournal: () => _push(const ClassJournalPage()),
          onOpenLessonPlans: () => _push(const LessonPlansPage()),
          onOpenProgram: () => _push(const PlanningPage()),
          onOpenLibrary: () => _push(const LibraryPage()),
          onOpenAssessments: () => _push(const AssessmentsPage()),
          onOpenReportCards: () => _push(const ReportCardsPage()),
          onOpenStatistics: () => _push(const AveragesPage()),
        );
      case 1:
        return StudentsPage(
          key: ValueKey((_studentsRevision, _workspaceRevision)),
        );
      case 2:
        return LessonPlansPage(key: ValueKey(_workspaceRevision));
      case 3:
        return AssessmentsPage(key: ValueKey(_workspaceRevision));
      case 4:
        return MorePage(key: ValueKey(_workspaceRevision));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget get _shellContent {
    final child = widget.child;
    // The root route supplies a plain dashboard. Use the shell's dashboard
    // instead so its actions can navigate through the app's shared handlers.
    if (child == null || child is DashboardPage) return _currentPage;
    return child;
  }

  Widget _appBarTitle() {
    final workspaceFuture = _activeWorkspaceFuture;
    if (workspaceFuture == null) return Text(_titles[_selectedIndex]);
    return FutureBuilder<ActiveWorkspace>(
      future: workspaceFuture,
      builder: (context, snapshot) {
        final workspace = snapshot.data;
        if (workspace == null) return Text(_titles[_selectedIndex]);
        final subtitle = [
          workspace.className,
          workspace.yearLabel,
        ].where((value) => value.isNotEmpty).join(' · ');
        return Tooltip(
          message: 'Changer la classe active',
          child: InkWell(
            onTap: _openWorkspacePicker,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _titles[_selectedIndex],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).appBarTheme.titleTextStyle,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      const Icon(Icons.expand_more, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openWorkspacePicker() async {
    final current = await _activeWorkspaceFuture;
    if (!mounted || current == null) return;
    final workspaces = WorkspaceRepository().fetchAvailableWorkspaces();
    final selected = await showModalBottomSheet<ActiveWorkspace>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: FutureBuilder<List<ActiveWorkspace>>(
          future: workspaces,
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Text(
                    'Classe et année scolaire',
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
    if (selected == null) return;
    try {
      final workspace = await WorkspaceRepository().selectActiveWorkspace(
        selected.classId,
      );
      if (!mounted) return;
      setState(() {
        _activeWorkspaceFuture = Future.value(workspace);
        _workspaceRevision++;
        _studentsRevision++;
        _dashboardRevision++;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Changement de classe impossible : $error')),
      );
    }
  }

  void _openAttendance(AttendanceSession session) {
    _push(AttendancePage(initialSession: session));
  }

  Future<void> _push(Widget page) => Navigator.push<void>(
    context,
    MaterialPageRoute<void>(builder: (_) => page),
  );

  void _selectTab(int index) {
    if (index < 0 || index >= _tabPaths.length) return;
    if (widget.child != null) {
      context.go(_tabPaths[index]);
    } else {
      setState(() => _selectedIndex = index);
    }
  }

  Future<void> _syncPending() async {
    try {
      await OfflineStore.instance.syncPending(Supabase.instance.client);
    } catch (error) {
      OfflineStore.instance.status.value = OfflineSyncStatus(
        pendingCount: OfflineStore.instance.status.value.pendingCount,
        lastError: error.toString(),
      );
    }
  }

  void _showAddStudent(BuildContext context) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddStudentSheet(),
    ).then((saved) {
      if (saved == true && mounted) {
        setState(() => _studentsRevision++);
      }
    });
  }
}

class _OfflineStatusBanner extends StatelessWidget {
  const _OfflineStatusBanner({
    required this.online,
    required this.status,
    required this.onRetry,
  });

  final bool? online;
  final OfflineSyncStatus status;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = online == false
        ? colors.tertiaryContainer
        : status.lastError != null
        ? colors.errorContainer
        : colors.primaryContainer;
    final foreground = online == false
        ? colors.onTertiaryContainer
        : status.lastError != null
        ? colors.onErrorContainer
        : colors.onPrimaryContainer;
    final title = online == false
        ? 'Hors connexion'
        : online == null
        ? 'Vérification de la connexion'
        : status.isSyncing
        ? 'Synchronisation en cours'
        : status.lastError != null
        ? 'Synchronisation interrompue'
        : 'Modifications en attente';
    final detail = status.lastError != null && online == true
        ? status.lastError!
        : status.pendingCount == 0
        ? 'Les données mises en cache restent consultables.'
        : status.pendingCount == 1
        ? '1 modification enregistrée sur cet appareil'
        : '${status.pendingCount} modifications enregistrées sur cet appareil';

    return Material(
      color: background,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 8, 10),
        child: Row(
          children: [
            Icon(
              online == false
                  ? Icons.cloud_off_outlined
                  : online == null
                  ? Icons.cloud_sync_outlined
                  : status.isSyncing
                  ? Icons.sync_rounded
                  : status.lastError != null
                  ? Icons.error_outline_rounded
                  : Icons.cloud_upload_outlined,
              color: foreground,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
            if (onRetry != null && status.hasPendingOperations)
              IconButton(
                onPressed: status.isSyncing ? null : onRetry,
                tooltip: 'Réessayer la synchronisation',
                color: foreground,
                icon: status.isSyncing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddStudentSheet extends StatefulWidget {
  const _AddStudentSheet();

  @override
  State<_AddStudentSheet> createState() => _AddStudentSheetState();
}

class _AddStudentSheetState extends State<_AddStudentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _registration = TextEditingController();
  final _birthPlace = TextEditingController();
  final _guardianName = TextEditingController();
  final _guardianRelationship = TextEditingController();
  final _guardianPhone = TextEditingController();
  final _admissionClass = TextEditingController();
  final _identityReference = TextEditingController();
  var _gender = StudentGender.boy;
  DateTime? _birthDate;
  DateTime? _enrolledOn = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _registration.dispose();
    _birthPlace.dispose();
    _guardianName.dispose();
    _guardianRelationship.dispose();
    _guardianPhone.dispose();
    _admissionClass.dispose();
    _identityReference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ajouter un élève',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastName,
                decoration: const InputDecoration(labelText: 'Nom'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Champ obligatoire'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _firstName,
                decoration: const InputDecoration(labelText: 'Prénom'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Champ obligatoire'
                    : null,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _registration,
                decoration: const InputDecoration(
                  labelText: 'Matricule (facultatif)',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<StudentGender>(
                initialValue: _gender,
                decoration: const InputDecoration(labelText: 'Sexe'),
                items: const [
                  DropdownMenuItem(
                    value: StudentGender.boy,
                    child: Text('Garçon'),
                  ),
                  DropdownMenuItem(
                    value: StudentGender.girl,
                    child: Text('Fille'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _gender = value);
                },
              ),
              const SizedBox(height: 4),
              ExpansionTile(
                title: const Text('Compléter le registre matricule'),
                subtitle: const Text(
                  'Informations facultatives et contact familial',
                ),
                children: [
                  _dateButton(
                    'Date de naissance',
                    _birthDate,
                    (value) => _birthDate = value,
                  ),
                  TextField(
                    controller: _birthPlace,
                    decoration: const InputDecoration(
                      labelText: 'Lieu de naissance',
                    ),
                  ),
                  TextField(
                    controller: _admissionClass,
                    decoration: const InputDecoration(
                      labelText: 'Classe d’admission',
                    ),
                  ),
                  TextField(
                    controller: _identityReference,
                    decoration: const InputDecoration(
                      labelText: 'Pièce / référence consultée',
                    ),
                  ),
                  _dateButton(
                    'Date d’inscription',
                    _enrolledOn,
                    (value) => _enrolledOn = value,
                  ),
                  TextField(
                    controller: _guardianName,
                    decoration: const InputDecoration(
                      labelText: 'Responsable légal',
                    ),
                  ),
                  TextField(
                    controller: _guardianRelationship,
                    decoration: const InputDecoration(
                      labelText: 'Lien avec l’élève',
                    ),
                  ),
                  TextField(
                    controller: _guardianPhone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact du responsable',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    if (!SupabaseConfig.isConfigured) {
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Configurez Supabase pour enregistrer un élève.',
                            ),
                          ),
                        );
                      }
                      return;
                    }
                    try {
                      setState(() => _saving = true);
                      final synced = await StudentsRepository().createStudent(
                        firstName: _firstName.text.trim(),
                        lastName: _lastName.text.trim(),
                        registration: _registration.text.trim(),
                        gender: _gender,
                        birthDate: _birthDate,
                        birthPlace: _birthPlace.text,
                        admissionClass: _admissionClass.text,
                        identityReference: _identityReference.text,
                        enrolledOn: _enrolledOn,
                        guardianName: _guardianName.text,
                        guardianRelationship: _guardianRelationship.text,
                        guardianPhone: _guardianPhone.text,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              synced
                                  ? 'Élève enregistré et synchronisé.'
                                  : 'Élève enregistré sur cet appareil. '
                                        'Synchronisation en attente.',
                            ),
                          ),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Enregistrement impossible : $error'),
                          ),
                        );
                      }
                      return;
                    }
                    if (context.mounted) Navigator.pop(context, true);
                  },
                  child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateButton(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> setValue,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value == null ? 'Non renseignée' : _dateLabel(value)),
    trailing: IconButton(
      tooltip: 'Choisir une date',
      icon: const Icon(Icons.calendar_today_outlined),
      onPressed: () async {
        final selected = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(1900),
          lastDate: DateTime(2100),
        );
        if (selected != null) setState(() => setValue(selected));
      },
    ),
  );

  String _dateLabel(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}
