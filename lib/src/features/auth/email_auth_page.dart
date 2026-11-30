import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/market_store.dart';
import '../../core/theme/design.dart';

class EmailAuthPage extends StatefulWidget {
  const EmailAuthPage({super.key, required this.store});

  final MarketStore store;

  @override
  State<EmailAuthPage> createState() => _EmailAuthPageState();
}

class _EmailAuthPageState extends State<EmailAuthPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _confirmEmail = false;
  bool _failed = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool signUp}) async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
      _confirmEmail = false;
    });
    try {
      final signedIn = await widget.store.authenticate(
        _email.text.trim(),
        _password.text,
        signUp: signUp,
      );
      if (mounted && !signedIn) setState(() => _confirmEmail = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _confirmEmail = false;
    });
    try {
      await widget.store.authenticateWithGoogle();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = widget.store;
    final isHindi = store.languageCode.startsWith('hi');
    final isMarathi = store.languageCode.startsWith('mr');
    final googleLabel = isHindi
        ? 'Google से जारी रखें'
        : isMarathi
        ? 'Google ने पुढे जा'
        : 'Continue with Google';
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  const BolDukaanMark(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.appTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  LanguageMenu(
                    languageCode: store.languageCode,
                    onSelected: store.setLanguageCode,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _email,
                enabled: !_busy,
                decoration: InputDecoration(labelText: l10n.emailField),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (value) =>
                    value == null || !value.trim().contains('@')
                    ? l10n.invalidEmail
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                enabled: !_busy,
                decoration: InputDecoration(labelText: l10n.passwordField),
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                autofillHints: const [AutofillHints.password],
                validator: (value) =>
                    value == null || value.isEmpty ? l10n.fieldRequired : null,
              ),
              const SizedBox(height: 16),
              if (_failed) Text(l10n.authError),
              if (_confirmEmail) Text(l10n.confirmEmail),
              if (_busy) const LinearProgressIndicator(),
              FilledButton(
                onPressed: _busy ? null : () => _submit(signUp: false),
                child: Text(l10n.signIn),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _submit(signUp: true),
                child: Text(l10n.signUp),
              ),
              if (store.supportsGoogleAuth) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(isHindi ? 'या' : isMarathi ? 'किंवा' : 'or'),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _signInWithGoogle,
                  icon: const Icon(Icons.account_circle_outlined),
                  label: Text(googleLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
