# Mission : intégrer les modules « Carte scolaire » et « Certificat de scolarité » dans le projet Flutter « Gestion Classe Pro »

## Contexte
Application Flutter de gestion de classe. Il faut ajouter (1) la génération et l'impression de cartes scolaires (format carte CR80 : 85,6 x 54 mm), recto-verso, en PDF, et (2) la génération de certificats de scolarité (A4, PDF).

## Étape 0 : analyser avant de coder
1. Lis `pubspec.yaml`, la structure de `lib/` et identifie : le modèle Élève existant, la couche de données (sqflite, Drift, Firebase, API...), la gestion d'état (Provider, Riverpod, Bloc, GetX...) et le routage.
2. Vérifie si un module « carte » existe déjà. Si oui, complète-le au lieu de le dupliquer.
3. Respecte les conventions de nommage, le style et l'architecture du projet. Ne refactore rien en dehors de cette tâche.

## Étape 1 : dépendances
Ajoute (dernières versions compatibles) : `pdf`, `printing`, `path_provider`, `image_picker`, `intl`. Lance `flutter pub get`.

## Étape 2 : données
- Vérifie que le modèle Élève contient : `matricule` (unique), `nom`, `prenom`, `classe`, `annee` (année scolaire), `photoPath` (nullable).
- S'il manque `matricule` ou `photoPath`, ajoute-les au modèle et écris la migration de base de données correspondante. Ne casse pas les données existantes.

## Étape 3 : service
Crée `lib/services/carte_scolaire_service.dart` avec :
- `Future<Uint8List> genererCartes(List<Eleve> eleves, {required String nomEcole, String adresse, String tel})` : une page recto et une page verso par élève.
  - Recto : nom de l'école, photo (cadre vide si absente), nom, prénom, classe, matricule, année.
  - Verso : QR code (`pw.BarcodeWidget`, `pw.Barcode.qrCode()`) contenant uniquement `MAT:<matricule>`, adresse, téléphone, mention « Carte personnelle, à restituer en cas de perte. »
- `Future<void> imprimer(List<Eleve>, {required String nomEcole})` via `Printing.layoutPdf`.
- `Future<void> partager(Eleve, {required String nomEcole})` via `Printing.sharePdf`.
- Charge une police Unicode (ex. `PdfGoogleFonts.nunitoRegular()` ou un .ttf en assets) pour afficher correctement les accents.
- Aucune donnée personnelle dans le QR code, uniquement le matricule.

### Certificat de scolarité (même service ou `certificat_service.dart`)
- `Future<Uint8List> genererCertificats(List<Eleve> eleves, {required String nomEcole, required String ville, required String directeur, String? adresse, String? tel})` : une page A4 portrait par élève.
- Contenu : en-tête avec le nom de l'école (et logo s'il existe), titre « CERTIFICAT DE SCOLARITÉ », texte du type « Je soussigné(e), [directeur], directeur(trice) de [école], certifie que l'élève [Prénom NOM], matricule [matricule], est régulièrement inscrit(e) en classe de [classe] pour l'année scolaire [année]. Ce certificat est délivré pour servir et valoir ce que de droit. », puis « Fait à [ville], le [date du jour au format jj/MM/aaaa] » et un emplacement de signature et de cachet du directeur.
- Ajoute un numéro de certificat unique (ex. `CS-<annee>-<matricule>`) et un petit QR code de vérification contenant ce numéro.
- Utilise la même police Unicode que pour les cartes et le package `intl` pour la date en français.
- Méthodes `imprimer` et `partager` comme pour les cartes.

## Étape 4 : interface
- Fiche élève : bouton « Imprimer la carte » (icône `Icons.badge`) et sélection ou prise de photo via `image_picker`, avec enregistrement du chemin dans `photoPath`.
- Fiche élève : ajoute aussi un bouton « Certificat de scolarité » (icône `Icons.description`).
- Liste de classe : bouton « Cartes de la classe » qui génère un seul PDF pour tous les élèves, et bouton « Certificats de la classe ».
- Le nom, l'adresse, le téléphone, la ville et le nom du directeur viennent des paramètres de l'application s'ils existent. Sinon, ajoute un petit écran ou une section de paramètres.
- Gère les états de chargement et les erreurs avec un SnackBar clair en français.

## Étape 5 : vérification
- `flutter analyze` sans erreur ni nouveau warning.
- Tests unitaires : `genererCartes` et `genererCertificats` renvoient des octets non vides pour 1 élève avec photo et 1 élève sans photo.
- Vérifie que l'app compile sur Android (et sur les autres plateformes déjà ciblées).

## Contraintes
- Textes de l'interface en français.
- Pas de nouvelle dépendance au-delà de celles listées sans me demander.
- Changements minimaux et ciblés ; ne modifie pas les fichiers sans rapport avec la tâche.
- À la fin, résume : fichiers créés ou modifiés, migrations, commandes à lancer, points à valider par moi.
