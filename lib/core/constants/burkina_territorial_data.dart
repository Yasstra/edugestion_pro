/// Découpage administratif officiel du Burkina Faso (2025).
/// 17 Régions (DREPPNF), 47 Provinces (DPEPPNF) et leurs chefs-lieux (Communes).
library;

class BurkinaProvince {
  const BurkinaProvince({required this.name, required this.chefLieu});

  final String name;
  final String chefLieu;
}

class BurkinaRegion {
  const BurkinaRegion({
    required this.name,
    required this.historicalName,
    required this.provinces,
  });

  final String name;
  final String historicalName;
  final List<BurkinaProvince> provinces;
}

abstract final class BurkinaTerritorialData {
  static const List<BurkinaRegion> regions = [
    BurkinaRegion(
      name: 'SOUROU',
      historicalName: 'Boucle du Mouhoun',
      provinces: [
        BurkinaProvince(name: 'Kossin (Kossi)', chefLieu: 'Nouna'),
        BurkinaProvince(name: 'Nayala', chefLieu: 'Toma'),
        BurkinaProvince(name: 'Sourou', chefLieu: 'Tougan'),
      ],
    ),
    BurkinaRegion(
      name: 'BANKUI',
      historicalName: 'Boucle du Mouhoun',
      provinces: [
        BurkinaProvince(name: 'Mouhoun', chefLieu: 'Dédougou'),
        BurkinaProvince(name: 'Balé', chefLieu: 'Boromo'),
        BurkinaProvince(name: 'Banwa', chefLieu: 'Solenzo'),
      ],
    ),
    BurkinaRegion(
      name: 'GUIRIKO',
      historicalName: 'Hauts-Bassins',
      provinces: [
        BurkinaProvince(name: 'Houet', chefLieu: 'Bobo-Dioulasso'),
        BurkinaProvince(name: 'Kénédougou', chefLieu: 'Orodara'),
        BurkinaProvince(name: 'Tuy', chefLieu: 'Houndé'),
      ],
    ),
    BurkinaRegion(
      name: 'TANNOUNYAN',
      historicalName: 'Cascades',
      provinces: [
        BurkinaProvince(name: 'Comoé', chefLieu: 'Banfora'),
        BurkinaProvince(name: 'Léraba', chefLieu: 'Sindou'),
      ],
    ),
    BurkinaRegion(
      name: 'DJÔRÔ',
      historicalName: 'Sud-Ouest',
      provinces: [
        BurkinaProvince(name: 'Bougouriba', chefLieu: 'Diébougou'),
        BurkinaProvince(name: 'Ioba', chefLieu: 'Dano'),
        BurkinaProvince(name: 'Noumbiel', chefLieu: 'Batié'),
        BurkinaProvince(name: 'Poni', chefLieu: 'Gaoua'),
      ],
    ),
    BurkinaRegion(
      name: 'YAADGA',
      historicalName: 'Nord',
      provinces: [
        BurkinaProvince(name: 'Loroum', chefLieu: 'Titao'),
        BurkinaProvince(name: 'Passoré', chefLieu: 'Yako'),
        BurkinaProvince(name: 'Yatenga', chefLieu: 'Ouahigouya'),
        BurkinaProvince(name: 'Zondoma', chefLieu: 'Gourcy'),
      ],
    ),
    BurkinaRegion(
      name: 'NANDO',
      historicalName: 'Centre-Ouest',
      provinces: [
        BurkinaProvince(name: 'Boulkiemdé', chefLieu: 'Koudougou'),
        BurkinaProvince(name: 'Sanguié', chefLieu: 'Réo'),
        BurkinaProvince(name: 'Sissili', chefLieu: 'Léo'),
        BurkinaProvince(name: 'Ziro', chefLieu: 'Sapouy'),
      ],
    ),
    BurkinaRegion(
      name: 'SOUM',
      historicalName: 'Sahel',
      provinces: [
        BurkinaProvince(name: 'Djelgodji', chefLieu: 'Djibo'),
        BurkinaProvince(name: 'Karo-Peli', chefLieu: 'Arbinda'),
      ],
    ),
    BurkinaRegion(
      name: 'KUILSÉ',
      historicalName: 'Centre-Nord',
      provinces: [
        BurkinaProvince(name: 'Bam', chefLieu: 'Kongoussi'),
        BurkinaProvince(name: 'Namentenga', chefLieu: 'Boulsa'),
        BurkinaProvince(name: 'Sandbondtenga', chefLieu: 'Kaya'),
      ],
    ),
    BurkinaRegion(
      name: 'OUBRI',
      historicalName: 'Plateau-Central',
      provinces: [
        BurkinaProvince(name: 'Bassitenga', chefLieu: 'Ziniaré'),
        BurkinaProvince(name: 'Ganzourgou', chefLieu: 'Zorgho'),
        BurkinaProvince(name: 'Kourwéogo', chefLieu: 'Boussé'),
      ],
    ),
    BurkinaRegion(
      name: 'KADIOGO',
      historicalName: 'Centre',
      provinces: [BurkinaProvince(name: 'Kadiogo', chefLieu: 'Ouagadougou')],
    ),
    BurkinaRegion(
      name: 'NAZINON',
      historicalName: 'Centre-Sud',
      provinces: [
        BurkinaProvince(name: 'Bazèga', chefLieu: 'Kombissiri'),
        BurkinaProvince(name: 'Nahouri', chefLieu: 'Pô'),
        BurkinaProvince(name: 'Zoundwéogo', chefLieu: 'Manga'),
      ],
    ),
    BurkinaRegion(
      name: 'NAKAMBÉ',
      historicalName: 'Centre-Est',
      provinces: [
        BurkinaProvince(name: 'Boulgou', chefLieu: 'Tenkodogo'),
        BurkinaProvince(name: 'Koulpélogo', chefLieu: 'Ouargaye'),
        BurkinaProvince(name: 'Kourittenga', chefLieu: 'Koupéla'),
      ],
    ),
    BurkinaRegion(
      name: 'LIPTAKO',
      historicalName: 'Sahel',
      provinces: [
        BurkinaProvince(name: 'Oudalan', chefLieu: 'Gorom-Gorom'),
        BurkinaProvince(name: 'Séno', chefLieu: 'Dori'),
        BurkinaProvince(name: 'Yagha', chefLieu: 'Sebba'),
      ],
    ),
    BurkinaRegion(
      name: 'GOULMOU',
      historicalName: 'Est',
      provinces: [
        BurkinaProvince(name: 'Gourma', chefLieu: 'Fada N\'Gourma'),
        BurkinaProvince(name: 'Kompienga', chefLieu: 'Pama'),
      ],
    ),
    BurkinaRegion(
      name: 'TAPOA',
      historicalName: 'Est',
      provinces: [
        BurkinaProvince(name: 'Dyamongou', chefLieu: 'Kantchari'),
        BurkinaProvince(name: 'Gobnangou', chefLieu: 'Diapaga'),
      ],
    ),
    BurkinaRegion(
      name: 'SIRBA',
      historicalName: 'Est',
      provinces: [
        BurkinaProvince(name: 'Gnagna', chefLieu: 'Bogandé'),
        BurkinaProvince(name: 'Komondjari', chefLieu: 'Gayéri'),
      ],
    ),
  ];

  static List<String> get regionNames => regions.map((r) => r.name).toList();

  static List<BurkinaProvince> getProvincesForRegion(String? regionName) {
    if (regionName == null || regionName.trim().isEmpty) return const [];
    final match = regions
        .where((r) => r.name.toUpperCase() == regionName.trim().toUpperCase())
        .firstOrNull;
    return match?.provinces ?? const [];
  }

  static String? findRegionForProvince(String? provinceName) {
    if (provinceName == null || provinceName.trim().isEmpty) return null;
    final clean = provinceName.trim().toUpperCase();
    for (final region in regions) {
      for (final province in region.provinces) {
        if (province.name.toUpperCase() == clean) {
          return region.name;
        }
      }
    }
    return null;
  }

  static String? getChefLieu(String? provinceName) {
    if (provinceName == null || provinceName.trim().isEmpty) return null;
    final clean = provinceName.trim().toUpperCase();
    for (final region in regions) {
      for (final province in region.provinces) {
        if (province.name.toUpperCase() == clean) {
          return province.chefLieu;
        }
      }
    }
    return null;
  }
}
