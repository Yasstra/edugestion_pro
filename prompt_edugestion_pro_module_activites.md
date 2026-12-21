# PROMPT - Integration du module "Activites & Evaluations" dans edugestion_pro

## Contexte
Je developpe edugestion_pro (gestion de classe, primaire, Burkina Faso, CP1 a CM2, stack Flutter/Dart + Supabase).
Je veux integrer un module "Activites & Evaluations" : resume, exercice d'application, devoir journalier, composition trimestrielle.
Les fiches combinent texte riche, schemas, grilles de calcul, baremes /20 et doivent s'imprimer en A4.

## Etape 1 - AUDIT (ne rien modifier)
1. Parcours le dossier du projet et donne l'arborescence de lib/ (ou src/).
2. Liste les modeles Dart, les ecrans, les services/repositories et les migrations SQL Supabase existants.
3. Identifie ce qui existe deja : classes, eleves, matieres, notes, coefficients, bulletins, cahier de textes, export PDF, mode hors-ligne, politiques RLS.
4. Produis un tableau : element du module cible | existe deja (oui/non/partiel) | fichier concerne | action (reutiliser/etendre/creer).

## Etape 2 - MODELE CIBLE (a adapter a l'existant)
- learning_sheets : id, class_id, curriculum_id, type (summary|exercise|daily_hw|term_exam), title, duration_min, coef, total_points, counts_in_average (bool), status (draft|published|archived), scheduled_date
- sheet_blocks : id, sheet_id, position, target_level, column_group (left|right|full), block_type (text|fill_blank|true_false|word_problem|open_text, puis grid_math|match_pairs|image_ref|summary_box|vocab_table), prompt, points, payload_json, schema_version, answer_key_json
- student_submissions : id, sheet_id, student_id, raw_score, normalized_score_20, graded_by, comments, updated_at
- (phase 2) submission_answers, curriculum_items
Regles : un seul calcul de bareme, JSON valide par block_type (classes Dart), RLS par ecole/classe/enseignant, champ updated_at pour la synchronisation.

## Etape 3 - PLAN PAR PHASES
- MVP : learning_sheets + editeur de blocs (texte, trous, Vrai/Faux, probleme Operation/Calcul/Reponse, question ouverte) + export PDF A4 (fiche eleve + corrige enseignant + en-tete Nom/Prenom/Date/Note /20) + saisie des notes /20 liee aux moyennes et bulletins.
- Phase 2 : grilles de calcul, double colonne multi-niveaux, correction auto des blocs fermes, lien cahier de textes, duplication de fiches, hors-ligne (Drift/Isar + file de synchronisation).
- Phase 3 : import photo/OCR avec validation humaine, banque partagee, analyse des lacunes par competence, generation de QCM a partir d'un resume (brouillon modifiable).

## Etape 4 - LIVRABLES ATTENDUS (dans cet ordre, un a la fois, avec mon accord)
1. Rapport d'audit + tableau d'ecarts.
2. Migrations SQL Supabase (tables, index, RLS) sans casser l'existant.
3. Modeles Dart (freezed/json_serializable) et repositories.
4. Ecran editeur de fiche minimal.
5. Generateur PDF (paquets pdf + printing).
6. Saisie des notes /20 et integration aux moyennes.
7. Tests sur 3 fiches reelles (resume CM2, maths CP, devoir CE1).

## Contraintes
- Ne supprime ni ne renomme rien sans me demander.
- Montre chaque modification (diff) avant de l'appliquer.
- Code et commentaires clairs, interface en francais.
- Penser faible connectivite et appareils modestes.

## Question a me poser avant de coder
Mode principal de passation : feuilles imprimees corrigees sur l'appli, ou reponses saisies sur tablette/telephone ?

Commence par l'Etape 1.
