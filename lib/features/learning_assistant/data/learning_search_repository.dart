import 'package:supabase_flutter/supabase_flutter.dart';

import '../../workspace/data/workspace_repository.dart';

class LearningSearchSource {
  const LearningSearchSource({
    required this.title,
    this.url,
    this.isWeb = false,
  });

  final String title;
  final String? url;
  final bool isWeb;
}

class LearningSearchResult {
  const LearningSearchResult({required this.answer, required this.sources});

  final String answer;
  final List<LearningSearchSource> sources;
}

class LearningSearchRepository {
  const LearningSearchRepository();

  Future<LearningSearchResult> search({
    required String query,
    required String mode,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final client = Supabase.instance.client;
    if (client.auth.currentUser == null) {
      throw StateError('Connectez-vous pour utiliser la recherche IA.');
    }

    var documents = <Map<String, String>>[];
    if (mode == 'pedagogy') {
      final workspace = await WorkspaceRepository().fetchActiveWorkspace();
      final rows = await Future.wait([
        client
            .from('lesson_plans')
            .select(
              'lesson_date, title, subject, discipline, disciplinary_field, '
              'theme, objective, learning_objectives, lesson_phases, techniques, '
              'materials, procedure, assessment',
            )
            .eq('class_id', workspace.classId)
            .order('lesson_date', ascending: false)
            .limit(100),
        client
            .from('resources')
            .select(
              'title, resource_type, subject, tags, disciplinary_field, '
              'discipline, theme, lesson_title, grade_level',
            )
            .or('class_id.is.null,class_id.eq.${workspace.classId}')
            .order('created_at', ascending: false)
            .limit(100),
      ]);
      documents = _rankDocuments(
        query,
        lessonPlans: rows[0] as List,
        resources: rows[1] as List,
      );
    }
    final response = await client.functions.invoke(
      'learning-search',
      body: {
        'query': query.trim(),
        'mode': mode,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'documents': documents,
      },
    );
    if (response.status < 200 || response.status >= 300) {
      final error = response.data is Map
          ? (response.data as Map)['error']
          : null;
      throw StateError(error is String ? error : 'La recherche IA a échoué.');
    }
    if (response.data is! Map) {
      throw const FormatException('Réponse de recherche invalide.');
    }

    final data = Map<String, dynamic>.from(response.data as Map);
    final answer = data['answer'];
    if (answer is! String || answer.trim().isEmpty) {
      throw const FormatException(
        'La recherche IA n’a renvoyé aucune réponse.',
      );
    }
    final sources = <LearningSearchSource>[];
    final appSources = data['applicationSources'];
    if (appSources is List) {
      for (final item in appSources.whereType<String>()) {
        sources.add(LearningSearchSource(title: item));
      }
    }
    final webSources = data['webSources'];
    if (webSources is List) {
      for (final item in webSources.whereType<Map>()) {
        final title = item['title'];
        final rawUrl = item['url'];
        if (title is! String || rawUrl is! String) continue;
        final uri = Uri.tryParse(rawUrl);
        if (uri == null ||
            (uri.scheme != 'https' && uri.scheme != 'http') ||
            uri.host.isEmpty) {
          continue;
        }
        sources.add(
          LearningSearchSource(title: title, url: uri.toString(), isWeb: true),
        );
      }
    }
    return LearningSearchResult(answer: answer.trim(), sources: sources);
  }

  List<Map<String, String>> _rankDocuments(
    String query, {
    required List lessonPlans,
    required List resources,
  }) {
    final terms = query
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9\u00C0-\u024F]+'))
        .where((term) => term.length >= 3 && !_stopWords.contains(term))
        .toSet();
    if (terms.isEmpty) return const [];

    final candidates = <({Map<String, String> document, int score})>[];
    for (final value in lessonPlans) {
      if (value is! Map) continue;
      final row = Map<String, dynamic>.from(value);
      final title = _firstText(row, ['title', 'theme']) ?? 'Fiche pédagogique';
      final content = _lessonPlanContent(row);
      _addCandidate(candidates, title, content, terms);
    }
    for (final value in resources) {
      if (value is! Map) continue;
      final row = Map<String, dynamic>.from(value);
      final title = _firstText(row, ['title']) ?? 'Ressource pédagogique';
      final content = [
        _firstText(row, ['resource_type']),
        _firstText(row, ['disciplinary_field']),
        _firstText(row, ['subject']),
        _firstText(row, ['discipline']),
        _firstText(row, ['theme']),
        _firstText(row, ['lesson_title']),
        _firstText(row, ['tags']),
        _firstText(row, ['grade_level']),
      ].whereType<String>().join('\n');
      _addCandidate(candidates, title, content, terms);
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.take(6).map((candidate) => candidate.document).toList();
  }

  /// Masque les données personnelles probables (emails, numéros de téléphone)
  /// avant envoi à l'IA, afin qu'aucune donnée élève n'atteigne le modèle.
  static String redactPII(String text) {
    final emailRegex = RegExp(
      r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}',
    );
    final phoneRegex = RegExp(
      r'(?:\+?226[\s\-]?)?[1-9][0-9]([\s\-]?[0-9]{2}){3}|\b0[1-9]([\s\-]?[0-9]{2}){4}\b',
    );
    return text
        .replaceAll(emailRegex, '[REDACTED]')
        .replaceAll(phoneRegex, '[REDACTED]');
  }

  void _addCandidate(
    List<({Map<String, String> document, int score})> candidates,
    String title,
    String content,
    Set<String> terms,
  ) {
    final searchable = '$title\n$content'.toLowerCase();
    final score = terms.where(searchable.contains).length;
    if (score == 0) return;
    candidates.add((
      document: {
        'title': redactPII(title),
        'content': redactPII(content).length <= 3000
            ? redactPII(content)
            : redactPII(content).substring(0, 3000),
      },
      score: score,
    ));
  }

  String _lessonPlanContent(Map<String, dynamic> row) {
    final lines = <String>[
      for (final key in [
        'lesson_date',
        'disciplinary_field',
        'subject',
        'discipline',
        'theme',
        'objective',
        'techniques',
        'materials',
        'procedure',
        'assessment',
      ])
        if (_firstText(row, [key]) case final value?) '$key: $value',
    ];
    final objectives = row['learning_objectives'];
    if (objectives is List) {
      lines.addAll(objectives.whereType<String>());
    }
    final phases = row['lesson_phases'];
    if (phases is List) {
      for (final value in phases.whereType<Map>()) {
        final phase = Map<String, dynamic>.from(value);
        for (final key in ['name', 'teacher_activity', 'learner_activity']) {
          if (_firstText(phase, [key]) case final text?) {
            lines.add(text);
          }
        }
      }
    }
    return lines.join('\n');
  }

  String? _firstText(Map<String, dynamic> row, List<String> keys) {
    for (final key in keys) {
      final value = row[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static const _stopWords = {
    'avec',
    'dans',
    'des',
    'les',
    'une',
    'pour',
    'que',
    'sur',
    'comment',
    'français',
    'anglais',
    'moore',
    'mooré',
    'dioula',
    'fulfuldé',
    'peulh',
    'traduire',
    'traduis',
  };
}
