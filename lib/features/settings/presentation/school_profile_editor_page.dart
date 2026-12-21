import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/burkina_territorial_data.dart';
import '../data/settings_repository.dart';

class SchoolProfileEditorPage extends StatefulWidget {
  const SchoolProfileEditorPage({
    required this.settings,
    required this.repository,
    super.key,
  });

  final CurrentSettings settings;
  final SettingsRepository repository;

  @override
  State<SchoolProfileEditorPage> createState() =>
      _SchoolProfileEditorPageState();
}

class _SchoolProfileEditorPageState extends State<SchoolProfileEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _commune;
  late final TextEditingController _ceb;
  late final TextEditingController _phone;
  late final TextEditingController _director;
  late final TextEditingController _motto;
  String? _selectedRegion;
  String? _selectedProvince;
  Uint8List? _newLogo;
  bool _removeLogo = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.settings.schoolName);
    _address = TextEditingController(text: widget.settings.schoolAddress);
    _selectedRegion = widget.settings.region.isNotEmpty
        ? widget.settings.region
        : (widget.settings.province.isNotEmpty
              ? BurkinaTerritorialData.findRegionForProvince(
                  widget.settings.province,
                )
              : null);
    _selectedProvince = widget.settings.province.isNotEmpty
        ? widget.settings.province
        : null;
    _commune = TextEditingController(
      text: widget.settings.commune.isNotEmpty
          ? widget.settings.commune
          : (BurkinaTerritorialData.getChefLieu(_selectedProvince) ?? ''),
    );
    _ceb = TextEditingController(
      text: widget.settings.ceb.isNotEmpty
          ? widget.settings.ceb
          : widget.settings.district,
    );
    _phone = TextEditingController(text: widget.settings.schoolPhone);
    _director = TextEditingController(text: widget.settings.directorName);
    _motto = TextEditingController(text: widget.settings.motto);
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _commune.dispose();
    _ceb.dispose();
    _phone.dispose();
    _director.dispose();
    _motto.dispose();
    super.dispose();
  }

  void _onRegionChanged(String? region) {
    setState(() {
      _selectedRegion = region;
      final available = BurkinaTerritorialData.getProvincesForRegion(region);
      if (available.isNotEmpty) {
        _selectedProvince = available.first.name;
        _commune.text = available.first.chefLieu;
        if (_ceb.text.isEmpty || _ceb.text.startsWith('CEB de ')) {
          _ceb.text = 'CEB de ${available.first.chefLieu}';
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
        _commune.text = chefLieu;
        if (_ceb.text.isEmpty || _ceb.text.startsWith('CEB de ')) {
          _ceb.text = 'CEB de $chefLieu';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fiche de l’établissement')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Identité de l’établissement',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Logo de l’établissement',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _logoPreview(),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _saving ? null : _chooseLogo,
                                  icon: const Icon(Icons.image_outlined),
                                  label: const Text('Choisir une image'),
                                ),
                                if (_newLogo != null ||
                                    (!_removeLogo &&
                                        widget.settings.schoolLogoUrl != null))
                                  TextButton.icon(
                                    onPressed: _saving
                                        ? null
                                        : () => setState(() {
                                            _newLogo = null;
                                            _removeLogo = true;
                                          }),
                                    icon: const Icon(Icons.delete_outline),
                                    label: const Text('Retirer le logo'),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Image JPG ou PNG, 4 Mo maximum. Le logo sera ajouté aux bulletins PDF.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _field(_name, 'Nom de l’établissement', required: true),
                      const SizedBox(height: 12),
                      _field(_address, 'Adresse'),
                      const SizedBox(height: 16),

                      // Organisation Territoriale (2025)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.account_balance_outlined,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Organisation territoriale (2025)',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedRegion,
                              decoration: const InputDecoration(
                                labelText: 'DREPPNF (Région)',
                                border: OutlineInputBorder(),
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
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedProvince,
                              decoration: const InputDecoration(
                                labelText: 'DPEPPNF (Province)',
                                border: OutlineInputBorder(),
                              ),
                              isExpanded: true,
                              items:
                                  BurkinaTerritorialData.getProvincesForRegion(
                                    _selectedRegion,
                                  ).map((p) {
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
                            ),
                            const SizedBox(height: 12),
                            _field(_commune, 'Commune / Arrondissement'),
                            const SizedBox(height: 12),
                            _field(
                              _ceb,
                              'CEB (Circonscription d’Éducation de Base)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      _field(
                        _phone,
                        'Téléphone de l’établissement',
                        keyboard: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      _field(_director, 'Directeur / Responsable'),
                      const SizedBox(height: 12),
                      _field(_motto, 'Devise / Appréciation', maxLines: 2),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _saving ? 'Enregistrement…' : 'Enregistrer',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Aperçu de l’en-tête du bulletin',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _headerPreview(),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _logoPreview() {
    final image = _newLogo != null
        ? Image.memory(_newLogo!, fit: BoxFit.contain)
        : !_removeLogo && widget.settings.schoolLogoUrl != null
        ? Image.network(
            widget.settings.schoolLogoUrl!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.school_outlined, size: 38),
          )
        : const Icon(Icons.school_outlined, size: 38);
    return Container(
      width: 104,
      height: 104,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(8), child: image),
    );
  }

  Widget _headerPreview() {
    final territorial = [
      if (_selectedRegion != null && _selectedRegion!.isNotEmpty)
        'DREPPNF : $_selectedRegion',
      if (_selectedProvince != null && _selectedProvince!.isNotEmpty)
        'DPEPPNF : $_selectedProvince',
      if (_ceb.text.trim().isNotEmpty) 'CEB : ${_ceb.text.trim()}',
    ].join('  •  ');

    final location = [
      _address.text.trim(),
      if (_commune.text.trim().isNotEmpty) 'Commune : ${_commune.text.trim()}',
    ].where((value) => value.isNotEmpty).join(' · ');
    final contacts = [
      _phone.text.trim(),
      'Année : ${widget.settings.yearLabel}',
      if (widget.settings.className.isNotEmpty ||
          widget.settings.classLevel.isNotEmpty)
        'Classe : ${widget.settings.className.isNotEmpty ? widget.settings.className : widget.settings.classLevel}',
    ].where((value) => value.isNotEmpty).join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Text(
            'BURKINA FASO',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          if (territorial.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              territorial,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (_motto.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _motto.text.trim(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 12),
          if (_newLogo != null)
            Image.memory(_newLogo!, height: 64, fit: BoxFit.contain)
          else if (!_removeLogo && widget.settings.schoolLogoUrl != null)
            Image.network(
              widget.settings.schoolLogoUrl!,
              height: 64,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.school_outlined, size: 42),
            )
          else
            const Icon(Icons.school_outlined, size: 42),
          const SizedBox(height: 8),
          Text(
            _name.text.trim().isEmpty
                ? 'Nom de l’établissement'
                : _name.text.trim(),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(location, textAlign: TextAlign.center),
          ],
          if (contacts.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(contacts, textAlign: TextAlign.center),
          ],
          if (_director.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Directeur : ${_director.text.trim()}',
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboard,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboard,
    maxLines: maxLines,
    onChanged: (_) => setState(() {}),
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: maxLines > 1,
      border: const OutlineInputBorder(),
    ),
    validator: required
        ? (value) =>
              value == null || value.trim().isEmpty ? 'Champ obligatoire' : null
        : null,
  );

  Future<void> _chooseLogo() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 4 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Le logo dépasse 4 Mo. Choisissez une image plus légère.',
            ),
          ),
        );
        return;
      }
      if (mounted) {
        setState(() {
          _newLogo = bytes;
          _removeLogo = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sélection du logo impossible : $error')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.updateSchool(
        schoolName: _name.text,
        district: _ceb.text.trim(),
        address: _address.text,
        phone: _phone.text,
        directorName: _director.text,
        motto: _motto.text,
        region: _selectedRegion,
        province: _selectedProvince,
        commune: _commune.text.trim(),
        ceb: _ceb.text.trim(),
      );
      if (_newLogo != null) {
        await widget.repository.uploadSchoolLogo(_newLogo!);
      } else if (_removeLogo) {
        await widget.repository.removeSchoolLogo(
          widget.settings.schoolLogoPath,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enregistrement incomplet : $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
