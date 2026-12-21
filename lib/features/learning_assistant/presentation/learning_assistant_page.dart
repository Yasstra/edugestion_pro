import 'package:flutter/material.dart';

import '../../../core/utils/web_link_launcher.dart';
import '../data/learning_search_repository.dart';

class LearningAssistantPage extends StatefulWidget {
  const LearningAssistantPage({super.key});

  @override
  State<LearningAssistantPage> createState() => _LearningAssistantPageState();
}

class _LearningAssistantPageState extends State<LearningAssistantPage> {
  static const _languages = [
    'Français',
    'Anglais',
    'Mooré',
    'Dioula',
    'Fulfuldé (peulh)',
  ];

  final _query = TextEditingController();
  final _repository = const LearningSearchRepository();
  String _mode = 'dictionary';
  bool _includeClassDocuments = false;
  String _sourceLanguage = 'Français';
  String _targetLanguage = 'Anglais';
  LearningSearchResult? _result;
  String? _error;
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (_searching) return;
    if (query.isEmpty) {
      setState(
        () => _error = 'Saisissez un mot, une expression ou une question.',
      );
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await _repository.search(
        query: query,
        mode: _mode == 'dictionary'
            ? 'dictionary'
            : _includeClassDocuments
            ? 'pedagogy'
            : 'web',
        sourceLanguage: _sourceLanguage,
        targetLanguage: _targetLanguage,
      );
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error =
              'Recherche impossible : $error. Vérifiez la connexion et réessayez.';
        });
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dictionnaire & Gemini')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dictionnaire et recherche Web',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Le dictionnaire recherche des traductions sur le Web. Gemini peut aussi répondre à vos questions avec des sources consultables.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Les fiches de classe ne sont envoyées à Gemini que si vous activez cette option dans la recherche Web. Le contenu des PDF de la bibliothèque n’est pas encore indexé.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Une connexion Internet est nécessaire. Aucune liste ni note d’élève n’est transmise.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'dictionary',
                    label: Text('Dictionnaire'),
                    icon: Icon(Icons.translate_outlined),
                  ),
                  ButtonSegment(
                    value: 'web',
                    label: Text('Recherche Web Gemini'),
                    icon: Icon(Icons.travel_explore),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _searching
                    ? null
                    : (selection) => setState(() {
                        _mode = selection.first;
                        _result = null;
                        _error = null;
                      }),
              ),
              if (_mode == 'dictionary') ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _sourceLanguage,
                        decoration: const InputDecoration(
                          labelText: 'Langue de départ',
                        ),
                        items: _languages
                            .map(
                              (language) => DropdownMenuItem(
                                value: language,
                                child: Text(
                                  language,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _searching
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() {
                                  _sourceLanguage = value;
                                  _result = null;
                                  _error = null;
                                });
                              },
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _targetLanguage,
                        decoration: const InputDecoration(
                          labelText: 'Langue cible',
                        ),
                        items: _languages
                            .map(
                              (language) => DropdownMenuItem(
                                value: language,
                                child: Text(
                                  language,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _searching
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() {
                                  _targetLanguage = value;
                                  _result = null;
                                  _error = null;
                                });
                              },
                      ),
                    ),
                  ],
                ),
              ],
              if (_mode == 'web') ...[
                const SizedBox(height: 8),
                Card(
                  child: SwitchListTile(
                    value: _includeClassDocuments,
                    onChanged: _searching
                        ? null
                        : (value) => setState(() {
                            _includeClassDocuments = value;
                            _result = null;
                            _error = null;
                          }),
                    title: const Text('Inclure mes fiches de classe'),
                    subtitle: const Text(
                      'Gemini comparera la recherche Web aux fiches pertinentes de la classe.',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _query,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _mode == 'dictionary'
                      ? 'Mot ou expression'
                      : 'Question à poser à Gemini',
                  hintText: _mode == 'dictionary'
                      ? 'Ex. « école » à traduire en mooré'
                      : 'Ex. « Comment enseigner la conjugaison ? »',
                  border: const OutlineInputBorder(),
                  counterText: '',
                  helperText: '${_query.text.length}/500 caractères',
                  helperMaxLines: 1,
                  isDense: true,
                  suffixIcon: IconButton(
                    tooltip: 'Effacer',
                    onPressed: _searching
                        ? null
                        : () {
                            _query.clear();
                            setState(() {
                              _result = null;
                              _error = null;
                            });
                          },
                    icon: const Icon(Icons.close),
                  ),
                ),
                maxLength: 500,
                onChanged: (_) {
                  setState(() {
                    _result = null;
                    _error = null;
                  });
                },
                onSubmitted: (_) => _search(),
              ),
              if (_mode == 'dictionary' &&
                  (_sourceLanguage == 'Mooré' ||
                      _targetLanguage == 'Mooré' ||
                      _sourceLanguage == 'Dioula' ||
                      _targetLanguage == 'Dioula' ||
                      _sourceLanguage == 'Fulfuldé (peulh)' ||
                      _targetLanguage == 'Fulfuldé (peulh)')) ...[
                const SizedBox(height: 8),
                Text(
                  'Langue nationale : la proposition de Gemini est à vérifier par un locuteur compétent.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _searching ? null : _search,
                icon: _searching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.travel_explore),
                label: Text(
                  _searching ? 'Recherche en cours...' : 'Rechercher',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              ],
              if (_result case final result?) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Réponse',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(result.answer),
                        const SizedBox(height: 12),
                        if (result.sources.isEmpty)
                          Text(
                            'Aucune source n’a été renvoyée avec cette réponse.',
                            style: Theme.of(context).textTheme.bodySmall,
                          )
                        else ...[
                          Text(
                            'Sources',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          for (final source in result.sources)
                            if (source.isWeb && source.url != null)
                              TextButton.icon(
                                onPressed: () => openExternalWebLink(
                                  context,
                                  Uri.parse(source.url!),
                                ),
                                icon: const Icon(Icons.open_in_new),
                                label: Text(
                                  source.title,
                                  textAlign: TextAlign.left,
                                ),
                              )
                            else
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(source.title),
                                subtitle: const Text(
                                  'Fiche ou ressource de la classe',
                                ),
                              ),
                        ],
                        if (_mode == 'dictionary' &&
                            (_sourceLanguage == 'Mooré' ||
                                _targetLanguage == 'Mooré' ||
                                _sourceLanguage == 'Dioula' ||
                                _targetLanguage == 'Dioula' ||
                                _sourceLanguage == 'Fulfuldé (peulh)' ||
                                _targetLanguage == 'Fulfuldé (peulh)')) ...[
                          const Divider(height: 24),
                          Text(
                            'Les langues locales peuvent avoir des variantes d’écriture et de vocabulaire. Faites valider la traduction par un locuteur compétent avant de l’utiliser en classe.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
