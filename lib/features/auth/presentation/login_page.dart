import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';
import '../../../core/widgets/brand_mark.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _matriculeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _repository = const AuthRepository();
  bool _isSignUp = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _matriculeController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [const Color(0xFFEAF2FF), scheme.surface, const Color(0xFFF8FBFA)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: BrandLockup()),
                          const SizedBox(height: 28),
                          Text(
                            _isSignUp ? 'Créer votre espace' : 'Bon retour',
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF102A43),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isSignUp
                                ? 'Invitez ensuite votre équipe à suivre la classe avec vous.'
                                : 'Retrouvez le suivi de votre classe, simplement.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF627D98),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_isSignUp) ...[
                            TextFormField(
                              controller: _firstNameController,
                              decoration: const InputDecoration(labelText: 'Prénom'),
                              validator: _required,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _lastNameController,
                              decoration: const InputDecoration(labelText: 'Nom'),
                              validator: _required,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _matriculeController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'Numéro matricule professionnel',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: _required,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Téléphone (avec indicatif, ex. +226)',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (value) {
                                final phone = value?.trim().replaceAll(RegExp(r'[\s()-]'), '') ?? '';
                                if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
                                  return 'Saisissez le numéro avec indicatif international, ex. +22670123456';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Adresse e-mail',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: (value) {
                              if (value == null || !value.contains('@')) {
                                return 'Saisissez une adresse e-mail valide';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Mot de passe',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (value) {
                              if (value == null || value.length < 6) {
                                return 'Minimum 6 caractères';
                              }
                              return null;
                            },
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(_isSignUp ? 'Créer mon compte' : 'Se connecter'),
                          ),
                          if (!_isSignUp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isLoading ? null : _recoverAccount,
                                child: const Text('Mot de passe oublié ?'),
                              ),
                            ),
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () => setState(() {
                                    _isSignUp = !_isSignUp;
                                    _errorMessage = null;
                                  }),
                            child: Text(
                              _isSignUp
                                  ? 'J’ai déjà un compte'
                                  : 'Créer un compte enseignant',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? 'Champ obligatoire' : null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isSignUp) {
        await _repository.signUp(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          matricule: _matriculeController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Compte créé. Vérifiez votre e-mail si nécessaire.',
              ),
            ),
          );
          setState(() => _isSignUp = false);
        }
      } else {
        await _repository.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Une erreur réseau est survenue.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _recoverAccount() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _AccountRecoveryDialog(),
    );
  }
}

class _AccountRecoveryDialog extends StatefulWidget {
  const _AccountRecoveryDialog();

  @override
  State<_AccountRecoveryDialog> createState() => _AccountRecoveryDialogState();
}

class _AccountRecoveryDialogState extends State<_AccountRecoveryDialog> {
  final _repository = const AuthRepository();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  String _method = 'email';
  bool _codeSent = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; _notice = null; });
    try {
      if (_method == 'email') {
        if (!_email.text.trim().contains('@')) throw StateError('Saisissez une adresse e-mail valide.');
        await _repository.sendPasswordRecoveryEmail(_email.text.trim());
        if (mounted) setState(() => _notice = 'Si un compte correspond, un lien de récupération vient d’être envoyé. Ouvrez-le sur cet appareil pour choisir un nouveau mot de passe.');
      } else if (!_codeSent) {
        final phone = _normalizePhone(_phone.text);
        await _repository.startPhoneRecovery(phone);
        if (mounted) setState(() { _codeSent = true; _notice = 'Si ce numéro est vérifié sur un compte, un code SMS vient d’être envoyé.'; });
      } else {
        final phone = _normalizePhone(_phone.text);
        if (_code.text.trim().length < 6) throw StateError('Saisissez le code reçu par SMS.');
        if (_password.text.length < 8) throw StateError('Le nouveau mot de passe doit contenir au moins 8 caractères.');
        await _repository.finishPhoneRecovery(phone: phone, token: _code.text.trim(), newPassword: _password.text);
        if (mounted) Navigator.pop(context);
        return;
      }
    } catch (error) {
      if (mounted) setState(() => _error = error is AuthException ? error.message : error.toString().replaceFirst('Bad state: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _normalizePhone(String value) {
    final phone = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      throw StateError('Utilisez le format international, par exemple +22670123456.');
    }
    return phone;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Récupérer mon compte'),
    content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      SegmentedButton<String>(segments: const [
        ButtonSegment(value: 'email', label: Text('E-mail')),
        ButtonSegment(value: 'phone', label: Text('Téléphone')),
      ], selected: {_method}, onSelectionChanged: (value) => setState(() { _method = value.first; _codeSent = false; _error = null; _notice = null; })),
      const SizedBox(height: 12),
      if (_method == 'email') TextField(controller: _email, keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(labelText: 'Adresse e-mail du compte'))
      else ...[
        TextField(controller: _phone, keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Téléphone vérifié (+indicatif)')),
        if (_codeSent) ...[
          TextField(controller: _code, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Code reçu par SMS')),
          TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe (8 caractères minimum)')),
        ],
        const Padding(padding: EdgeInsets.only(top: 8), child: Text('La récupération par téléphone fonctionne uniquement après vérification du numéro dans les paramètres du compte, et si l’envoi SMS est configuré dans Supabase.', style: TextStyle(fontSize: 12))),
      ],
      if (_notice != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_notice!, style: TextStyle(color: Theme.of(context).colorScheme.primary))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
    ]))),
    actions: [TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Fermer')),
      FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_method == 'phone' && _codeSent ? 'Changer le mot de passe' : 'Continuer'))],
  );
}
