import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/import_resultat_model.dart';
import '../data/resultats_import_service.dart';

class ImportResultatsPage extends StatefulWidget {
  const ImportResultatsPage({super.key});

  @override
  State<ImportResultatsPage> createState() => _ImportResultatsPageState();
}

class _ImportResultatsPageState extends State<ImportResultatsPage> {
  final _service = const ResultatsImportService();
  bool _chargement = false;
  bool _importEnCours = false;
  PlatformFile? _fichier;
  List<ImportResultat> _resultats = [];
  String? _message;
  bool _estErreur = false;
  String _classeId = '';
  String _anneeScolaire = '2026-2027';

  @override
  void initState() {
    super.initState();
    _chargerContexte();
  }

  Future<void> _chargerContexte() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final ws = await WorkspaceRepository().fetchActiveWorkspace();
      if (!mounted) return;
      setState(() {
        _classeId = ws.classId;
        _anneeScolaire = ws.yearLabel;
      });
    } catch (_) {}
  }

  // Mapping par défaut : index de colonne -> champ
  // À ajuster selon la structure de votre fichier Excel
  final Map<String, int> _mapping = {
    'matricule': 0,
    'nom': 1,
    'prenoms': 2,
    'sexe': 3,
    'dateNaissance': 4,
    'lieuNaissance': 5,
    'classe': 6,
    'nomPere': 7,
    'nomMere': 8,
    'nomTuteur': 9,
    'telephoneTuteur': 10,
    'adresse': 11,
  };

  final Map<String, int> _notesMapping = {
    'Mathématiques': 12,
    'Français': 13,
  };

  final Map<String, int> _appreciationsMapping = {
    'Mathématiques': 14,
    'Français': 15,
  };

  Future<void> _choisirFichier() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'csv'],
    );
    if (result == null || result.files.isEmpty) return;

    setState(() {
      _fichier = result.files.first;
      _message = null;
      _resultats = [];
    });

    await _traiterFichier();
  }

  Future<void> _traiterFichier() async {
    if (_fichier == null) return;
    setState(() => _chargement = true);

    try {
      LignesBrutes lignes;
      if (_fichier!.extension == 'csv' || _fichier!.path == null) {
        final contenu = _fichier!.bytes != null
            ? utf8.decode(_fichier!.bytes!)
            : await File(_fichier!.path!).readAsString();
        lignes = ResultatsImportService.parserTexte(contenu);
      } else {
        lignes = await ResultatsImportService.lireFichier(_fichier!.path!);
      }

      final resultats = ResultatsImportService.convertirLignes(
        lignes,
        mapping: _mapping,
        notesMapping: _notesMapping,
        appreciationsMapping: _appreciationsMapping,
      );

      setState(() {
        _resultats = resultats;
        _chargement = false;
        _message = '${resultats.length} ligne(s) détectée(s).';
        _estErreur = false;
      });
    } catch (e) {
      setState(() {
        _chargement = false;
        _message = 'Erreur lecture fichier : $e';
        _estErreur = true;
      });
    }
  }

  Future<void> _lancerImport() async {
    if (_resultats.isEmpty) return;
    setState(() => _importEnCours = true);

    try {
      if (_classeId.isEmpty) {
        throw StateError('Aucune classe active. Configurez d\'abord l\'espace de travail.');
      }
      final resultat = await _service.importerResultats(
        resultats: _resultats,
        anneeScolaire: _anneeScolaire,
        trimestre: 1,
        classeId: _classeId,
      );

      setState(() {
        _importEnCours = false;
        _message =
            'Import terminé : ${resultat['succes']}/${resultat['total']} élève(s) importé(s).'
            '${resultat['echecs'].isNotEmpty ? ' (${resultat['echecs'].length} échec(s))' : ''}';
        _estErreur = resultat['echecs'].isNotEmpty;
        _resultats = [];
      });
    } catch (e) {
      setState(() {
        _importEnCours = false;
        _message = 'Erreur import : $e';
        _estErreur = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Importer résultats (Excel/CSV)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _chargement || _importEnCours ? null : _choisirFichier,
              icon: const Icon(Icons.file_upload),
              label: const Text('Choisir un fichier Excel ou CSV'),
            ),
            const SizedBox(height: 12),
            if (_fichier != null)
              ListTile(
                leading: const Icon(Icons.description),
                title: Text(_fichier!.name),
                subtitle: Text(
                    '${(_fichier!.size / 1024).toStringAsFixed(1)} Ko'),
              ),
            const SizedBox(height: 12),
            const Text('Mapping des colonnes (à adapter selon votre fichier)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Col. 0=Matricule, 1=Nom, 2=Prénoms, 3=Sexe, 4=Naissance, '
              '5=Lieu, 6=Classe, 7=Père, 8=Mère, 9=Tuteur, 10=Tél, '
              '11=Adresse, 12+=Notes',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Container(
                padding: const EdgeInsets.all(12),
                color: _estErreur
                    ? Colors.red.shade50
                    : Colors.green.shade50,
                child: Text(
                  _message!,
                  style: TextStyle(
                    color: _estErreur ? Colors.red.shade900 : Colors.green.shade900,
                  ),
                ),
              ),
            if (_resultats.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Aperçu des élèves détectés',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _resultats.length.clamp(0, 20),
                  itemBuilder: (_, i) {
                    final r = _resultats[i];
                    return ListTile(
                      title: Text('${r.nom} ${r.prenoms}'),
                      subtitle: Text(
                        'Matricule: ${r.matricule} | Classe: ${r.classe} | '
                        'Notes: ${r.notes.length}',
                      ),
                      trailing: r.estValide
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : const Icon(Icons.error, color: Colors.red),
                    );
                  },
                ),
              ),
              if (_resultats.length > 20)
                Text('... et ${_resultats.length - 20} autre(s)'),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                      onPressed: _resultats.isEmpty ||
                              _chargement ||
                              _importEnCours
                          ? null
                          : _lancerImport,
                    icon: const Icon(Icons.import_export),
                    label: const Text('Importer dans Supabase'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Important : vérifiez le mapping des colonnes dans le code '
              'avant d’importer. Les fichiers Excel (.xlsx) doivent être '
              'enregistrés en .csv avant import (File → Enregistrer sous → CSV).',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
