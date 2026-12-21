import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/features/settings/data/settings_repository.dart';
import 'package:gestion_classe_pro/features/settings/presentation/school_profile_editor_page.dart';

void main() {
  testWidgets('shows school report header preview from saved settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final settings = CurrentSettings(
      teacherId: 'teacher-id',
      firstName: 'Yassia',
      lastName: 'Traore',
      phone: '',
      schoolId: 'school-id',
      schoolName: 'École de Kaya',
      district: 'CEB Kaya',
      region: 'KUILSÉ',
      province: 'Sandbondtenga',
      commune: 'Kaya',
      ceb: 'CEB Kaya',
      schoolAddress: 'Kaya, Burkina Faso',
      schoolPhone: '+226 70 00 00 00',
      directorName: 'Mme Ouédraogo',
      motto: 'Discipline, travail, succès',
      schoolLogoPath: null,
      schoolLogoUrl: null,
      className: 'CE2',
      classLevel: 'CE2',
      yearLabel: '2026-2027',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SchoolProfileEditorPage(
          settings: settings,
          repository: const SettingsRepository(),
        ),
      ),
    );

    expect(find.text('Fiche de l’établissement'), findsOneWidget);
    expect(find.text('Aperçu de l’en-tête du bulletin'), findsOneWidget);
    expect(find.text('École de Kaya'), findsNWidgets(2));
    expect(find.text('Kaya, Burkina Faso'), findsOneWidget);
    expect(find.text('BURKINA FASO'), findsOneWidget);
    expect(find.text('DREPPNF : KUILSÉ  •  DPEPPNF : Sandbondtenga  •  CEB : CEB Kaya'), findsOneWidget);
    expect(find.text('Discipline, travail, succès'), findsNWidgets(2));
    expect(
      find.text('+226 70 00 00 00 · Année : 2026-2027 · Classe : CE2'),
      findsOneWidget,
    );
    expect(find.text('Directeur : Mme Ouédraogo'), findsOneWidget);
  });
}
