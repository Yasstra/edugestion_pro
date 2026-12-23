import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/school_pdf_service.dart';
import '../data/student.dart';

class StudentDocumentsPage extends StatefulWidget {
  const StudentDocumentsPage({super.key, required this.student});

  final Student student;

  @override
  State<StudentDocumentsPage> createState() => _StudentDocumentsPageState();
}

class _StudentDocumentsPageState extends State<StudentDocumentsPage> {
  bool _busy = false;
  String? _photoPath;
  String _ecole = 'Mon école';
  String _ville = '';
  String _directeur = '';
  String _adresse = '';
  String _dreppnf = '';
  String _dpeppnf = '';
  String _ceb = '';
  String _codeEcole = '';
  final String _civiliteDirecteur = 'Monsieur/Madame';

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
        _dreppnf = ws.schoolDreppnf ?? '';
        _dpeppnf = ws.schoolDpeppnf ?? '';
        _ceb = ws.schoolCeb ?? '';
        _codeEcole = ws.schoolId;
      });
    } catch (_) {
      // valeurs par défaut conservées
    }
  }

  Future<Uint8List?> _readPhotoBytes() async {
    if (_photoPath == null || _photoPath!.isEmpty) return null;
    try {
      final file = await File(_photoPath!).readAsBytes();
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<SchoolDocumentData> _buildData() async {
    final photoBytes = await _readPhotoBytes();
    final eleve = widget.student;
    return SchoolDocumentData(
      dreppnf: _dreppnf,
      dpeppnf: _dpeppnf,
      ceb: _ceb,
      commune: '',
      ville: _ville,
      etablissement: _ecole,
      codeEcole: _codeEcole.isNotEmpty ? _codeEcole : eleve.matricule,
      anneeScolaire: eleve.anneeScolaire ?? '',
      directeur: _directeur,
      civiliteDirecteur: _civiliteDirecteur,
      matricule: eleve.matricule,
      nom: eleve.nom,
      prenoms: eleve.prenom,
      sexe: eleve.gender == StudentGender.girl ? 'F' : 'M',
      dateNaissance: eleve.birthDate != null
          ? '${eleve.birthDate!.day.toString().padLeft(2, '0')}/${eleve.birthDate!.month.toString().padLeft(2, '0')}/${eleve.birthDate!.year}'
          : '',
      lieuNaissance: eleve.birthPlace,
      classe: eleve.classe ?? '',
      nomPere: '',
      nomMere: '',
      nomTuteur: eleve.guardianName,
      telephoneTuteur: eleve.guardianPhone,
      adresse: _adresse,
      dateInscription: eleve.enrolledOn != null
          ? '${eleve.enrolledOn!.day.toString().padLeft(2, '0')}/${eleve.enrolledOn!.month.toString().padLeft(2, '0')}/${eleve.enrolledOn!.year}'
          : '',
      numeroActe: '001',
      photoBytes: photoBytes,
    );
  }

  Future<void> _genererEtImprimer({
    required Future<Uint8List> Function() generer,
    required String title,
  }) async {
    setState(() => _busy = true);
    try {
      final pdf = await generer();
      if (!mounted) return;
      await Printing.layoutPdf(onLayout: (_) async => pdf, name: title);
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
      await Printing.sharePdf(bytes: pdf, filename: title);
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
                          generer: () async {
                            final data = await _buildData();
                            return SchoolPdfService.buildCardOnlyPdf(data);
                          },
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
                          generer: () async {
                            final data = await _buildData();
                            return SchoolPdfService.buildCardOnlyPdf(data);
                          },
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
                          generer: () async {
                            final data = await _buildData();
                            return SchoolPdfService.buildCertificateOnlyPdf(data);
                          },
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
                          generer: () async {
                            final data = await _buildData();
                            return SchoolPdfService.buildCertificateOnlyPdf(data);
                          },
                          title: 'Certificat - ${widget.student.fullName}',
                        ),
                        icon: const Icon(Icons.share),
                        label: const Text('Partager'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _genererEtImprimer(
                    generer: () async {
                      final data = await _buildData();
                      return SchoolPdfService.buildCombinedPdf(data);
                    },
                    title: 'Documents - ${widget.student.fullName}',
                  ),
                  icon: const Icon(Icons.all_inclusive),
                  label: const Text('Imprimer tout (carte + certificat)'),
                ),
              ],
            ),
    );
  }
}
