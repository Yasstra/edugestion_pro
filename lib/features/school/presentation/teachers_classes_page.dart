import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/school_admin_repository.dart';

class TeachersClassesPage extends StatefulWidget {
  const TeachersClassesPage({super.key});

  @override
  State<TeachersClassesPage> createState() => _TeachersClassesPageState();
}

class _TeachersClassesPageState extends State<TeachersClassesPage> {
  final _repository = SchoolAdminRepository();
  late Future<_Data> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Data> _load() async {
    final staff = await _repository.fetchStaff();
    final classes = await _repository.fetchClasses();
    final invitations = await _repository.fetchInvitations();
    return _Data(staff, classes, invitations);
  }

  void _reload() => setState(() => _future = _load());

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _invite() async {
    try {
      final code = await _repository.createInvitation();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Code d\u2019invitation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(
                code,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Valable 7 jours, 10 utilisations. Transmettez-le a l\u2019enseignant : il le saisit apres sa connexion.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              child: const Text('Copier'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
      _reload();
    } on Exception catch (error) {
      _message('Creation du code impossible : $error');
    }
  }

  Future<void> _createClass() async {
    final nameController = TextEditingController();
    final levelController = TextEditingController(text: 'CM2');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle classe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nom (ex. CM2 A)'),
            ),
            TextField(
              controller: levelController,
              decoration: const InputDecoration(labelText: 'Niveau'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Creer'),
          ),
        ],
      ),
    );
    final name = nameController.text.trim();
    final level = levelController.text.trim();
    nameController.dispose();
    levelController.dispose();
    if (ok != true || name.isEmpty || level.isEmpty) return;
    try {
      await _repository.createClass(name: name, level: level);
      _reload();
    } on Exception catch (error) {
      _message('Creation impossible : $error');
    }
  }

  Future<void> _assign(String classId, String? teacherId) async {
    try {
      await _repository.assignTeacher(classId, teacherId);
      _reload();
    } on Exception catch (error) {
      _message('Affectation impossible : $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enseignants et classes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createClass,
        icon: const Icon(Icons.add),
        label: const Text('Classe'),
      ),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Chargement impossible : ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Text('Classes', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (data.classes.isEmpty) const Text('Aucune classe pour cette annee.'),
              for (final item in data.classes)
                Card(
                  child: ListTile(
                    title: Text('${item.name} (${item.level})'),
                    subtitle: DropdownButtonFormField<String?>(
                      initialValue: data.staff.any((s) => s.id == item.teacherId)
                          ? item.teacherId
                          : null,
                      decoration: const InputDecoration(labelText: 'Enseignant'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Non assigne'),
                        ),
                        for (final member in data.staff)
                          DropdownMenuItem<String?>(
                            value: member.id,
                            child: Text(member.name),
                          ),
                      ],
                      onChanged: (value) => _assign(item.id, value),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Personnel de l\u2019ecole',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _invite,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Inviter'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final member in data.staff)
                ListTile(
                  leading: Icon(
                    member.isAdmin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.person_outline,
                  ),
                  title: Text(member.name),
                  subtitle: Text(member.isAdmin ? 'Direction' : 'Enseignant'),
                ),
              const SizedBox(height: 20),
              Text(
                'Codes d\u2019invitation',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final invitation in data.invitations)
                ListTile(
                  title: Text(invitation.code),
                  subtitle: Text(
                    invitation.isActive
                        ? '${invitation.uses}/${invitation.maxUses} utilisations'
                        : 'Inactif',
                  ),
                  trailing: invitation.isActive
                      ? TextButton(
                          onPressed: () async {
                            await _repository.revokeInvitation(invitation.code);
                            _reload();
                          },
                          child: const Text('Revoquer'),
                        )
                      : null,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Data {
  const _Data(this.staff, this.classes, this.invitations);

  final List<StaffMember> staff;
  final List<SchoolClassSummary> classes;
  final List<InvitationSummary> invitations;
}
