import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/offline/offline_store.dart';
import '../../../core/supabase/supabase_config.dart';
enum RegisterFieldKind { text, multiline, number, date, student, boolean }

class RegisterField {
  const RegisterField(
    this.key,
    this.label, {
    this.kind = RegisterFieldKind.text,
    this.required = true,
    this.hint,
  });

  final String key;
  final String label;
  final RegisterFieldKind kind;
  final bool required;
  final String? hint;
}

class RegisterDefinition {
  const RegisterDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.adminOnly,
    required this.classScoped,
    required this.fields,
  });

  final String id;
  final String title;
  final String description;
  final int icon;
  final bool adminOnly;
  final bool classScoped;
  final List<RegisterField> fields;
}

const schoolRegisterDefinitions = <RegisterDefinition>[
  RegisterDefinition(
    id: 'monthly_checklist', title: 'Vérification de fin de mois',
    description: 'Contrôler les registres, totaux, alertes et décisions à suivre.', icon: 0xe8f9,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('registers_current', 'Les registres sont datés et à jour', kind: RegisterFieldKind.boolean),
      RegisterField('totals_checked', 'Les totaux ont été vérifiés', kind: RegisterFieldKind.boolean),
      RegisterField('absences_followed', 'Les absences et situations à suivre sont signalées', kind: RegisterFieldKind.boolean),
      RegisterField('decisions_tracked', 'Les décisions ont un responsable et une échéance', kind: RegisterFieldKind.boolean),
      RegisterField('documents_protected', 'Les documents sont rangés et protégés', kind: RegisterFieldKind.boolean),
      RegisterField('difficulties_addressed', 'Les difficultés pédagogiques donnent lieu à une action', kind: RegisterFieldKind.boolean),
      RegisterField('comment', 'Commentaire / action à prévoir', kind: RegisterFieldKind.multiline, required: false),
    ],
  ),
  RegisterDefinition(
    id: 'synoptic_assessment', title: 'Tableau synoptique des résultats',
    description: 'Répartir les moyennes par matière, sexe et tranche de résultats.', icon: 0xe24b,
    adminOnly: false, classScoped: true,
    fields: [RegisterField('summary', 'Résumé du calcul', kind: RegisterFieldKind.multiline)],
  ),
  RegisterDefinition(
    id: 'enrollment_summary', title: 'Tableau des effectifs',
    description: 'Effectifs inscrits par classe et par sexe, calculés depuis le registre.', icon: 0xe7ef,
    adminOnly: true, classScoped: false,
    fields: [RegisterField('summary', 'Résumé du calcul', kind: RegisterFieldKind.multiline)],
  ),
  RegisterDefinition(
    id: 'student_followup', title: 'Suivi individuel de l’élève',
    description: 'Compétences observées, aides et progrès.', icon: 0xe7ef,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('student', 'Élève', kind: RegisterFieldKind.student),
      RegisterField('skill', 'Compétence observée'),
      RegisterField('observation', 'Constat factuel', kind: RegisterFieldKind.multiline),
      RegisterField('support', 'Aide proposée', kind: RegisterFieldKind.multiline),
      RegisterField('result', 'Résultat ou prochaine étape', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'remediation', title: 'Fiche de remédiation',
    description: 'Organiser une aide ciblée et en suivre les résultats.', icon: 0xe80c,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('competency', 'Compétence à travailler'),
      RegisterField('group_size', 'Nombre d’élèves', kind: RegisterFieldKind.number),
      RegisterField('activity', 'Activité de remédiation', kind: RegisterFieldKind.multiline),
      RegisterField('frequency', 'Fréquence / durée'),
      RegisterField('evaluation', 'Indicateur de progrès'),
    ],
  ),
  RegisterDefinition(
    id: 'family_communication', title: 'Communication avec les familles',
    description: 'Garder une trace discrète des échanges et suites convenues.', icon: 0xe0be,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('student', 'Élève', kind: RegisterFieldKind.student),
      RegisterField('reason', 'Motif factuel', kind: RegisterFieldKind.multiline),
      RegisterField('commitment', 'Décision ou engagement', kind: RegisterFieldKind.multiline),
      RegisterField('followup', 'Suivi prévu le', kind: RegisterFieldKind.date, required: false),
    ],
  ),
  RegisterDefinition(
    id: 'class_inventory', title: 'Inventaire du matériel de classe',
    description: 'Suivre les quantités reçues, l’état et les mouvements.', icon: 0xe1a1,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('item', 'Matériel'),
      RegisterField('quantity', 'Quantité', kind: RegisterFieldKind.number),
      RegisterField('condition', 'État initial et actuel'),
      RegisterField('observation', 'Observation / mouvement', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'weekly_duty', title: 'Cahier de service de semaine',
    description: 'Activités, faits constatés et transmissions.', icon: 0xe8b5,
    adminOnly: false, classScoped: true,
    fields: [
      RegisterField('activity', 'Activité ou fait constaté', kind: RegisterFieldKind.multiline),
      RegisterField('action', 'Mesure prise', kind: RegisterFieldKind.multiline),
      RegisterField('transmission', 'Transmission au directeur', required: false),
    ],
  ),
  RegisterDefinition(
    id: 'school_inventory', title: 'Inventaire de l’école',
    description: 'Matériel, état, emplacement et provenance.', icon: 0xe1a1,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('item', 'Bien ou matériel'),
      RegisterField('quantity', 'Quantité', kind: RegisterFieldKind.number),
      RegisterField('condition', 'État'),
      RegisterField('location', 'Lieu de rangement'),
      RegisterField('movement', 'Provenance ou mouvement', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'supplies_stock', title: 'Fournitures et consommables',
    description: 'Journal des entrées et sorties avec stock restant calculé.', icon: 0xe1db,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('article', 'Article'),
      RegisterField('opening', 'Stock initial', kind: RegisterFieldKind.number),
      RegisterField('received', 'Quantité reçue', kind: RegisterFieldKind.number),
      RegisterField('issued', 'Quantité distribuée', kind: RegisterFieldKind.number),
      RegisterField('beneficiary', 'Bénéficiaire / motif'),
    ],
  ),
  RegisterDefinition(
    id: 'incoming_mail', title: 'Courrier arrivé',
    description: 'Numéroter les réceptions et suivre les suites données.', icon: 0xe0be,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('sender', 'Expéditeur'),
      RegisterField('reference', 'Référence du courrier', required: false),
      RegisterField('subject', 'Objet', kind: RegisterFieldKind.multiline),
      RegisterField('recipient', 'Destinataire interne'),
      RegisterField('action', 'Suite donnée', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'outgoing_mail', title: 'Courrier départ',
    description: 'Tracer les documents envoyés et la copie conservée.', icon: 0xe163,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('recipient', 'Destinataire'),
      RegisterField('subject', 'Objet', kind: RegisterFieldKind.multiline),
      RegisterField('method', 'Moyen de transmission'),
      RegisterField('proof', 'Référence de la copie ou preuve'),
    ],
  ),
  RegisterDefinition(
    id: 'staff_transmission', title: 'Transmission des notes de service',
    description: 'Noter les destinataires et la preuve de réception.', icon: 0xe8ef,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('reference', 'Référence / objet'),
      RegisterField('recipients', 'Destinataires'),
      RegisterField('transmitted_on', 'Date de transmission', kind: RegisterFieldKind.date),
      RegisterField('acknowledgement', 'Visa ou preuve de réception', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'teacher_meeting', title: 'Procès-verbal du conseil des maîtres',
    description: 'Décisions avec responsable, échéance et suivi.', icon: 0xe7fb,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('place', 'Lieu'),
      RegisterField('chair', 'Présidence'),
      RegisterField('participants', 'Participants', kind: RegisterFieldKind.multiline),
      RegisterField('agenda', 'Ordre du jour', kind: RegisterFieldKind.multiline),
      RegisterField('decisions', 'Décisions et responsables', kind: RegisterFieldKind.multiline),
      RegisterField('deadline', 'Échéance de suivi', kind: RegisterFieldKind.date, required: false),
    ],
  ),
  RegisterDefinition(
    id: 'director_log', title: 'Cahier de bord du directeur',
    description: 'Faits, mesures prises et suites attendues.', icon: 0xe8b5,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('facts', 'Faits constatés', kind: RegisterFieldKind.multiline),
      RegisterField('action', 'Mesure prise', kind: RegisterFieldKind.multiline),
      RegisterField('followup', 'Suite attendue', kind: RegisterFieldKind.multiline),
    ],
  ),
  RegisterDefinition(
    id: 'staff_attendance', title: 'Présence et mouvements du personnel',
    description: 'Horaires réels et justificatif référencé sans détail sensible.', icon: 0xe7fd,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('staff_member', 'Agent'),
      RegisterField('arrival', 'Heure d’arrivée', required: false),
      RegisterField('departure', 'Heure de départ', required: false),
      RegisterField('reason', 'Motif communiqué / référence justificatif', required: false, hint: 'Évitez les détails médicaux.'),
      RegisterField('visa', 'Visa', required: false),
    ],
  ),
  RegisterDefinition(
    id: 'activity_report', title: 'Rapport d’activités / bilan périodique',
    description: 'Résultats chiffrés, difficultés, mesures et perspectives.', icon: 0xe24b,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('context', 'Période et contexte', kind: RegisterFieldKind.multiline),
      RegisterField('planned', 'Activités prévues et réalisées', kind: RegisterFieldKind.multiline),
      RegisterField('results', 'Résultats et données chiffrées', kind: RegisterFieldKind.multiline),
      RegisterField('successes', 'Réussites', kind: RegisterFieldKind.multiline, required: false),
      RegisterField('challenges', 'Difficultés', kind: RegisterFieldKind.multiline, required: false),
      RegisterField('measures', 'Mesures correctives et besoins', kind: RegisterFieldKind.multiline, required: false),
      RegisterField('outlook', 'Perspectives', kind: RegisterFieldKind.multiline, required: false),
    ],
  ),
  RegisterDefinition(
    id: 'staff_evaluation', title: 'Évaluation professionnelle (Fiche B MSP)',
    description: 'Dossier confidentiel réservé à la direction.', icon: 0xe873,
    adminOnly: true, classScoped: false,
    fields: [
      RegisterField('agent', 'Nom de l’agent'),
      RegisterField('matricule', 'Matricule'),
      RegisterField('position', 'Emploi, catégorie, échelle, classe et échelon'),
      RegisterField('supervisor', 'Supérieur hiérarchique immédiat'),
      RegisterField('professional_skill', 'Compétence professionnelle (/12)', kind: RegisterFieldKind.number),
      RegisterField('professional_conscience', 'Conscience professionnelle (/4)', kind: RegisterFieldKind.number),
      RegisterField('public_service', 'Sens du service public (/4)', kind: RegisterFieldKind.number),
      RegisterField('competence_detail', 'Détail des sous-critères et réalisation des attentes', kind: RegisterFieldKind.multiline, required: false),
      RegisterField('interview', 'Compte rendu de l’entretien', kind: RegisterFieldKind.multiline),
      RegisterField('constraints', 'Contraintes et divergences', kind: RegisterFieldKind.multiline, required: false),
      RegisterField('development', 'Propositions d’amélioration ou motivation', kind: RegisterFieldKind.multiline),
      RegisterField('signatures', 'Signatures à recueillir sur le formulaire officiel', kind: RegisterFieldKind.multiline),
    ],
  ),
];

class SchoolRegisterEntry {
  const SchoolRegisterEntry({
    required this.id,
    required this.recordType,
    required this.title,
    required this.recordDate,
    required this.period,
    required this.data,
    required this.status,
    required this.revision,
    required this.classId,
    required this.studentId,
    required this.schoolYearId,
    required this.yearLabel,
    required this.className,
  });

  final String id;
  final String recordType;
  final String title;
  final DateTime recordDate;
  final String? period;
  final Map<String, dynamic> data;
  final String status;
  final int revision;
  final String? classId;
  final String? studentId;
  final String? schoolYearId;
  final String? yearLabel;
  final String? className;

  factory SchoolRegisterEntry.fromMap(Map<String, dynamic> row) =>
      SchoolRegisterEntry(
        id: row['id'] as String,
        recordType: row['record_type'] as String,
        title: row['title'] as String,
        recordDate: DateTime.parse(row['record_date'] as String),
        period: row['period'] as String?,
        data: Map<String, dynamic>.from(row['data'] as Map? ?? {}),
        status: row['status'] as String? ?? 'draft',
        revision: row['revision'] as int? ?? 1,
        classId: row['class_id'] as String?,
        studentId: row['student_id'] as String?,
        schoolYearId: row['school_year_id'] as String?,
        yearLabel: (row['school_years'] as Map<String, dynamic>?)?['label'] as String? ?? row['school_year_label'] as String?,
        className: (row['classes'] as Map<String, dynamic>?)?['name'] as String? ?? row['class_name'] as String?,
      );

  RegisterDefinition get definition => schoolRegisterDefinitions
      .firstWhere((definition) => definition.id == recordType);
}

class SchoolRegistersRepository {
  final SupabaseClient _client;

  SchoolRegistersRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<SchoolRegisterEntry>> fetchEntries() async {
    if (!SupabaseConfig.isConfigured) return const [];
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];
    final cacheKey = 'school_register_entries_$userId';
    try {
      final response = await _client
          .from('school_register_entries')
          .select('*, school_years(label), classes(name)')
          .order('record_date', ascending: false)
          .order('updated_at', ascending: false);
      final rows = {
        for (final item in response as List)
          (item as Map<String, dynamic>)['id'] as String:
              Map<String, dynamic>.from(item),
      };
      for (final operation in await OfflineStore.instance.pendingOperations(
        table: 'school_register_entries',
      )) {
        if (operation['operation'] == 'upsert') {
          final payload = Map<String, dynamic>.from(operation['payload'] as Map);
          final id = payload['id'] as String?;
          if (id == null) continue;
          rows[id] = {
            if (rows[id] != null) ...rows[id]!,
            ...payload,
            'id': id,
          };
        }
      }
      final entries = rows.values.map(SchoolRegisterEntry.fromMap).toList()
        ..sort((a, b) => b.recordDate.compareTo(a.recordDate));
      await OfflineStore.instance.writeJson(
        cacheKey,
        rows.values.toList(),
      );
      return entries;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      final cached = await OfflineStore.instance.readJson(cacheKey) as List<dynamic>? ?? [];
      return cached
          .map((row) => SchoolRegisterEntry.fromMap(Map<String, dynamic>.from(row as Map)))
          .toList()..sort((a, b) => b.recordDate.compareTo(a.recordDate));
    }
  }

  Future<List<SchoolRegisterRevision>> fetchRevisions(String entryId) async {
    final rows = await _client
        .from('school_register_entry_revisions')
        .select('revision, snapshot, changed_at')
        .eq('entry_id', entryId)
        .order('revision', ascending: false);
    return (rows as List)
        .map((row) => SchoolRegisterRevision.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<bool> save({
    String? id,
    required String recordType,
    required String title,
    required DateTime recordDate,
    required String period,
    required Map<String, dynamic> data,
    required String status,
    required String? classId,
    required String? schoolYearId,
    required String? studentId,
    required String? schoolYearLabel,
    required String? className,
  }) async {
    final payload = <String, dynamic>{
      'id': id ?? OfflineStore.instance.newLocalId(),
      'record_type': recordType,
      'title': title.trim(),
      'record_date': recordDate.toIso8601String().substring(0, 10),
      'period': period.trim().isEmpty ? null : period.trim(),
      'data': data,
      'status': status,
      'class_id': classId,
      'school_year_id': schoolYearId,
      'student_id': studentId,
      if (id == null) 'created_by': _client.auth.currentUser?.id,
    };
    final localPayload = {
      ...payload,
      'school_year_label': schoolYearLabel,
      'class_name': className,
      'school_years': schoolYearLabel == null ? null : {'label': schoolYearLabel},
      'classes': className == null ? null : {'name': className},
    };
    final cacheKey = 'school_register_entries_${_client.auth.currentUser?.id}';
    var synced = true;
    try {
      await _client.from('school_register_entries').upsert(payload, onConflict: 'id');
      await OfflineStore.instance.acknowledgeConflicts(
        'school_register_entries',
        onConflict: 'id',
        keys: [{'id': payload['id']}],
      );
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await OfflineStore.instance.enqueueUpsert(
        'school_register_entries',
        payload,
        onConflict: 'id',
      );
      synced = false;
    }
    final cached = await OfflineStore.instance.readJson(cacheKey) as List<dynamic>? ?? [];
    await OfflineStore.instance.writeJson(cacheKey, [
      ...cached.where((row) => (row as Map<String, dynamic>)['id'] != payload['id']),
      localPayload,
    ]);
    return synced;
  }
}

class SchoolRegisterRevision {
  const SchoolRegisterRevision({required this.revision, required this.snapshot, required this.changedAt});
  final int revision;
  final Map<String, dynamic> snapshot;
  final DateTime changedAt;

  factory SchoolRegisterRevision.fromMap(Map<String, dynamic> row) =>
      SchoolRegisterRevision(
        revision: row['revision'] as int,
        snapshot: Map<String, dynamic>.from(row['snapshot'] as Map),
        changedAt: DateTime.parse(row['changed_at'] as String),
      );
}
