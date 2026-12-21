# Gestion Classe Pro - Guide complet pour VS Code

Ce guide vous mène de l'installation jusqu'au déploiement, avec toutes les étapes dans l'ordre. Chaque bloc de commandes se copie dans le terminal de VS Code (Ctrl+`).

Le code livré n'a pas pu être compilé par moi : suivez l'étape 4 (analyse et tests) avant tout le reste.

---

## 1. Préparer VS Code

1. Installer : VS Code, Git, Flutter 3.35.7+, Android Studio (pour le SDK Android) et Node.js LTS.
2. Extensions VS Code : Dart, Flutter, GitLens, Error Lens, Supabase (optionnel).
3. Vérifier : `flutter doctor` (corriger les croix rouges).
4. Ouvrir le dossier : Fichier > Ouvrir un dossier > `gestion_classe_pro`.

## 2. Initialiser Git (une seule fois)

    git init
    git add .
    git commit -m "Version initiale"

Vérifier avec `git status` que `config/dart_defines.json`, `android/key.properties` et les `.jks` n'apparaissent pas.

## 3. Configurer les clés

    copy config\dart_defines.example.json config\dart_defines.json

Remplir `SUPABASE_URL` et `SUPABASE_PUBLISHABLE_KEY` (Supabase > Project Settings > API). Utiliser seulement la clé publishable, jamais `service_role`.

## 4. Premier lancement et contrôle

    flutter pub get
    flutter analyze
    flutter test
    flutter run -d chrome --dart-define-from-file=config/dart_defines.json

Si `flutter analyze` signale des erreurs dans les fichiers ajoutés (`student_card_pdf.dart`, `invitation_repository.dart`), corrigez-les avant de continuer. Les avertissements `avoid_catches_without_on_clauses` sont normaux : ils listent les `catch (_)` à nettoyer (étape 9).

## 5. Base de données Supabase

    npm install -g supabase
    supabase login
    supabase link --project-ref VOTRE_REF
    supabase db push

Faire d'abord ces commandes sur un projet de test. Les migrations nouvelles sont :
- `026_invitations_and_ai_quota.sql` : codes d'invitation, quota IA.
- `027_activities_and_student_photos.sql` : dossier des activités de l'école, photos d'élèves, deux buckets privés.

Ensuite l'Edge Function :

    supabase secrets set GEMINI_API_KEY=VOTRE_CLE ALLOWED_ORIGIN=https://votre-domaine AI_DAILY_LIMIT=30
    supabase functions deploy learning-search

## 6. Deux profils : « Ma classe » et « Mon école » (déjà codé)

Un même compte peut être directeur (`role = admin`) et enseignant d'une classe (`classes.teacher_id`). Fichiers ajoutés ou modifiés :

- `lib/features/school/data/school_admin_repository.dart` : personnel, classes, création de classe, affectation d'enseignant, invitations.
- `lib/features/school/presentation/school_space_page.dart` : espace « Mon école », réservé aux admins.
- `lib/features/school/presentation/teachers_classes_page.dart` : créer des classes, assigner un enseignant, générer et révoquer des codes.
- `lib/features/school/presentation/join_school_page.dart` : l'enseignant saisit son code.
- `lib/features/more/presentation/more_page.dart` : la section « Mon école (direction) » apparaît en tête, seulement pour un admin.
- `lib/features/setup/presentation/setup_page.dart` : carte « J'ai un code d'invitation » en haut.

Test de bout en bout :
1. Compte A : créer l'école (devient admin). Ouvrir Plus > Mon école > Enseignants et classes > Inviter, puis copier le code.
2. Compte B (nouvel inscrit) : sur la page de configuration, « J'ai un code d'invitation », saisir le code.
3. Compte A : assigner une classe au compte B dans la même page.
4. Compte B : vérifier qu'il ne voit pas « Mon école » et qu'il voit seulement sa classe.

Limites connues : ces écrans demandent une connexion Internet (pas de mode hors ligne). Un compte sans classe peut encore voir l'erreur « Aucune classe active configurée » sur le tableau de bord : affichez un message d'attente à la place.

## 7. Cartes scolaires

Le générateur est prêt : `lib/features/students/data/student_card_pdf.dart` (cartes 85,6 x 54 mm, 8 par page A4, logo optionnel).

Dans `students_page.dart`, ajouter les imports :

    import 'package:printing/printing.dart';
    import '../../workspace/data/workspace_repository.dart';
    import '../data/student_card_pdf.dart';

Ajouter cette méthode dans `_StudentsPageState` :

    Future<void> _printCards(List<Student> students) async {
      final workspace = await WorkspaceRepository().fetchActiveWorkspace();
      final bytes = await buildStudentCardsPdf(
        schoolName: workspace.schoolName,
        className: workspace.className,
        yearLabel: workspace.yearLabel,
        students: students,
      );
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    }

Puis ajouter un bouton « Imprimer les cartes » qui appelle `_printCards(filtered)` à côté du filtre existant. Test déjà écrit : `test/student_card_pdf_test.dart`.

Étape suivante (photos) : colonne `students.photo_path` et bucket privé `student-photos` déjà créés. Chemin de fichier à respecter : `<school_id>/<student_id>.jpg`. Utiliser `image_picker` pour choisir la photo, la réduire (largeur 400 px, qualité 70) avant l'envoi pour rester sous 2 Mo, puis télécharger l'image par `createSignedUrl` et la passer au PDF avec `pw.MemoryImage`.

## 8. Dossier des activités de l'école

Table `school_activities` et bucket privé `school-activities` prêts (migration 027). Catégories : pédagogique, sportive, culturelle, sanitaire, réunion, cogestion, visite, autre. Statuts : prévue, réalisée, annulée.

À créer en Dart, en suivant le modèle de `class_materials_page.dart` (même type de page liste + formulaire + pièces jointes) :
1. `lib/features/activities/data/school_activity.dart` : modèle avec `fromMap`.
2. `lib/features/activities/data/activities_repository.dart` : `fetchActivities()`, `save()`, `delete()`, envoi de pièces jointes dans `<school_id>/<activity_id>/<fichier>`.
3. `lib/features/activities/presentation/activities_page.dart` : liste filtrable par catégorie et mois, formulaire, export PDF du dossier annuel.
4. Route dans `app_router.dart` et entrée dans `more_page.dart`, sous « Registres et archives ».

Suivre le mode hors connexion existant (`OfflineStore`) pour la saisie sans réseau.

## 9. Qualité du code (par ordre)

1. Lancer `flutter analyze` et corriger les `catch (_)` : au minimum, journaliser l'erreur ou la montrer à l'utilisateur.
2. Découper dans cet ordre : `lesson_plans_page.dart` (2 207 lignes), `planning_page.dart` (1 378), `assessments_page.dart` (1 314), `daily_homework_page.dart` (1 100). Extraire des widgets dans un sous-dossier `widgets/` et ne plus dépasser 400 lignes. Relancer `flutter test` après chaque découpage.
3. Ajouter Sentry (`sentry_flutter`) pour recevoir les plantages.

## 10. APK signé et diffusion

    keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
    copy android\key.properties.example android\key.properties

Remplir `key.properties`, puis :

    flutter build apk --release --split-per-abi --dart-define-from-file=config/dart_defines.json

Sauvegarder le fichier `.jks` et ses mots de passe hors du dépôt, sur deux supports. Sans lui, impossible de mettre à jour l'application installée.

Web : `flutter build web --release --dart-define-from-file=config/dart_defines.json`, puis publier `build/web` sur un hébergeur statique gratuit.

## 11. Pilote sur le terrain

Suivre `docs/pilote.md` : 3 à 5 enseignants pendant 4 semaines. Parcours à tester en priorité : appel, fiche du jour, cahier journal, devoirs, évaluations, bulletins. Les registres, les cartes et les activités viennent ensuite.

## 12. Outils d'assistance dans VS Code

Pour aller plus vite, ouvrez le dossier avec un assistant de code (GitHub Copilot, par exemple) et donnez-lui une tâche à la fois, avec ce modèle :

    Contexte : application Flutter, Riverpod, go_router, Supabase, mode hors connexion via OfflineStore.
    Tâche : créer la page des activités de l'école en suivant class_materials_page.dart.
    Contraintes : fichiers de moins de 400 lignes, pas de catch (_), textes en français, tests dans test/.
    Vérification : flutter analyze et flutter test doivent passer.

## Liste de contrôle avant diffusion

- [ ] `flutter analyze` sans erreur, `flutter test` au vert
- [ ] Migrations 026 et 027 appliquées sur test, puis production
- [ ] Edge Function déployée avec `ALLOWED_ORIGIN` et quota
- [ ] Keystore créé et sauvegardé
- [ ] Un code d'invitation testé de bout en bout
- [ ] Sauvegarde de la base programmée
- [ ] Politique de confidentialité rédigée et accord de l'autorité éducative obtenu
