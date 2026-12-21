import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> composeStudentWhatsAppMessage({
  required BuildContext context,
  required String studentName,
  required String guardianPhone,
}) async {
  final phoneController = TextEditingController(text: guardianPhone);
  final detailController = TextEditingController();
  var category = 'absence';
  var consent = false;
  final message = await showDialog<_ParentMessage>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) {
        final base = switch (category) {
          'absence' => 'Je vous informe que $studentName est absent(e).',
          'retard' =>
            'Je vous informe que $studentName est arrivé(e) en retard.',
          'notes' =>
            'Je souhaite vous informer des résultats scolaires de $studentName.',
          'comportement' =>
            'Je souhaite échanger avec vous au sujet du comportement de $studentName.',
          _ => 'Information concernant $studentName :',
        };
        return AlertDialog(
          title: const Text('Informer le responsable sur WhatsApp'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Numéro WhatsApp avec indicatif (+226…)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Sujet'),
                    items: const [
                      DropdownMenuItem(
                        value: 'absence',
                        child: Text('Absence'),
                      ),
                      DropdownMenuItem(value: 'retard', child: Text('Retard')),
                      DropdownMenuItem(
                        value: 'notes',
                        child: Text('Notes / résultats'),
                      ),
                      DropdownMenuItem(
                        value: 'comportement',
                        child: Text('Comportement'),
                      ),
                      DropdownMenuItem(
                        value: 'autre',
                        child: Text('Autre information'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => category = value ?? 'absence'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: detailController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: InputDecoration(
                      labelText: 'Détail à ajouter',
                      hintText: base,
                    ),
                  ),
                  CheckboxListTile(
                    value: consent,
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Le responsable a accepté de recevoir des messages scolaires sur WhatsApp.',
                      style: TextStyle(fontSize: 13),
                    ),
                    onChanged: (value) =>
                        setState(() => consent = value ?? false),
                  ),
                  const Text(
                    'Le message sera relu et envoyé manuellement dans WhatsApp. Aucune donnée ne part sans votre confirmation.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: consent && phoneController.text.trim().isNotEmpty
                  ? () => Navigator.pop(
                      dialogContext,
                      _ParentMessage(
                        phone: phoneController.text.trim(),
                        text:
                            'Bonjour, $base${detailController.text.trim().isEmpty ? '' : '\n${detailController.text.trim()}'}\n\nCordialement, l’équipe pédagogique.',
                      ),
                    )
                  : null,
              child: const Text('Relire dans WhatsApp'),
            ),
          ],
        );
      },
    ),
  );
  phoneController.dispose();
  detailController.dispose();
  if (message == null || !context.mounted) return;
  await openWhatsAppText(
    context: context,
    phone: message.phone,
    text: message.text,
  );
}

Future<void> openWhatsAppText({
  required BuildContext context,
  required String phone,
  required String text,
}) async {
  try {
    final digits = _whatsAppNumber(phone);
    final uri = Uri.https('wa.me', '/$digits', {'text': text});
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('WhatsApp ne peut pas être ouvert sur cet appareil.');
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ouverture de WhatsApp impossible : $error')),
      );
    }
  }
}

String _whatsAppNumber(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (input.trim().startsWith('00')) {
    digits = input.trim().substring(2).replaceAll(RegExp(r'\D'), '');
  }
  if (digits.length == 8) digits = '226$digits';
  if (digits.length < 8 || digits.length > 15) {
    throw FormatException(
      'Utilisez un numéro complet avec indicatif international.',
    );
  }
  return digits;
}

class _ParentMessage {
  const _ParentMessage({required this.phone, required this.text});
  final String phone;
  final String text;
}
