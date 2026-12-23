# Guide d'intégration : Bulletin Scolaire Primaire (Burkina Faso) en Flutter

Ce document regroupe tout le nécessaire pour intégrer la génération et l'impression PDF (format A4) du bulletin scolaire de l'enseignement primaire conforme au système du Burkina Faso dans ton application Flutter sur VS Code.

---

## 1. Dépendances (`pubspec.yaml`)

Ajoute ces deux packages dans la section `dependencies` de ton fichier `pubspec.yaml`, puis lance `flutter pub get` :

```yaml
dependencies:
  flutter:
    sdk: flutter
  pdf: ^3.11.1
  printing: ^5.13.4
```

---

## 2. Modèles de données (`lib/models/bulletin_model.dart`)

Crée le fichier `lib/models/bulletin_model.dart` et colle ce code :

```dart
class LigneNote {
  final String discipline;
  final double bareme;
  final double note;
  final String appreciation;

  const LigneNote({
    required this.discipline,
    this.bareme = 10,
    required this.note,
    required this.appreciation,
  });
}

class DomaineBulletin {
  final String titre;
  final List<LigneNote> lignes;

  const DomaineBulletin({required this.titre, required this.lignes});

  double get sousTotal => lignes.fold(0, (sum, item) => sum + item.note);
  double get sousBareme => lignes.fold(0, (sum, item) => sum + item.bareme);
}

class BulletinData {
  final String dreppnf;
  final String ceb;
  final String ecole;
  final String anneeScolaire;
  final String trimestre;
  final String nomPrenom;
  final String dateLieuNaissance;
  final String sexe;
  final String matricule;
  final String classe;
  final int effectif;
  final List<DomaineBulletin> domaines;
  final double moyenneClasse;
  final int rang;
  final String mention;
  final String absences;
  final int retards;
  final String appreciationGlobale;
  final String titulaire;
  final String dateSignature;

  const BulletinData({
    required this.dreppnf,
    required this.ceb,
    required this.ecole,
    required this.anneeScolaire,
    required this.trimestre,
    required this.nomPrenom,
    required this.dateLieuNaissance,
    required this.sexe,
    required this.matricule,
    required this.classe,
    required this.effectif,
    required this.domaines,
    required this.moyenneClasse,
    required this.rang,
    required this.mention,
    required this.absences,
    required this.retards,
    required this.appreciationGlobale,
    required this.titulaire,
    required this.dateSignature,
  });

  double get totalPoints =>
      domaines.fold(0, (sum, d) => sum + d.sousTotal);

  double get totalBareme =>
      domaines.fold(0, (sum, d) => sum + d.sousBareme);

  double get moyenneSur10 =>
      totalBareme == 0 ? 0 : (totalPoints / totalBareme) * 10;
}
```

---

## 3. Service de génération PDF (`lib/services/bulletin_pdf_service.dart`)

Crée le fichier `lib/services/bulletin_pdf_service.dart` et colle ce code :

```dart
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/bulletin_model.dart';

class BulletinPdfService {
  static String _fmt(double v) => v.toStringAsFixed(2).replaceAll('.', ',');
  static String _fmt1(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  static Future<Uint8List> buildPdf(BulletinData data) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // En-tête officiel centré
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'BURKINA FASO',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Unité - Progrès - Justice',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(
                      'La Patrie ou la Mort, nous Vaincrons',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontStyle: pw.FontStyle.italic,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    // Bande tricolore simplifiée
                    pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: [
                        pw.Container(
                          width: 22,
                          height: 4,
                          color: PdfColors.red700,
                        ),
                        pw.Container(
                          width: 22,
                          height: 4,
                          color: PdfColors.green700,
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      "MINISTÈRE DE L'ÉDUCATION NATIONALE, DE L'ALPHABÉTISATION ET\nDE LA PROMOTION DES LANGUES NATIONALES (MENAPLN)",
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'DIRECTION RÉGIONALE : ${data.dreppnf}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.Text(
                      'CIRCONSCRIPTION D\'ÉDUCATION DE BASE (CEB) : ${data.ceb}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.Text(
                      data.ecole,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'ANNÉE SCOLAIRE : ${data.anneeScolaire}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Titre du bulletin
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 0.8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'BULLETIN DE NOTES - ENSEIGNEMENT PRIMAIRE',
                      style: pw.TextStyle(
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      data.trimestre.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 6),

              // Bloc élève
              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2),
                  1: const pw.FlexColumnWidth(1.2),
                  2: const pw.FlexColumnWidth(1.6),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _cell('Nom et Prénom(s) : ${data.nomPrenom}', bold: true),
                      _cell('Matricule : ${data.matricule}'),
                      _cell('Sexe : ${data.sexe}'),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _cell('Né(e) le : ${data.dateLieuNaissance}'),
                      _cell('Classe : ${data.classe}'),
                      _cell('Effectif : ${data.effectif} élèves'),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              // Tableau des notes
              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3.1),
                  1: const pw.FlexColumnWidth(0.8),
                  2: const pw.FlexColumnWidth(0.8),
                  3: const pw.FlexColumnWidth(2.8),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      _cell('Disciplines / Matières', bold: true, align: pw.TextAlign.center),
                      _cell('Barème', bold: true, align: pw.TextAlign.center),
                      _cell('Note', bold: true, align: pw.TextAlign.center),
                      _cell('Appréciation du Maître', bold: true, align: pw.TextAlign.center),
                    ],
                  ),
                  for (final domaine in data.domaines) ...[
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(3),
                          child: pw.Text(
                            domaine.titre,
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ),
                        _cell(''),
                        _cell(''),
                        _cell(''),
                      ],
                    ),
                    for (final ligne in domaine.lignes)
                      pw.TableRow(
                        children: [
                          _cell('  ${ligne.discipline}'),
                          _cell('/ ${ligne.bareme.toInt()}', align: pw.TextAlign.center),
                          _cell(_fmt1(ligne.note), align: pw.TextAlign.center),
                          _cell(ligne.appreciation),
                        ],
                      ),
                  ],
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _cell('TOTAL DES POINTS :', bold: true, align: pw.TextAlign.right),
                      _cell('/ ${data.totalBareme.toInt()}', bold: true, align: pw.TextAlign.center),
                      _cell(_fmt1(data.totalPoints), bold: true, align: pw.TextAlign.center),
                      _cell(''),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 6),

              // Synthèse
              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                children: [
                  pw.TableRow(
                    children: [
                      _cell('Moyenne : ${_fmt(data.moyenneSur10)} / 10', bold: true),
                      _cell('Rang : ${data.rang}e / ${data.effectif}', bold: true),
                      _cell('Moyenne de classe : ${_fmt(data.moyenneClasse)}', bold: true),
                      _cell('Mention : ${data.mention}', bold: true),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Absences : ${data.absences}   |   Retards : ${data.retards}',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(
                          'Appréciation globale du maître : ${data.appreciationGlobale}',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Spacer(),

              // Signatures
              pw.Table(
                border: pw.TableBorder.all(width: 0.6),
                children: [
                  pw.TableRow(
                    children: [
                      _sigBlock('Le Titulaire de la Classe', data.titulaire, 'Date : ${data.dateSignature}'),
                      _sigBlock('Le Directeur de l\'École', '', 'Cachet & Signature :'),
                      _sigBlock('Le Parent / Tuteur', '', 'Signature :'),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _sigBlock(String title, String centerText, String footer) {
    return pw.Container(
      height: 68,
      padding: const pw.EdgeInsets.all(5),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            centerText,
            style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic),
          ),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(footer, style: const pw.TextStyle(fontSize: 7.5)),
          ),
        ],
      ),
    );
  }

  static Future<void> openPreview(BulletinData data) async {
    await Printing.layoutPdf(
      onLayout: (_) => buildPdf(data),
      name: 'bulletin_${data.nomPrenom.replaceAll(' ', '_')}.pdf',
    );
  }
}
```

---

## 4. Exemple d'utilisation dans un écran Flutter

```dart
ElevatedButton.icon(
  onPressed: () => BulletinPdfService.openPreview(monBulletin),
  icon: const Icon(Icons.picture_as_pdf),
  label: const Text('Aperçu / Imprimer le bulletin'),
)
```

---

## 5. Rappel pour la base de données (Supabase / PostgreSQL)

```sql
ALTER TABLE ecoles ADD COLUMN dreppnf TEXT;
ALTER TABLE ecoles ADD COLUMN dpeppnf TEXT;
ALTER TABLE ecoles ADD COLUMN ceb TEXT;
ALTER TABLE ecoles ADD COLUMN devise TEXT DEFAULT 'La Patrie ou la Mort, nous Vaincrons';

CREATE TABLE bulletins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  eleve_id UUID REFERENCES eleves(id) ON DELETE CASCADE,
  classe_id UUID REFERENCES classes(id),
  annee_scolaire TEXT NOT NULL,
  trimestre INT CHECK (trimestre IN (1, 2, 3)),
  total_points NUMERIC(6,2),
  moyenne NUMERIC(4,2),
  rang INT,
  effectif INT,
  absences_justifiees INT DEFAULT 0,
  absences_non_justifiees INT DEFAULT 0,
  appreciation_maitre TEXT,
  decision_conseil TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);
```

---

## 6. Conseils pour la suite dans VS Code

* **Cachet de l'école :** Charge une image PNG locale via `rootBundle.load('assets/cachet_ecole.png')` puis affiche-la avec `pw.MemoryImage(bytes)` dans le bloc du directeur.
* **Données dynamiques :** Charge les notes de l'élève par trimestre depuis Supabase, groupe-les par `domaine` dans `List<DomaineBulletin>`, puis appelle `BulletinPdfService.openPreview(...)`.
* **Étoile du drapeau :** Utilise `pw.CustomPaint` pour dessiner l'étoile jaune au centre de la bande tricolore afin d'éviter les problèmes de police à l'export.