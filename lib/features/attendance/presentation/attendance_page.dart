import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../data/attendance_repository.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({
    this.initialSession = AttendanceSession.morning,
    super.key,
  });

  final AttendanceSession initialSession;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final _repository = const AttendanceRepository();
  late Future<Map<String, AttendanceEntry>> _attendanceFuture;
  Map<String, AttendanceEntry> _status = {};
  late AttendanceSession _session = widget.initialSession;
  bool _saving = false;
  final Map<String, TextEditingController> _justificationControllers = {};

  @override
  void initState() {
    super.initState();
    _attendanceFuture = _repository.fetchAttendanceByNames(
      date: DateTime.now(),
      session: _session,
    );
  }

  @override
  void dispose() {
    for (final controller in _justificationControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _ensureJustificationController(String name, String? justification) {
    if (_justificationControllers.containsKey(name)) return;
    _justificationControllers[name] = TextEditingController(
      text: justification ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Appel du ${_session.label.toLowerCase()}'),
        actions: [
          if (_status.isNotEmpty)
            IconButton(
              tooltip: 'Marquer tous présents',
              icon: const Icon(Icons.done_all),
              onPressed: _markAllPresent,
            ),
        ],
      ),
      body: FutureBuilder<Map<String, AttendanceEntry>>(
        future: _attendanceFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Impossible de charger les présences : ${snapshot.error}',
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_status.isEmpty && snapshot.data!.isNotEmpty) {
            _status = Map.of(snapshot.data!);
          }
          if (snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Aucun élève dans cette classe.\nAjoutez d’abord des élèves.',
              ),
            );
          }
          return _buildAttendance(context);
        },
      ),
    );
  }

  Widget _buildAttendance(BuildContext context) {
    final present = _status.values
        .where((value) => value.status == AttendanceStatus.present)
        .length;
    final absent = _status.values
        .where((value) => value.status == AttendanceStatus.absent)
        .length;
    final late = _status.values
        .where((value) => value.status == AttendanceStatus.late)
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text(_formattedToday()),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<AttendanceSession>(
                segments: const [
                  ButtonSegment(
                    value: AttendanceSession.morning,
                    icon: Icon(Icons.wb_sunny_outlined),
                    label: Text('Matin'),
                  ),
                  ButtonSegment(
                    value: AttendanceSession.evening,
                    icon: Icon(Icons.nights_stay_outlined),
                    label: Text('Soir'),
                  ),
                ],
                selected: {_session},
                onSelectionChanged: (selection) {
                  final session = selection.first;
                  setState(() {
                    _session = session;
                    _status = {};
                    _attendanceFuture = _repository.fetchAttendanceByNames(
                      date: DateTime.now(),
                      session: session,
                    );
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Counter(
                    label: 'Présents',
                    value: present,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 8),
                  _Counter(label: 'Absents', value: absent, color: Colors.red),
                  const SizedBox(width: 8),
                  _Counter(label: 'Retards', value: late, color: Colors.orange),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _markAllPresent,
                  icon: const Icon(Icons.done_all),
                  label: const Text('Marquer tous présents'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _status.length,
              itemBuilder: (_, index) {
                final name = _status.keys.elementAt(index);
                final entry = _status[name]!;
                final status = entry.status;
                _ensureJustificationController(name, entry.justification);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    children: [
                      ListTile(
                        onTap: () {
                          setState(() {
                            _status[name] = AttendanceEntry(
                              status: status == AttendanceStatus.present
                                  ? AttendanceStatus.absent
                                  : AttendanceStatus.present,
                              justification: entry.justification,
                            );
                          });
                        },
                        leading: Icon(
                          status == AttendanceStatus.present
                              ? Icons.check_circle_outline
                              : status == AttendanceStatus.absent
                                  ? Icons.cancel_outlined
                                  : Icons.schedule,
                          color: _colorFor(status),
                        ),
                        title: Text(name),
                        subtitle: Text(
                          'Toucher pour basculer Présent / Absent',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        trailing: DropdownButton<AttendanceStatus>(
                          value: status,
                          underline: const SizedBox.shrink(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _status[name] = AttendanceEntry(
                                  status: value,
                                  justification: entry.justification,
                                );
                              });
                            }
                          },
                          items: const [
                            DropdownMenuItem(
                              value: AttendanceStatus.present,
                              child: Text('Présent'),
                            ),
                            DropdownMenuItem(
                              value: AttendanceStatus.absent,
                              child: Text('Absent'),
                            ),
                            DropdownMenuItem(
                              value: AttendanceStatus.late,
                              child: Text('Retard'),
                            ),
                            DropdownMenuItem(
                              value: AttendanceStatus.excused,
                              child: Text('Excusé(e)'),
                            ),
                          ],
                        ),
                      ),
                      if (status != AttendanceStatus.present)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _justificationControllers[name],
                            decoration: const InputDecoration(
                              labelText: 'Justification',
                              hintText: 'Motif de l’absence ou du retard',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (value) {
                              setState(() {
                                _status[name] = AttendanceEntry(
                                  status: status,
                                  justification: value.isEmpty
                                      ? null
                                      : value.trim(),
                                );
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _saving ? 'Enregistrement...' : 'Enregistrer les présences',
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _markAllPresent() {
    setState(() {
      for (final name in _status.keys) {
        _status[name] = const AttendanceEntry(
          status: AttendanceStatus.present,
          justification: null,
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tous les élèves ont été marqués présents.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _formattedToday() {
    final date = DateTime.now();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _save() async {
    if (!SupabaseConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connectez Supabase pour enregistrer.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final justifications = <String, String?>{};
      for (final entry in _status.entries) {
        final controller = _justificationControllers[entry.key];
        justifications[entry.key] =
            controller != null && controller.text.trim().isNotEmpty
                ? controller.text.trim()
                : null;
      }
      final synced = await _repository.saveAttendanceByNames(
        date: DateTime.now(),
        session: _session,
        statuses: _status.map((key, value) => MapEntry(key, value.status)),
        justifications: justifications,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              synced
                  ? 'Appel du ${_session.label.toLowerCase()} enregistré et synchronisé.'
                  : 'Appel du ${_session.label.toLowerCase()} enregistré sur cet appareil. '
                        'Synchronisation en attente.',
            ),
          ),
        );
      }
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

  Color _colorFor(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return Colors.green;
      case AttendanceStatus.absent:
        return Colors.red;
      case AttendanceStatus.late:
        return Colors.orange;
      case AttendanceStatus.excused:
        return Colors.blue;
    }
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        color: color.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
