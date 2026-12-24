import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'import_resultat_model.dart';

class ResultatsImportService {
  const ResultatsImportService();

  SupabaseClient get _client => Supabase.instance.client;

  /// Parse un contenu texte (CSV ou Excel exporté en texte) en lignes brutes.
  static LignesBrutes parserTexte(String contenu, {bool hasHeader = true}) {
    final lignes = <List<String>>[];
    final sep = _detecterSeparateur(contenu);

    for (final ligne in contenu.split('\n')) {
      final ligneNettoyee = ligne.trim();
      if (ligneNettoyee.isEmpty) continue;
      lignes.add(ligneNettoyee.split(sep).map((c) => c.trim()).toList());
    }

    return LignesBrutes(lignes: lignes, hasHeader: hasHeader);
  }

  static String _detecterSeparateur(String contenu) {
    final premiereLigne = contenu.split('\n').first;
    final nbPointVirgule = premiereLigne.split(';').length;
    final nbVirgule = premiereLigne.split(',').length;
    final nbTab = premiereLigne.split('\t').length;

    if (nbPointVirgule > nbVirgule && nbPointVirgule > nbTab) return ';';
    if (nbTab > 1) return '\t';
    return ',';
  }

  /// Convertit des lignes brutes en liste d'ImportResultat selon un mapping.
  static List<ImportResultat> convertirLignes(
    LignesBrutes brutes, {
    required Map<String, int> mapping,
    Map<String, int>? notesMapping,
    Map<String, int>? appreciationsMapping,
  }) {
    final resultats = <ImportResultat>[];
    final lignes = brutes.hasHeader ? brutes.lignes.skip(1) : brutes.lignes;

    for (final ligne in lignes) {
      final erreur = <String>[];
      String valeur(String champ) {
        final idx = mapping[champ];
        if (idx == null || idx >= ligne.length) return '';
        return ligne[idx];
      }

      double? notePour(String matiere) {
        if (notesMapping == null) return null;
        final idx = notesMapping[matiere];
        if (idx == null || idx >= ligne.length) return null;
        final v = ligne[idx].replaceAll(',', '.');
        return double.tryParse(v);
      }

      String? appreciationPour(String matiere) {
        if (appreciationsMapping == null) return null;
        final idx = appreciationsMapping[matiere];
        if (idx == null || idx >= ligne.length) return '';
        return ligne[idx].isEmpty ? null : ligne[idx];
      }

      final matricule = valeur('matricule');
      final nom = valeur('nom');
      final classe = valeur('classe');

      if (matricule.isEmpty) erreur.add('matricule manquant');
      if (nom.isEmpty) erreur.add('nom manquant');
      if (classe.isEmpty) erreur.add('classe manquante');

      final notes = <String, double>{};
      final appreciations = <String, String>{};
      if (notesMapping != null) {
        notesMapping.forEach((matiere, _) {
          final n = notePour(matiere);
          if (n != null) notes[matiere] = n;
        });
      }
      if (appreciationsMapping != null) {
        appreciationsMapping.forEach((matiere, _) {
          final a = appreciationPour(matiere);
          if (a != null) appreciations[matiere] = a;
        });
      }

      resultats.add(ImportResultat(
        matricule: matricule,
        nom: nom,
        prenoms: valeur('prenoms'),
        sexe: valeur('sexe').isEmpty ? 'M' : valeur('sexe'),
        dateNaissance: valeur('dateNaissance'),
        lieuNaissance: valeur('lieuNaissance'),
        classe: classe,
        nomPere: valeur('nomPere'),
        nomMere: valeur('nomMere'),
        nomTuteur: valeur('nomTuteur'),
        telephoneTuteur: valeur('telephoneTuteur'),
        adresse: valeur('adresse'),
        notes: notes,
        appreciations: appreciations,
        erreurs: erreur,
      ));
    }

    return resultats;
  }

  static Future<LignesBrutes> lireFichier(String chemin,
      {bool hasHeader = true}) async {
    final file = File(chemin);
    if (!await file.exists()) {
      throw FileSystemException('Fichier introuvable : $chemin');
    }
    final contenu = await file.readAsString(encoding: utf8);
    return parserTexte(contenu, hasHeader: hasHeader);
  }

  /// Importe les résultats valides dans Supabase :
  /// crée/met à jour l'élève puis enregistre ses notes.
  Future<Map<String, dynamic>> importerResultats({
    required List<ImportResultat> resultats,
    required String anneeScolaire,
    required int trimestre,
    required String classeId,
  }) async {
    if (_client.auth.currentUser == null) {
      throw StateError('Aucun utilisateur connecté.');
    }

    final userId = _client.auth.currentUser!.id;
    final importe = <String>[];
    final echecs = <String>[];

    for (final r in resultats) {
      if (!r.estValide) {
        echecs.add('${r.matricule}: champs manquants');
        continue;
      }

      try {
        // 1. Chercher si l'élève existe déjà par matricule
        final existant = await _client
            .from('students')
            .select('id')
            .eq('registration', r.matricule)
            .maybeSingle();

        String eleveId;
        if (existant != null) {
          eleveId = existant['id'] as String;
          await _client.from('students').update({
            'first_name': r.prenoms,
            'last_name': r.nom,
            'gender': r.sexe == 'F' ? 'girl' : 'boy',
            'birth_place': r.lieuNaissance,
            'admission_class': r.classe,
            'guardian_name': r.nomTuteur,
            'guardian_phone': r.telephoneTuteur,
            'address': r.adresse,
            'class_id': classeId,
          }).eq('id', eleveId);
        } else {
          final inserted = await _client
              .from('students')
              .insert({
            'first_name': r.prenoms,
            'last_name': r.nom,
            'registration': r.matricule,
            'gender': r.sexe == 'F' ? 'girl' : 'boy',
            'birth_place': r.lieuNaissance,
            'admission_class': r.classe,
            'guardian_name': r.nomTuteur,
            'guardian_phone': r.telephoneTuteur,
            'address': r.adresse,
            'class_id': classeId,
          }).select('id').single();
          eleveId = inserted['id'] as String;
        }

        // 2. Insérer les notes
        for (final entry in r.notes.entries) {
          await _client.from('assessments').insert({
            'student_id': eleveId,
            'class_id': classeId,
            'teacher_id': userId,
            'subject': entry.key,
            'score': entry.value,
            'max_score': 20,
            'appreciation': r.appreciations[entry.key] ?? '',
            'period': anneeScolaire,
            'assessment_date': DateTime.now().toIso8601String().substring(0, 10),
          });
        }

        importe.add(r.matricule);
      } catch (e) {
        echecs.add('${r.matricule}: $e');
      }
    }

    return {
      'importe': importe,
      'echecs': echecs,
      'total': resultats.length,
      'succes': importe.length,
    };
  }
}
