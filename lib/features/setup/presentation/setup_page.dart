import 'package:flutter/material.dart';

import '../../../core/constants/burkina_territorial_data.dart';
import '../data/school_setup_repository.dart';
import '../../shell/presentation/app_shell.dart';
import '../../school/presentation/join_school_page.dart';

class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _schoolController = TextEditingController();
  final _communeController = TextEditingController();
  final _cebController = TextEditingController();
  final _classController = TextEditingController();
  final _levelController = TextEditingController(text: 'Primaire');
  static int _defaultStartYear() {
    final now = DateTime.now();
    return now.month >= 9 ? now.year : now.year - 1;
  }

  int _startYear = _defaultStartYear();
  String? _selectedRegion;
  String? _selectedProvince;

  final _repository = const SchoolSetupRepository();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _schoolController.dispose();
    _communeController.dispose();
    _cebController.dispose();
    _classController.dispose();
    _levelController.dispose();
    super.dispose();
  }

  void _onRegionChanged(String? region) {
    setState(() {
      _selectedRegion = region;
      final availableProvinces = BurkinaTerritorialData.getProvincesForRegion(
        region,
      );
      if (availableProvinces.isNotEmpty) {
        _selectedProvince = availableProvinces.first.name;
        _communeController.text = availableProvinces.first.chefLieu;
        if (_cebController.text.isEmpty ||
            _cebController.text.startsWith('CEB de ')) {
          _cebController.text = 'CEB de ${availableProvinces.first.chefLieu}';
        }
      } else {
        _selectedProvince = null;
      }
    });
  }

  void _onProvinceChanged(String? province) {
    setState(() {
      _selectedProvince = province;
      final chefLieu = BurkinaTerritorialData.getChefLieu(province);
      if (chefLieu != null) {
        _communeController.text = chefLieu;
        if (_cebController.text.isEmpty ||
            _cebController.text.startsWith('CEB de ')) {
          _cebController.text = 'CEB de $chefLieu';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final availableProvinces = BurkinaTerritorialData.getProvincesForRegion(
      _selectedRegion,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Configuration initiale')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ListTile(
                leading: const Icon(Icons.vpn_key_outlined),
                title: const Text('J’ai un code d’invitation'),
                subtitle: const Text(
                  'Rejoindre l’école de votre directeur au lieu d’en créer une',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const JoinSchoolPage()),
                ),
              ),
            ),
            Text(
              'Préparons votre espace de travail',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ces informations officielles permettront de structurer vos registres, bulletins et documents conformes au Ministère.',
            ),
            const SizedBox(height: 20),

            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Organisation territoriale (2025)',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRegion,
                      decoration: const InputDecoration(
                        labelText: 'DREPPNF (Région)',
                        border: OutlineInputBorder(),
                        hintText: 'Sélectionnez la région',
                      ),
                      isExpanded: true,
                      items: BurkinaTerritorialData.regions.map((r) {
                        return DropdownMenuItem<String>(
                          value: r.name,
                          child: Text(
                            '${r.name} (${r.historicalName})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: _onRegionChanged,
                      validator: (v) => v == null || v.isEmpty
                          ? 'Sélectionnez une région'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedProvince,
                      decoration: const InputDecoration(
                        labelText: 'DPEPPNF (Province)',
                        border: OutlineInputBorder(),
                        hintText: 'Sélectionnez la province',
                      ),
                      isExpanded: true,
                      items: availableProvinces.map((p) {
                        return DropdownMenuItem<String>(
                          value: p.name,
                          child: Text(
                            '${p.name} (Chef-lieu : ${p.chefLieu})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: _selectedRegion == null
                          ? null
                          : _onProvinceChanged,
                      validator: (v) => v == null || v.isEmpty
                          ? 'Sélectionnez une province'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _communeController,
                      decoration: const InputDecoration(
                        labelText: 'Commune / Arrondissement',
                        border: OutlineInputBorder(),
                        hintText: 'Ex: Ouagadougou, Bobo-Dioulasso, Koudougou',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Champ obligatoire'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cebController,
                      decoration: const InputDecoration(
                        labelText: 'CEB (Circonscription d’Éducation de Base)',
                        border: OutlineInputBorder(),
                        hintText: 'Ex: CEB de Ouaga 1, CEB de Koudougou 2',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Champ obligatoire'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            _field(
              _schoolController,
              'Nom de l’école',
              hint: 'Ex: École Primaire Publique Wend-Panga',
            ),
            const SizedBox(height: 12),
            _field(
              _classController,
              'Nom de la classe',
              hint: 'Ex: CP1, CE1, CM2',
            ),
            const SizedBox(height: 12),
            _field(_levelController, 'Niveau', hint: 'Primaire'),
            const SizedBox(height: 20),

            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Année scolaire',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _startYear,
                      decoration: const InputDecoration(
                        labelText: 'Choisir l’année',
                      ),
                      items: [
                        for (final year in [
                          _defaultStartYear() - 1,
                          _defaultStartYear(),
                          _defaultStartYear() + 1,
                        ])
                          DropdownMenuItem(
                            value: year,
                            child: Text('$year-${year + 1}'),
                          ),
                      ],
                      onChanged: _loading
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _startYear = value);
                              }
                            },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Du 1 septembre $_startYear au 31 juillet ${_startYear + 1}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Créer mon espace'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Champ obligatoire' : null,
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repository.createInitialSetup(
        schoolName: _schoolController.text.trim(),
        district: _cebController.text.trim(),
        region: _selectedRegion,
        province: _selectedProvince,
        commune: _communeController.text.trim(),
        ceb: _cebController.text.trim(),
        yearLabel: '$_startYear-${_startYear + 1}',
        startsOn: DateTime(_startYear, 9, 1),
        endsOn: DateTime(_startYear + 1, 7, 31),
        className: _classController.text.trim(),
        level: _levelController.text.trim(),
      );
      if (mounted) {
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Configuration impossible : $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
