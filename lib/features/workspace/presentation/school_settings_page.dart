import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../workspace/data/school_settings_repository.dart';
import '../../workspace/data/workspace_repository.dart';

class SchoolSettingsPage extends StatefulWidget {
  const SchoolSettingsPage({super.key});

  @override
  State<SchoolSettingsPage> createState() => _SchoolSettingsPageState();
}

class _SchoolSettingsPageState extends State<SchoolSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _repository = const SchoolSettingsRepository();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _directorController = TextEditingController();
  final _dreppnfController = TextEditingController();
  final _dpeppnfController = TextEditingController();
  final _cebController = TextEditingController();
  bool _busy = false;
  String? _schoolId;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _directorController.dispose();
    _dreppnfController.dispose();
    _dpeppnfController.dispose();
    _cebController.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final ws = await WorkspaceRepository().fetchActiveWorkspace();
      if (!mounted) return;
      setState(() {
        _schoolId = ws.schoolId;
        _addressController.text = ws.schoolAddress ?? '';
        _phoneController.text = ws.schoolPhone ?? '';
        _cityController.text = ws.schoolCity ?? '';
        _directorController.text = ws.schoolDirector ?? '';
        _dreppnfController.text = ws.schoolDreppnf ?? '';
        _dpeppnfController.text = ws.schoolDpeppnf ?? '';
        _cebController.text = ws.schoolCeb ?? '';
      });
    } catch (_) {
      // valeurs vides par défaut
    }
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_schoolId == null) return;
    setState(() => _busy = true);
    try {
      await _repository.updateSchoolSettings(
        schoolId: _schoolId!,
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        city: _cityController.text.trim().isEmpty
            ? null
            : _cityController.text.trim(),
        directorName: _directorController.text.trim().isEmpty
            ? null
            : _directorController.text.trim(),
        dreppnf: _dreppnfController.text.trim().isEmpty
            ? null
            : _dreppnfController.text.trim(),
        dpeppnf: _dpeppnfController.text.trim().isEmpty
            ? null
            : _dpeppnfController.text.trim(),
        ceb: _cebController.text.trim().isEmpty
            ? null
            : _cebController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paramètres de l’école enregistrés.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de l’enregistrement : $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres de l’école')),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    const Text('Nom de l’établissement',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      enabled: false,
                      initialValue: '',
                      decoration: const InputDecoration(
                        hintText: 'Nom de l’école (configuré lors de l’installation)',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Adresse',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                        hintText: 'Adresse de l’école',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Téléphone',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        hintText: 'Numéro de téléphone',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Ville',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _cityController,
                      decoration: const InputDecoration(
                        hintText: 'Ville',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Nom du directeur',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _directorController,
                      decoration: const InputDecoration(
                        hintText: 'Nom et prénoms du directeur',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('DREPPNF',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _dreppnfController,
                      decoration: const InputDecoration(
                        hintText: 'Direction Régionale',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('DPEPPNF',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _dpeppnfController,
                      decoration: const InputDecoration(
                        hintText: 'Direction Provinciale',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('CEB',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _cebController,
                      decoration: const InputDecoration(
                        hintText: 'Circonscription d\'Éducation de Base',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    FilledButton.icon(
                      onPressed: _enregistrer,
                      icon: const Icon(Icons.save),
                      label: const Text('Enregistrer'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
