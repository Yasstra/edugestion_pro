import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/core/constants/burkina_territorial_data.dart';

void main() {
  group('BurkinaTerritorialData (Découpage 2025)', () {
    test('contains exactly 17 regions and 47 provinces', () {
      expect(BurkinaTerritorialData.regions.length, 17);

      final totalProvinces = BurkinaTerritorialData.regions.fold<int>(
        0,
        (acc, r) => acc + r.provinces.length,
      );
      expect(totalProvinces, 47);
    });

    test('all 17 regions are accurately named according to the 2025 chart', () {
      const expected = [
        'SOUROU',
        'BANKUI',
        'GUIRIKO',
        'TANNOUNYAN',
        'DJÔRÔ',
        'YAADGA',
        'NANDO',
        'SOUM',
        'KUILSÉ',
        'OUBRI',
        'KADIOGO',
        'NAZINON',
        'NAKAMBÉ',
        'LIPTAKO',
        'GOULMOU',
        'TAPOA',
        'SIRBA',
      ];

      final names = BurkinaTerritorialData.regionNames;
      expect(names, equals(expected));
    });

    test('all provinces have a non-empty name and chef-lieu', () {
      for (final region in BurkinaTerritorialData.regions) {
        expect(region.name.isNotEmpty, isTrue);
        expect(region.historicalName.isNotEmpty, isTrue);
        expect(region.provinces.isNotEmpty, isTrue);

        for (final province in region.provinces) {
          expect(province.name.trim().isNotEmpty, isTrue);
          expect(province.chefLieu.trim().isNotEmpty, isTrue);
        }
      }
    });

    test('getProvincesForRegion returns correct provinces', () {
      final kadiogoProvinces = BurkinaTerritorialData.getProvincesForRegion('KADIOGO');
      expect(kadiogoProvinces.length, 1);
      expect(kadiogoProvinces.first.name, 'Kadiogo');
      expect(kadiogoProvinces.first.chefLieu, 'Ouagadougou');

      final sourouProvinces = BurkinaTerritorialData.getProvincesForRegion('SOUROU');
      expect(sourouProvinces.length, 3);
      expect(sourouProvinces.map((p) => p.name).toList(), [
        'Kossin (Kossi)',
        'Nayala',
        'Sourou',
      ]);
    });

    test('findRegionForProvince locates the right region', () {
      expect(BurkinaTerritorialData.findRegionForProvince('Houet'), 'GUIRIKO');
      expect(BurkinaTerritorialData.findRegionForProvince('Boulkiemdé'), 'NANDO');
      expect(BurkinaTerritorialData.findRegionForProvince('Kadiogo'), 'KADIOGO');
      expect(BurkinaTerritorialData.findRegionForProvince('Gourma'), 'GOULMOU');
      expect(BurkinaTerritorialData.findRegionForProvince('Inconnu'), isNull);
    });

    test('getChefLieu returns the correct chef-lieu', () {
      expect(BurkinaTerritorialData.getChefLieu('Houet'), 'Bobo-Dioulasso');
      expect(BurkinaTerritorialData.getChefLieu('Boulkiemdé'), 'Koudougou');
      expect(BurkinaTerritorialData.getChefLieu('Gourma'), 'Fada N\'Gourma');
      expect(BurkinaTerritorialData.getChefLieu('Kadiogo'), 'Ouagadougou');
    });
  });
}
