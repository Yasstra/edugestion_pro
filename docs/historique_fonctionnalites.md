# Gestion Classe Pro

Application Flutter de gestion scolaire pour enseignants.

## Prérequis

- Flutter 3.35.7+
- Dart 3.9.2+
- VS Code recommandé
- Un projet Supabase configuré

## Base de données

Appliquez les migrations du dossier `supabase/migrations` dans l’ordre sur le
projet Supabase. Les migrations `009_lesson_plan_library.sql`,
`010_curriculum_and_timetable.sql` et `011_resource_grade_level.sql` ajoutent
la classification pédagogique, les objectifs et étapes structurés, le
programme de leçons, les créneaux hebdomadaires, les liens entre fiches et
ressources et le classement des ressources par niveau. Le programme mensuel et
l’emploi du temps sont saisis manuellement dans l’application ; aucun des deux
documents PDF officiels n’est importé automatiquement. Enregistrez leur nom et
la page source des lignes saisies afin de pouvoir les vérifier.

La migration `014_school_profile_details.sql` ajoute l’adresse, le téléphone,
le nom du directeur, la devise et le stockage du logo de l’établissement. Elle
crée aussi le bucket public `school-logos` (images limitées à 4 Mo) avec des
règles d’écriture rattachées à l’école du compte.

La migration `012_program_lesson_progress.sql` ajoute l’état de progression
des leçons du programme. Dans une nouvelle fiche pédagogique, choisissez le
créneau du jour : l’application propose la prochaine leçon correspondante
non marquée comme réalisée. Après le cours, mettez à jour son état dans
« Programme annuel » : à faire, en cours, faite ou reportée. Le résumé annuel
se recalcule à partir des leçons marquées comme faites. Cette synchronisation
nécessite une connexion Internet.

Dans `program_lessons` et `class_timetable_slots`, les colonnes `discipline`
et `subject` correspondent respectivement à la discipline (ex. Français) et à
la matière/sous-domaine (ex. Grammaire).

La migration `015_attendance_sessions.sql` ajoute les appels du matin et du
soir. Les anciens relevés sont conservés comme relevés de la journée. Appliquez
cette migration avant d’utiliser les nouveaux appels et le bilan mensuel des
présences.

Les migrations `017_restrict_profile_privilege_updates.sql` et
`018_enforce_grade_boundaries.sql` renforcent les droits de profil et les
contrôles des notes côté base de données. Appliquez-les aussi dans Supabase
avant de déployer la version correspondante de l'application.

La migration `019_scope_school_data_access.sql` limite la consultation des
élèves et présences à la classe des enseignants, tout en conservant l'accès
de supervision pour la direction. La modification de la fiche établissement
est également réservée aux comptes admin. Le compte qui crée le premier espace
devient admin ; pour une école déjà configurée, attribuez le rôle admin au
directeur depuis Supabase.

La migration `020_school_registers.sql` ajoute les registres de classe et de
direction, les brouillons, la validation, les archives par année scolaire et
l'historique des corrections. Elle restreint les documents de classe aux
enseignants concernés et réserve la Fiche B MSP à la direction. Appliquez-la
avant d'ouvrir **Plus > Registres et archives**. Le tableau synoptique peut être
calculé depuis les notes de la classe, imprimé et archivé. Les modèles de saisie
restent des aides pratiques : vérifiez les formulaires officiels et consignes
de la CEB avant validation.
La direction peut aussi générer un tableau des effectifs de toutes les classes
de l'année active, puis vérifier et archiver le résultat.

La migration `021_student_registry_details.sql` complète le registre matricule
avec le lieu de naissance, la classe d'admission, la référence de pièce, la date
d'inscription, le lien avec le responsable légal et les informations de départ.
Les dates de départ antérieures à la date d'inscription sont refusées.
Les brouillons de registres et les tableaux synoptiques peuvent aussi être
enregistrés hors connexion après le premier chargement; ils sont synchronisés
avec le compte qui les a créés au retour du réseau.

## Mode hors connexion

Après une première consultation en ligne, l’espace actif, le tableau de bord,
les élèves, les fiches pédagogiques, les évaluations et les notes sont gardés
en cache sur l’appareil. L’appel, les modifications d’élèves, les fiches, les
évaluations et les notes peuvent être enregistrés localement ; la file est
envoyée dans l’ordre dès le retour du réseau. Les nouvelles notes remplacent
leur ancienne version en attente afin d’éviter de rejouer une saisie périmée.

Le bandeau de l’application indique les éléments en attente, les erreurs de
synchronisation et permet de réessayer lorsque le réseau est disponible. Le
premier chargement des données et la connexion à un compte restent nécessaires.
Les données locales et la file de synchronisation sont chiffrées avec AES-GCM ;
la clé est conservée dans le stockage sécurisé de la plateforme. Le stockage
sécurisé du navigateur nécessite HTTPS (ou localhost).
Sur un appareil partagé, les caches sont isolés par compte et les opérations
en attente ne sont synchronisées qu'après reconnexion avec le compte qui les a
créées. Les anciennes opérations sans compte associé sont conservées et
signalées ; elles ne sont pas envoyées automatiquement.
Après cette mise à jour, les anciens caches doivent être rechargés une première
fois avec Internet pour être disponibles dans l'espace local du compte.
Les ressources pédagogiques choisies pour une fiche créée hors connexion
devront être rattachées après reconnexion ; le programme, l’emploi du temps et
les réglages ne sont pas encore disponibles hors connexion.

## Parcours pédagogique

Le tableau de bord suit le travail quotidien : préparation depuis le programme
et l’emploi du temps, appel du matin et du soir, cahier journal de la journée,
évaluations trimestrielles, bulletins, bilan mensuel des présences et statistiques.
Le contexte de classe et d’année se choisit dans la barre supérieure et reste
mémorisé séparément sur chaque appareil. Les totaux mensuels comptent les relevés
de présence (matin et soir séparément) ; les relevés historiques restent identifiés
comme « journée ».

Dans l’appel (**Appel du matin** ou **Appel du soir**), le bouton **« Marquer tous présents »**
(ou l'icône de double-coche en haut) permet d'initialiser toute la classe en présence
en un seul clic. Toucher directement la ligne d'un élève bascule instantanément son
statut entre Présent et Absent, permettant d'achever l'appel en moins de 20 secondes.

Le module **Cahier journal** (accessible depuis le tableau de bord ou **Plus > Préparer les cours > Cahier journal**)
rassemble automatiquement pour chaque date les présences du matin et du soir, les
séances prévues par l'emploi du temps avec leurs leçons associées et les devoirs donnés.
Un bouton d'impression génère le document PDF officiel du Cahier Journal prêt pour le
contrôle de la direction ou l'inspection pédagogique, avec en-tête d'établissement et zones de visa.

Dans **Bulletins**, outre l'impression individuelle de chaque élève, le bouton
**« Imprimer tous les bulletins »** génère en un seul clic l'ensemble des bulletins de
la classe dans un unique document PDF multipage, facilitant l'impression en série
par la direction.

Depuis l’onglet **Fiches**, les boutons **Programme et horaires** et
**Bibliothèque** donnent un accès direct aux deux modules. Les fiches les plus
récentes apparaissent en premier et la recherche porte sur le titre, le thème
et les matières. Dans la bibliothèque, la recherche et les filtres peuvent être
effacés ensemble avec **Tout effacer**. L’onglet **Plus** regroupe aussi ces
outils par préparation des cours, suivi de classe et administration.

Dans la liste des fiches et des évaluations, ouvrez le menu d’actions pour
supprimer un élément. Supprimer une évaluation supprime aussi toutes ses notes.
Pour retirer seulement la note d’un élève, effacez sa case avec **×**, puis
enregistrez les notes. Une fiche envoyée au directeur ne peut pas être supprimée
pendant sa validation.

Les raccourcis **Fiches web Faso** et **Documents administratifs** de l’onglet
**Fiches** ouvrent respectivement la page officielle des fiches et le portail
Alias. Leur consultation nécessite Internet ; les documents ne sont pas
téléchargés dans l’application.

Dans **Fiches > Nouvelle fiche**, **Importer les informations d’un PDF** lit
localement le texte du PDF et sépare les fiches reconnues à partir de leur
champ disciplinaire. Une fenêtre de révision permet de corriger les champs,
objectifs et étapes détectés, puis de choisir précisément ceux à appliquer.
Les valeurs déjà saisies ne sont remplacées qu’après sélection explicite ;
les étapes et le texte non classé restent modifiables ou conservables dans les
notes. Le PDF n’est ni envoyé ni ajouté à la bibliothèque. Les PDF scannés sans
texte sélectionnable affichent un avertissement : la reconnaissance OCR n’est
pas incluse.

Dans **Fiches > Devoirs du jour**, l’enseignant peut saisir jusqu’à deux
devoirs par date, entre le 1er octobre et le 31 mai. La matière et la leçon
sont choisies dans la répartition annuelle de la classe pour le mois concerné ;
le créneau de l’emploi du temps reste facultatif. Une consigne peut être saisie
directement ou importée depuis un PDF lisible, puis corrigée avant
l’enregistrement. Les images et PDF scannés sont joints au devoir, mais
nécessitent une saisie manuelle de la consigne car l’OCR n’est pas disponible.
Les pièces jointes sont privées dans Supabase Storage. Appliquer la migration
`016_daily_homework_attachments.sql` avant d’utiliser les pièces jointes.
Les devoirs déjà présents dans les fiches restent visibles, y compris au-delà
de deux. Les matières et leçons ne sont jamais déduites du PDF d’emploi du
temps scanné. L’aperçu reprend les champs enregistrés et ne génère pas encore
d’image ou de document imprimable.

Dans **Plus > Préparer les cours > Dictionnaire & recherche IA** (ou depuis la
bibliothèque), la recherche interroge les fiches de la classe active et le Web
avec Google Gemini. Seuls les extraits pédagogiques pertinents sont transmis ;
aucune liste, note ou dossier d’élève n’est envoyé. Les réponses affichent les
documents et sources Web utilisés. La recherche dans l’application porte sur
les fiches structurées et les titres/mots-clés des ressources ; le texte des
PDF de la bibliothèque n’est pas encore indexé. Les traductions en mooré, dioula et
fulfuldé (peulh) doivent être vérifiées par un locuteur compétent. La fonction
nécessite Internet et une clé Gemini configurée comme secret du projet
Supabase ; ne placez jamais cette clé dans l’application Flutter.

Pour l’activer, configurez le secret `GEMINI_API_KEY` dans les secrets du projet
Supabase (**Paramètres du projet > Edge Functions > Secrets**), puis déployez
la fonction avec le Supabase CLI :

```powershell
supabase functions deploy learning-search --project-ref VOTRE_REFERENCE_PROJET
```

La clé Gemini ne doit apparaître ni dans cette commande ni dans les variables
Flutter. Les limites et la facturation Gemini dépendent du compte Google utilisé.

Les dossiers de la bibliothèque (CP1 à CM2 et Inclusives) proposent un lien
vers les fiches correspondantes sur le site officiel Faso e-éducation. Ces
documents ne sont pas copiés dans l’application et leur consultation nécessite
une connexion Internet.

Les ressources avec un lien web enregistré peuvent aussi être ouvertes depuis
la bibliothèque, la sélection de ressources d’une fiche et l’aperçu de la fiche.
Après la migration `013_lesson_plan_review_workflow.sql`, les fiches envoyées
par un enseignant apparaissent dans **Fiches > Fiches à valider** pour les
comptes dont le profil a le rôle `admin` dans la même école. Le directeur peut
consulter la fiche et ses ressources, la valider ou demander une correction
avec un commentaire. L’enseignant voit alors le statut et le commentaire dans
sa liste de fiches. Le rôle `admin` doit être attribué au profil du directeur
dans Supabase ; il n’est pas modifiable depuis l’application.

Dans **Plus > Paramètres > École**, complétez ensuite la fiche de l’établissement
et choisissez son logo. Celui-ci, les coordonnées de l’école, la classe, l’année,
la devise et les lignes de signature sont repris dans les bulletins PDF.

## Démarrage local

Les sources vectorielles et PNG 1024px de l’icône sont dans `assets/branding`.
Après modification du visuel, mettez à jour ses PNG puis régénérez les icônes
de plateforme avec `dart run flutter_launcher_icons`.

```powershell
cd C:\Users\NORDTECH\Documents\gestion_classe_pro
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://VOTRE_PROJET.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=VOTRE_CLE_PUBLISHABLE
```

Pour un serveur web local :

```powershell
cd C:\Users\NORDTECH\Documents\gestion_classe_pro
flutter run -d web-server --web-port 8080 --dart-define=SUPABASE_URL=https://VOTRE_PROJET.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=VOTRE_CLE_PUBLISHABLE
```

Ouvrez ensuite :

```text
http://localhost:8080
```

## Build pour partage

### Version web

```powershell
cd C:\Users\NORDTECH\Documents\gestion_classe_pro
flutter build web
```

Le dossier généré est :

```text
build/web
```

Vous pouvez ensuite l’héberger sur un serveur statique ou le partager à des enseignants via un environnement interne.

### Version Android (test APK)

Sous Windows, activez le **Mode développeur** avant le premier build : le
lecteur PDF natif en a besoin pour créer ses liens symboliques.

#### Compilation allégée arm64 (~27 Mo - Recommandée pour les téléphones récents)

La compilation arm64 ne contient que l'architecture des smartphones récents.
L'obfuscation avec symboles séparés réduit l'APK et permet de conserver les
informations nécessaires au diagnostic des rapports de crash.

```powershell
cd C:\Users\NORDTECH\Documents\gestion_classe_pro
flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/symbols/android-arm64 --dart-define-from-file=dart_defines.json
```

Ou utilisez directement le script PowerShell prêt à l'emploi :

```powershell
.\build_optimized_apk.ps1
```

L'APK à distribuer aux téléphones arm64 est :

```text
build/app/outputs/flutter-apk/app-release.apk
```

#### Compilation universelle classique (fat APK ~80 Mo)

```powershell
cd C:\Users\NORDTECH\Documents\gestion_classe_pro
flutter build apk --release
```

Le fichier APK est disponible dans :

```text
build/app/outputs/flutter-apk/app-release.apk
```

Ne partagez pas cet APK avec un appareil Android 32 bits. Pour en produire un,
relancez le script avec `-TargetPlatform android-arm`. Gardez le dossier
`build/symbols` avec la version distribuée, sans le partager aux utilisateurs.

## Bonnes pratiques de partage

- Tester d’abord la version web pour validation rapide.
- Vérifier les comptes Supabase réels avant mise en test externe.
- Garder les clés publishable uniquement côté client, jamais les clés service_role.
- Tester avec un petit groupe d’enseignants avant diffusion large.

## Devoirs et évaluations

La migration `022_class_materials.sql` ajoute l'archive des devoirs, évaluations trimestrielles et examens blancs de CM2 dans **Plus > Devoirs et évaluations**. Les documents se classent par classe, matière, type et année scolaire. Le contenu peut être saisi dans l'application ou accompagné d'un fichier PDF ou Word (.docx), jusqu'à 20 Mo. Les fichiers restent privés et les liens de consultation sont temporaires. Appliquez cette migration après les migrations 020 et 021 avant d'utiliser cette page.

## Comptes du personnel et WhatsApp

Appliquez la migration `023_staff_identity.sql` après les migrations précédentes. Les nouvelles inscriptions demandent le matricule professionnel; le matricule est unique et ne peut plus être changé après attribution. Les comptes déjà existants peuvent le renseigner une fois dans **Plus > Paramètres > Profil enseignant**.

La récupération e-mail utilise le lien `/reset-password`. Ajoutez l'URL de votre site suivie de `/reset-password` et le schéma `gestionclassepro://reset-password` à la liste des URL de redirection autorisées dans Supabase Auth. La récupération par téléphone nécessite de vérifier le numéro depuis **Plus > Paramètres**, puis de configurer un fournisseur SMS dans Supabase Auth.

Les actions WhatsApp ouvrent un message prérempli que l'enseignant relit et envoie lui-même. Les contacts des responsables doivent avoir accepté ces messages. Le partage de rapport à un encadreur permet de préparer un résumé, et le bilan mensuel peut préremplir ses chiffres. L'envoi automatique nécessitera un compte WhatsApp Business/API, des modèles approuvés et des secrets gardés côté serveur.

## Programme, horaires et fiches du jour

Appliquez la migration `024_annual_program_and_timetable_rules.sql`. Le programme annuel présente les huit mois d'octobre à mai, avec un accès direct pour ajouter une leçon dans chaque mois. Les nouveaux créneaux sont limités au lundi-vendredi et aux périodes 07:30–12:00 ou 15:00–17:00. Les fiches sont regroupées visuellement par date et restent consultables et modifiables depuis leur dossier du jour.

L'import PDF des fiches est local : choisissez le fichier dans le formulaire, vérifiez les champs d'en-tête, les objectifs et chaque étape détectée, puis appliquez seulement les éléments voulus. Les passages non classés sont gardés dans les notes et le texte complet reste consultable. Un PDF scanné en image sans couche texte n'est pas encore reconnu automatiquement ; l'application l'indique et laisse la saisie manuelle disponible.
