class LessonPlanPdfDraft {
  const LessonPlanPdfDraft({
    required this.firstPage,
    required this.lastPage,
    required this.text,
    this.disciplinaryField,
    this.subject,
    this.discipline,
    this.theme,
    this.title,
    this.durationMinutes,
    this.objectives = const [],
    this.techniques,
    this.materials,
    this.procedure,
    this.phases = const [],
    this.unmappedText,
    this.classLevel,
    this.sourceDate,
  });

  final int firstPage;
  final int lastPage;
  final String text;
  final String? disciplinaryField;
  final String? subject;
  final String? discipline;
  final String? theme;
  final String? title;
  final int? durationMinutes;
  final List<String> objectives;
  final String? techniques;
  final String? materials;
  final String? procedure;
  final List<LessonPlanPdfPhase> phases;
  final String? unmappedText;
  final String? classLevel;
  final String? sourceDate;

  List<String> get warnings => [
    if (text.contains('\uFFFD'))
      'Le PDF contient des caractères illisibles. Vérifiez chaque champ '
          'avant de l’appliquer.',
    if (title == null || title!.trim().isEmpty)
      'Le titre de la fiche n’a pas été reconnu.',
    if (subject == null || subject!.trim().isEmpty)
      'Le champ disciplinaire n’a pas été reconnu avec certitude.',
    if (discipline == null || discipline!.trim().isEmpty)
      'La matière n’a pas été reconnue avec certitude.',
    if (objectives.isEmpty)
      'Aucun objectif fiable n’a été isolé ; vérifiez le texte intégral.',
    if (phases.isEmpty)
      'Le déroulement n’a pas pu être séparé en étapes fiables.',
  ];

  factory LessonPlanPdfDraft.fromText(
    String text, {
    int firstPage = 1,
    int? lastPage,
  }) {
    final normalized = text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u200B', '')
        .replaceAll('\u0000', '');
    final objectivesText = _extractSection(
      normalized,
      RegExp(
        r"Objectifs?\s+d[’'\uFFFD]apprentissages?\s*:?",
        caseSensitive: false,
      ),
      RegExp(
        r'(?:Mat[eé\uFFFD]riels?\s*/?\s*supports?|Documents?|Dur[eé\uFFFD]e|M[eé\uFFFD]thode|Techniques?\s+utilis[eé\uFFFD]es?|D[eé\uFFFD]roulement)',
        caseSensitive: false,
      ),
    );
    final materialsText = _extractSection(
      normalized,
      RegExp(
        r'Mat[eé\uFFFD]riels?\s*/?\s*supports?\s*:?',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:Documents?|Dur[eé\uFFFD]e|M[eé\uFFFD]thode|Techniques?\s+utilis[eé\uFFFD]es?|D[eé\uFFFD]roulement)',
        caseSensitive: false,
      ),
    );
    final additionalNotes = _extractSection(
      normalized,
      RegExp(
        r'(?:Notes?|Remarques?)\s+compl[eé\uFFFD]mentaires?\s*:?',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:Observations?(?:\s+g[eé\uFFFD]n[eé\uFFFD]rales?)?|Page\s+\d+\s+sur)',
        caseSensitive: false,
      ),
    );
    final procedureText = _extractRemainder(
      normalized,
      RegExp(
        r'D[eé\uFFFD]roulement(?:\s+de\s+la\s+s[eé\uFFFD]ance)?',
        caseSensitive: false,
      ),
    );
    final phases = _parsePhases(procedureText);
    final rawDuration = _extractLabeledValue(
      normalized,
      r'Dur[eé\uFFFD]e',
    );
    final duration = RegExp(r'\d+').firstMatch(rawDuration ?? '')?.group(0);
    final rawClass = _extractLabeledValue(normalized, r'Classe');
    final classLevel = RegExp(
      r'\b(?:CP|CE|CM)\s*[12]\b',
      caseSensitive: false,
    ).firstMatch(rawClass ?? '')?.group(0)?.replaceAll(' ', '').toUpperCase();
    final rawDate = _extractLabeledValue(normalized, r'Date');
    final sourceDate = RegExp(
      r'\b\d{1,2}[/-]\d{1,2}[/-]\d{2,4}\b',
    ).firstMatch(rawDate ?? '')?.group(0);

    return LessonPlanPdfDraft(
      firstPage: firstPage,
      lastPage: lastPage ?? firstPage,
      text: normalized.trim(),
      disciplinaryField: _extractLabeledValue(
        normalized,
        r'Champ\s+disciplinaire',
      ),
      subject: _extractLabeledValue(
        normalized,
        r'Discipline(?:\s*/\s*Activit[eé\uFFFD])?',
      ),
      discipline: _extractLabeledValue(
        normalized,
        r'Mati[eè\uFFFD]re',
      ),
      theme: _extractLabeledValue(normalized, r'Th[eè\uFFFD]me'),
      title: _extractLabeledValue(normalized, r'Titre'),
      durationMinutes: int.tryParse(duration ?? ''),
      objectives: _splitObjectives(objectivesText),
      techniques: _extractLabeledValue(
        normalized,
        r'(?:M[eé\uFFFD]thodes?\s*/\s*techniques?|Techniques?\s*/\s*M[eé\uFFFD]thodes?|Techniques?\s+utilis[eé\uFFFD]es?)',
      ),
      materials: _cleanBlock(materialsText),
      procedure: _cleanBlock(additionalNotes),
      phases: phases,
      unmappedText: _cleanBlock(
        [
          if (procedureText != null && phases.isEmpty) procedureText,
          ...phases
              .map((phase) => phase.unmappedText)
              .where((text) => text.isNotEmpty),
        ].join('\n'),
      ),
      classLevel: classLevel,
      sourceDate: sourceDate,
    );
  }

  static List<LessonPlanPdfDraft> fromPages(List<String> pages) {
    if (pages.isEmpty || pages.every((page) => page.trim().isEmpty)) {
      return const [];
    }

    final starts = <int>[];
    for (var index = 0; index < pages.length; index++) {
      if (_ficheMetadata.hasMatch(pages[index])) starts.add(index);
    }
    if (starts.isEmpty) {
      return [
        LessonPlanPdfDraft.fromText(
          pages.join('\n'),
          firstPage: 1,
          lastPage: pages.length,
        ),
      ];
    }

    return [
      for (var index = 0; index < starts.length; index++)
        LessonPlanPdfDraft.fromText(
          pages
              .sublist(
                starts[index],
                index + 1 < starts.length ? starts[index + 1] : pages.length,
              )
              .join('\n'),
          firstPage: starts[index] + 1,
          lastPage: index + 1 < starts.length
              ? starts[index + 1]
              : pages.length,
        ),
    ];
  }
}

class LessonPlanPdfPhase {
  const LessonPlanPdfPhase({
    required this.name,
    this.teacherActivity = '',
    this.learnerActivity = '',
    this.observations = '',
    this.unmappedText = '',
  });

  final String name;
  final String teacherActivity;
  final String learnerActivity;
  final String observations;
  final String unmappedText;
}

final _ficheMetadata = RegExp(
  r'\b(?:Champ\s+disciplinaire\s*:?|Fiche\s+p[eé\uFFFD]dagogique\s*(?:n[o°]\s*)?\d+)',
  caseSensitive: false,
);

final _phaseHeading = RegExp(
  r"^\s*(?:PHASE(?:\s+(?:DE|D['’]))?\s+)?"
  r"(RAPPELS?(?:\s*/\s*PR[EÉ]REQUIS)?|PR[EÉ]REQUIS|MOTIVATION|"
  r"SITUATION\s+D['’\uFFFD]APPRENTISSAGE|ANALYSE(?:\s*/\s*[ÉE\uFFFD]CHANGES(?:\s+ET\s+PRODUCTION)?)?|"
  r"SYNTH[EÈ]SE(?:\s+ET\s+APPLICATION)?|APPLICATION|"
  r"[ÉE\uFFFD]VALUATION(?:\s+DES\s+ACQUIS)?|PROLONGEMENT(?:\s*/\s*TRANSFERT(?:\s*/\s*DEVOIR)?)?|"
  r"TRANSFERT|PR[EÉ\uFFFD]SENTATION|D[EÉ\uFFFD]VELOPPEMENT|CL[ÔO\uFFFD]TURE|CONCLUSION)"
  r"\s*(?::|[-–—])?\s*(.*)$",
  caseSensitive: false,
);

final _teacherLabel = RegExp(
  r"^\s*(?:Activit[eé\uFFFD]s?\s+de\s+l['’\uFFFD]enseignant(?:e)?|"
  r"R[oô\uFFFD]le\s+de\s+l['’\uFFFD]enseignant(?:e)?|Enseignant(?:e)?)\s*:\s*(.*)$",
  caseSensitive: false,
);

final _teacherAliasLabel = RegExp(
  r"^\s*(?:Activit[eÃ©\uFFFD]s?\s+(?:du\s+)?ma[iî]tre|Ma[iî]tre|Ma[iî]tresse)\s*:\s*(.*)$",
  caseSensitive: false,
);

final _learnerLabel = RegExp(
  r"^\s*(?:Activit[eé\uFFFD]s?\s+(?:des\s+)?apprenants?|"
  r"Activit[eé\uFFFD]s?\s+des\s+[eé\uFFFD]l[eè\uFFFD]ves|"
  r"R[oô\uFFFD]le\s+des\s+apprenants?|Apprenants?|[ÉE\uFFFD]l[eè\uFFFD]ves)\s*:\s*(.*)$",
  caseSensitive: false,
);

final _learnerAliasLabel = RegExp(
  r"^\s*Activit[eÃ©\uFFFD]s?\s+de\s+(?:l['â€™\uFFFD])?(?:l[eÃ©\uFFFD]ve|apprenant(?:e)?)s?\s*:\s*(.*)$",
  caseSensitive: false,
);

final _observationLabel = RegExp(
  r'^\s*Observations?\s*:\s*(.*)$',
  caseSensitive: false,
);

List<LessonPlanPdfPhase> _parsePhases(String? text) {
  if (text == null || text.trim().isEmpty) return const [];
  final sections = <({String name, List<String> lines})>[];
  final preamble = <String>[];
  for (final line in text.split('\n')) {
    final normalizedLine = line.replaceFirst(
      RegExp(r'^\s*(?:(?:PHASE|ÉTAPE)\s+)?(?:\d+|[IVX]+)[.):\-]\s*', caseSensitive: false),
      '',
    );
    final heading = _phaseHeading.firstMatch(normalizedLine);
    if (heading == null) {
      if (sections.isEmpty) {
        preamble.add(line);
      } else {
        sections.last.lines.add(line);
      }
      continue;
    }
    sections.add((
      name: heading.group(1)!.trim(),
      lines: [
        if (heading.group(2)?.trim().isNotEmpty == true)
          heading.group(2)!.trim(),
      ],
    ));
  }
  if (sections.isNotEmpty) {
    sections.first.lines.insertAll(0, preamble);
  }
  return [
    for (final section in sections)
      _phaseFromLines(section.name, section.lines),
  ];
}

LessonPlanPdfPhase _phaseFromLines(String name, List<String> lines) {
  final teacher = <String>[];
  final learners = <String>[];
  final observations = <String>[];
  final unmapped = <String>[];
  var current = unmapped;
  for (final line in lines) {
    final teacherMatch =
        _teacherLabel.firstMatch(line) ?? _teacherAliasLabel.firstMatch(line);
    final learnerMatch =
        _learnerLabel.firstMatch(line) ?? _learnerAliasLabel.firstMatch(line);
    final observationMatch = _observationLabel.firstMatch(line);
    if (teacherMatch != null) {
      current = teacher;
      if (teacherMatch.group(1)!.trim().isNotEmpty) {
        teacher.add(teacherMatch.group(1)!.trim());
      }
    } else if (learnerMatch != null) {
      current = learners;
      if (learnerMatch.group(1)!.trim().isNotEmpty) {
        learners.add(learnerMatch.group(1)!.trim());
      }
    } else if (observationMatch != null) {
      current = observations;
      if (observationMatch.group(1)!.trim().isNotEmpty) {
        observations.add(observationMatch.group(1)!.trim());
      }
    } else if (line.trim().isNotEmpty) {
      current.add(line.trim());
    }
  }
  return LessonPlanPdfPhase(
    name: name,
    teacherActivity: teacher.join('\n'),
    learnerActivity: learners.join('\n'),
    observations: observations.join('\n'),
    unmappedText: unmapped.join('\n'),
  );
}

String? _extractSection(String text, RegExp start, RegExp end) {
  final startMatch = start.firstMatch(text);
  if (startMatch == null) return null;
  final contentStart = startMatch.end;
  final endMatch = end.firstMatch(text.substring(contentStart));
  final contentEnd = endMatch == null
      ? text.length
      : contentStart + endMatch.start;
  final value = text.substring(contentStart, contentEnd).trim();
  return value.isEmpty ? null : value;
}

String? _extractLabeledValue(String text, String labelPattern) {
  final lines = text.split('\n');
  final label = RegExp(
    '^\\s*(?:$labelPattern)\\s*:?\\s*(.*?)\\s*\$',
    caseSensitive: false,
  );
  for (var index = 0; index < lines.length; index++) {
    final match = label.firstMatch(lines[index]);
    if (match == null) continue;
    final inlineValue = _cleanInlineValue(match.group(1) ?? '');
    if (inlineValue.isNotEmpty) return inlineValue;
    for (var next = index + 1; next < lines.length; next++) {
      final candidate = lines[next].trim();
      if (candidate.isEmpty) continue;
      if (_knownLabelLine.hasMatch(candidate)) break;
      if (RegExp(r'^Page\s+\d+\s+sur\s+\d+$', caseSensitive: false)
          .hasMatch(candidate)) {
        continue;
      }
      return _cleanInlineValue(candidate);
    }
  }
  return null;
}

String _cleanInlineValue(String value) => value
    .replaceFirst(
      RegExp(r'\s+(?:Effectif|Date)\s*:?.*$', caseSensitive: false),
      '',
    )
    .trim();

final _knownLabelLine = RegExp(
  r'^\s*(?:Champ\s+disciplinaire|Discipline(?:\s*/\s*Activit[eé\uFFFD])?|'
  r"Mati[eè\uFFFD]re|Th[eè\uFFFD]me|Titre|Objectifs?\s+d[’'\uFFFD]apprentissages?|"
  r'Classe|Date|Effectif|Dur[eé\uFFFD]e|Mat[eé\uFFFD]riels?|Documents?|'
  r'Techniques?|M[eé\uFFFD]thodes?|D[eé\uFFFD]roulement|Notes?|Remarques?|'
  r'Observations?|Fiche\s+p[eé\uFFFD]dagogique)\b',
  caseSensitive: false,
);

String? _extractRemainder(String text, RegExp start) {
  final match = start.firstMatch(text);
  if (match == null) return null;
  final value = text.substring(match.end).trim();
  return value.isEmpty ? null : value;
}

String? _cleanBlock(String? value) {
  if (value == null) return null;
  final cleaned = value
      .split('\n')
      .map((line) => line.trim())
      .where(
        (line) =>
            line.isNotEmpty &&
            !RegExp(
              r'^Page\s+\d+\s+sur\s+\d+$',
              caseSensitive: false,
            ).hasMatch(line),
      )
      .join('\n');
  return cleaned.isEmpty ? null : cleaned;
}

List<String> _splitObjectives(String? value) {
  if (value == null) return const [];
  final objectives = <String>[];
  for (final rawLine in value.split('\n')) {
    final line = rawLine
        .trim()
        .replaceFirst(RegExp(r'^(?:[-•–‒▪◦*]|\d+[.)])\s*'), '')
        .replaceFirst(RegExp(r'^O\d+\s*', caseSensitive: false), '')
        .trim();
    final normalized = line.toLowerCase();
    if (line.isEmpty ||
        RegExp(r'^O\d+$', caseSensitive: false).hasMatch(line) ||
        normalized.contains("l'issue de") ||
        normalized.contains('l’issue de') ||
        RegExp(r'doit\s+.+\s+capable').hasMatch(normalized) ||
        _knownLabelLine.hasMatch(line)) {
      continue;
    }
    if (!objectives.contains(line)) objectives.add(line);
  }
  return objectives;
}
