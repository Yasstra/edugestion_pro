import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../../core/utils/whatsapp_messaging.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/student.dart';
import '../data/student_documents_service.dart';
import '../data/students_repository.dart';
import 'student_documents_page.dart';
import '../../assessments/presentation/class_statistics_page.dart';

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final _searchController = TextEditingController();
  final _repository = StudentsRepository();
  String _filter = 'Tous';
  late Future<List<Student>> _studentsFuture;

  @override
  void initState() {
    super.initState();
    _studentsFuture = _loadStudents();
  }

  Future<List<Student>> _loadStudents() async {
    return _repository.fetchStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Student>>(
      future: _studentsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Impossible de charger les élèves : ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final query = _searchController.text.toLowerCase();
        final filtered =
            snapshot.data!.where((student) {
              final matchesQuery = student.fullName.toLowerCase().contains(
                query,
              );
              final matchesFilter =
                  _filter == 'Tous' || student.genderLabel == _filter;
              return matchesQuery && matchesFilter;
            }).toList()..sort(
              (a, b) =>
                  a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
            );

        if (snapshot.data!.isEmpty) {
          if (!SupabaseConfig.isConfigured) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.settings_suggest_outlined,
                      size: 44,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Ajout des élèves indisponible',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Configurez SUPABASE_URL et SUPABASE_PUBLISHABLE_KEY, '
                      'puis relancez l’application pour gérer les élèves.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucun élève dans cette classe.\nUtilisez le bouton + pour ajouter le premier élève.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un élève...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: ['Tous', 'Garçon', 'Fille'].map((filter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                  );
                }                ).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _genererDocumentsClasse('cartes'),
                      icon: const Icon(Icons.badge),
                      label: const Text('Cartes de la classe'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _genererDocumentsClasse('certificats'),
                      icon: const Icon(Icons.description),
                      label: const Text('Certificats de la classe'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ClassStatisticsPage(),
                        ),
                      ),
                      icon: const Icon(Icons.bar_chart),
                      label: const Text('Statistiques'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final student = filtered[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(student.fullName.substring(0, 1)),
                      ),
                      title: Text(student.fullName),
                      subtitle: Text('Matricule : ${student.registration}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) =>
                            _handleStudentAction(context, student, action),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Modifier')),
                          PopupMenuItem(value: 'documents', child: Text('Documents (carte, certificat)')),
                          PopupMenuItem(value: 'whatsapp', child: Text('Informer le responsable par WhatsApp')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Supprimer'),
                          ),
                        ],
                        child: Chip(
                          label: Text(student.genderLabel),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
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

  Future<void> _handleStudentAction(
    BuildContext context,
    Student student,
    String action,
  ) async {
    if (action == 'whatsapp') {
      await composeStudentWhatsAppMessage(
        context: context,
        studentName: student.fullName,
        guardianPhone: student.guardianPhone,
      );
      return;
    }
    if (action == 'documents') {
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StudentDocumentsPage(student: student),
        ),
      );
      return;
    }
    if (action == 'edit') {
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) =>
            _StudentEditSheet(repository: _repository, student: student),
      );
      if (saved == true && mounted) {
        setState(() => _studentsFuture = _loadStudents());
      }
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cet élève ?'),
        content: Text(
          '${student.fullName} ne sera plus affiché dans la classe.',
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
      final synced = await _repository.deleteStudent(student.id);
      if (mounted) {
        setState(() => _studentsFuture = _loadStudents());
        if (!synced) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Suppression enregistrée sur cet appareil. Synchronisation en attente.',
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    }
  }

  Future<void> _genererDocumentsClasse(String type) async {
    final eleves = await _studentsFuture;
    if (!mounted) return;
    final service = const StudentDocumentsService();
    final messenger = ScaffoldMessenger.of(context);
    String ecole = '';
    String adresse = '';
    String telephone = '';
    String ville = '';
    String directeur = '';
    try {
      final ws = await WorkspaceRepository().fetchActiveWorkspace();
      ecole = ws.schoolName;
      adresse = ws.schoolAddress ?? '';
      telephone = ws.schoolPhone ?? '';
      ville = ws.schoolCity ?? '';
      directeur = ws.schoolDirector ?? '';
    } catch (_) {
      // valeurs vides par défaut
    }
    try {
      final pdf = type == 'cartes'
          ? await service.genererCartes(
              eleves: eleves,
              nomEcole: ecole,
              adresse: adresse,
              tel: telephone,
            )
          : await service.genererCertificats(
              eleves: eleves,
              nomEcole: ecole,
              ville: ville,
              directeur: directeur,
            );
      await service.imprimer(
        document: pdf,
        title: type == 'cartes' ? 'Cartes de la classe' : 'Certificats de la classe',
      );
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Erreur : $error')),
        );
      }
    }
  }
}

class _StudentEditSheet extends StatefulWidget {
  const _StudentEditSheet({required this.repository, required this.student});

  final StudentsRepository repository;
  final Student student;

  @override
  State<_StudentEditSheet> createState() => _StudentEditSheetState();
}

class _StudentEditSheetState extends State<_StudentEditSheet> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _registration;
  late final TextEditingController _birthPlace;
  late final TextEditingController _admissionClass;
  late final TextEditingController _identityReference;
  late final TextEditingController _guardianName;
  late final TextEditingController _guardianRelationship;
  late final TextEditingController _guardianPhone;
  late final TextEditingController _exitDestination;
  DateTime? _birthDate;
  DateTime? _enrolledOn;
  DateTime? _exitOn;
  late StudentGender _gender;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _firstName = TextEditingController(text: widget.student.firstName);
    _lastName = TextEditingController(text: widget.student.lastName);
    _registration = TextEditingController(text: widget.student.registration);
    _birthPlace = TextEditingController(text: widget.student.birthPlace);
    _admissionClass = TextEditingController(text: widget.student.admissionClass);
    _identityReference = TextEditingController(text: widget.student.identityReference);
    _guardianName = TextEditingController(text: widget.student.guardianName);
    _guardianRelationship = TextEditingController(text: widget.student.guardianRelationship);
    _guardianPhone = TextEditingController(text: widget.student.guardianPhone);
    _exitDestination = TextEditingController(text: widget.student.exitDestination);
    _birthDate = widget.student.birthDate;
    _enrolledOn = widget.student.enrolledOn;
    _exitOn = widget.student.exitOn;
    _gender = widget.student.gender;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _registration.dispose();
    _birthPlace.dispose();
    _admissionClass.dispose();
    _identityReference.dispose();
    _guardianName.dispose();
    _guardianRelationship.dispose();
    _guardianPhone.dispose();
    _exitDestination.dispose();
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Modifier l’élève',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _lastName,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _firstName,
              decoration: const InputDecoration(labelText: 'Prénom'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _registration,
              decoration: const InputDecoration(labelText: 'Matricule'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<StudentGender>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Genre'),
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
              title: const Text('Registre matricule et contact familial'),
              subtitle: const Text('Pièce consultée, admission et coordonnées'),
              children: [
                _dateButton('Date de naissance', _birthDate, (value) => _birthDate = value),
                TextField(controller: _birthPlace, decoration: const InputDecoration(labelText: 'Lieu de naissance')),
                TextField(controller: _admissionClass, decoration: const InputDecoration(labelText: 'Classe d’admission')),
                TextField(controller: _identityReference, decoration: const InputDecoration(labelText: 'Pièce / référence consultée')),
                _dateButton('Date d’inscription', _enrolledOn, (value) => _enrolledOn = value),
                TextField(controller: _guardianName, decoration: const InputDecoration(labelText: 'Responsable légal')),
                TextField(controller: _guardianRelationship, decoration: const InputDecoration(labelText: 'Lien avec l’élève')),
                TextField(controller: _guardianPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Contact du responsable')),
                _dateButton('Date de départ (si applicable)', _exitOn, (value) => _exitOn = value),
                TextField(controller: _exitDestination, decoration: const InputDecoration(labelText: 'Destination / école de transfert')),
                const SizedBox(height: 8),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Enregistrement...' : 'Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_lastName.text.trim().isEmpty || _firstName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom et le prénom sont obligatoires.')),
      );
      return;
    }
    if (_enrolledOn != null && _exitOn != null && _exitOn!.isBefore(_enrolledOn!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La date de départ doit suivre la date d’inscription.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final synced = await widget.repository.updateStudent(
        id: widget.student.id,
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
        exitOn: _exitOn,
        exitDestination: _exitDestination.text,
      );
      if (mounted) {
        if (!synced) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Modification enregistrée sur cet appareil. Synchronisation en attente.',
              ),
            ),
          );
        }
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Modification impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dateButton(String label, DateTime? value, ValueChanged<DateTime?> setValue) =>
      ListTile(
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
}

String _dateLabel(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
