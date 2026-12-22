import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/student.dart';
import '../data/student_documents_service.dart';

class StudentDocumentsPage extends StatefulWidget {
  const StudentDocumentsPage({super.key, required this.student});

  final Student student;

  @override
  State<StudentDocumentsPage> createState() => _StudentDocumentsPageState();
}

class _StudentDocumentsPageState extends State<StudentDocumentsPage> {
  final _service = const StudentDocumentsService();
  bool _busy = false;
  String? _photoPath;
  String _ecole = 'Mon école';
  String _ville = '';
  String _directeur = '';
  String _adresse = '';
  String _telephone = '';

  @override
  void initState() {
    super.initState();
    _chargerWorkspace();
  }

  Future<void> _chargerWorkspace() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final ws = await WorkspaceRepository().fetchActiveWorkspace();
      if (!mounted) return;
      setState(() {
        _ecole = ws.schoolName;
        _ville = ws.schoolCity ?? '';
        _directeur = ws.schoolDirector ?? '';
        _adresse = ws.schoolAddress ?? '';
        _telephone = ws.schoolPhone ?? '';
      });
    } catch (_) {
      // valeurs par défaut conservées
    }
  }

  Future<void> _genererEtImprimer({
    required Future<Uint8List> Function() generer,
    required String title,
  }) async {
    setState(() => _busy = true);
    try {
      final pdf = await generer();
      if (!mounted) return;
      await _service.imprimer(document: pdf, title: title);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _partager({
    required Future<Uint8List> Function() generer,
    required String title,
  }) async {
    setState(() => _busy = true);
    try {
      final pdf = await generer();
      if (!mounted) return;
      await _service.partager(document: pdf, title: title);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _prendrePhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.camera);
    if (file == null) return;
    if (!mounted) return;
    setState(() => _photoPath = file.path);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Photo capturée. Elle sera incluse dans les documents.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Documents - ${widget.student.fullName}')),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Carte scolaire',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _genererEtImprimer(
                          generer: () => _service.genererCartes(
                            eleves: [widget.student],
                            nomEcole: _ecole,
                            adresse: _adresse,
                            tel: _telephone,
                          ),
                          title: 'Carte scolaire - ${widget.student.fullName}',
                        ),
                        icon: const Icon(Icons.badge),
                        label: const Text('Imprimer la carte'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _partager(
                          generer: () => _service.genererCartes(
                            eleves: [widget.student],
                            nomEcole: _ecole,
                            adresse: _adresse,
                            tel: _telephone,
                          ),
                          title: 'Carte scolaire - ${widget.student.fullName}',
                        ),
                        icon: const Icon(Icons.share),
                        label: const Text('Partager'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_photoPath != null)
                  ListTile(
                    leading: const Icon(Icons.photo_camera),
                    title: const Text('Photo capturée'),
                    subtitle: Text(_photoPath!),
                  ),
                ElevatedButton.icon(
                  onPressed: _prendrePhoto,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Prendre une photo'),
                ),
                const Divider(height: 32),
                const Text('Certificat de scolarité',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _genererEtImprimer(
                          generer: () => _service.genererCertificats(
                            eleves: [widget.student],
                            nomEcole: _ecole,
                            ville: _ville,
                            directeur: _directeur,
                          ),
                          title: 'Certificat - ${widget.student.fullName}',
                        ),
                        icon: const Icon(Icons.description),
                        label: const Text('Imprimer le certificat'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _partager(
                          generer: () => _service.genererCertificats(
                            eleves: [widget.student],
                            nomEcole: _ecole,
                            ville: _ville,
                            directeur: _directeur,
                          ),
                          title: 'Certificat - ${widget.student.fullName}',
                        ),
                        icon: const Icon(Icons.share),
                        label: const Text('Partager'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
