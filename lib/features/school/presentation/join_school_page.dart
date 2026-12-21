import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../setup/data/invitation_repository.dart';

/// Un enseignant rejoint l'ecole de sa direction avec un code d'invitation.
class JoinSchoolPage extends StatefulWidget {
  const JoinSchoolPage({super.key});

  @override
  State<JoinSchoolPage> createState() => _JoinSchoolPageState();
}

class _JoinSchoolPageState extends State<JoinSchoolPage> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_controller.text.trim().length < 6) {
      setState(() => _error = 'Saisissez le code reçu de la direction.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await InvitationRepository().joinWithCode(_controller.text);
      if (mounted) context.go('/');
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = 'Échec : $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rejoindre une école')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Saisissez le code d’invitation remis par votre directeur ou votre directrice.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Code d’invitation',
              errorText: _error,
            ),
            onSubmitted: (_) => _join(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _join,
            child: Text(_loading ? 'Vérification...' : 'Rejoindre'),
          ),
        ],
      ),
    );
  }
}
