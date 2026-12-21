import 'package:flutter/material.dart';

import '../../../core/utils/whatsapp_messaging.dart';

class SupervisorWhatsAppPage extends StatefulWidget {
  const SupervisorWhatsAppPage({this.initialReport = '', super.key});

  final String initialReport;

  @override
  State<SupervisorWhatsAppPage> createState() => _SupervisorWhatsAppPageState();
}

class _SupervisorWhatsAppPageState extends State<SupervisorWhatsAppPage> {
  final _phone = TextEditingController();
  final _subject = TextEditingController(text: 'Compte rendu de classe');
  final _report = TextEditingController();

  @override
  void initState() {
    super.initState();
    _report.text = widget.initialReport;
  }

  @override
  void dispose() {
    _phone.dispose();
    _subject.dispose();
    _report.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Partager avec un encadreur')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Préparez un résumé, relisez-le, puis ouvrez WhatsApp pour choisir le destinataire et confirmer l’envoi.'),
      const SizedBox(height: 16),
      TextField(controller: _phone, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Téléphone de l’encadreur (+indicatif)')),
      TextField(controller: _subject, decoration: const InputDecoration(labelText: 'Objet du rapport')),
      TextField(controller: _report, minLines: 8, maxLines: 18,
        decoration: const InputDecoration(labelText: 'Résumé / données à transmettre', alignLabelWithHint: true,
          hintText: 'Classe, période, effectif, résultats ou difficultés. Évitez les données nominatives inutiles.')),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: () {
        if (_phone.text.trim().isEmpty || _report.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saisissez le téléphone et le résumé à transmettre.')));
          return;
        }
        openWhatsAppText(context: context, phone: _phone.text,
          text: '${_subject.text.trim()}\n\n${_report.text.trim()}');
      }, icon: const Icon(Icons.send_outlined), label: const Text('Relire et ouvrir WhatsApp')),
    ]),
  );
}
