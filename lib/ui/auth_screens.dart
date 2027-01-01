import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../phone.dart';
import 'common.dart';
import 'phone_field.dart';
import 'profile.dart';

/// Mot de passe aléatoire, jamais montré : le membre choisit le sien après acceptation.
String temporaryPassword() {
  final r = Random.secure();
  return '${base64Url.encode(List.generate(32, (_) => r.nextInt(256)))}aA1!';
}

String authError(BuildContext context, Object e) {
  final t = context.t;
  if (e is! AuthException) return t.error;
  if (e.statusCode == '429') return t.tooManyAttempts;
  return switch (e.code) {
    'otp_expired' => t.badCode,
    'same_password' => t.samePassword,
    'weak_password' => t.weakPassword,
    'user_already_exists' => t.alreadyRegistered,
    _ => '${t.error} (${e.code ?? e.message})',
  };
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.signUp});
  final bool signUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final area = TextEditingController();
  bool consent = false, busy = false;
  String gender = '';
  String dialCode = '+221';
  String cell = '';
  List<(String, String)> cells = const [];
  XFile? photo;

  @override
  void initState() {
    super.initState();
    if (widget.signUp) loadCells();
  }

  Future<void> loadCells() async {
    try {
      final rows = await db.rpc('cell_names') as List;
      if (mounted) {
        setState(() => cells = [for (final r in rows) (r['id'] as String, r['name'] as String)]);
      }
    } catch (e) {
      debugPrint('$e'); // Le choix de cellule est facultatif.
    }
  }

  @override
  void dispose() {
    for (final c in [name, phone, email, password, area]) {
      c.dispose();
    }
    super.dispose();
  }

  void say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (widget.signUp && !consent) return say(context.t.consentNeeded);
    setState(() => busy = true);
    final picture = photo; // L'écran change dès que le compte est créé.
    try {
      if (widget.signUp) {
        final result = await db.auth.signUp(
          email: email.text.trim(),
          password: temporaryPassword(),
          data: {
            'password_pending': true,
            'full_name': name.text.trim(),
            'phone': internationalNumber(dialCode, phone.text),
            'neighbourhood': area.text.trim(),
            'consent': true,
            if (gender.isNotEmpty) 'gender': gender,
            if (cell.isNotEmpty) 'wanted_cell': cell,
          },
        );
        if (result.session != null && picture != null) {
          try {
            await uploadPhoto(picture);
          } catch (e) {
            debugPrint('$e'); // La photo pourra être ajoutée dans les réglages.
          }
        }
        // Sans session (confirmation d'e-mail activée), on l'explique.
        if (result.session == null && mounted) say(context.t.pendingText);
      } else {
        await db.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      debugPrint(e.message);
      if (mounted) say(widget.signUp || e.code != 'invalid_credentials'
          ? authError(context, e)
          : context.t.badCredentials);
    } catch (e) {
      debugPrint('$e');
      if (mounted) say(context.t.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(TextEditingController c, String label,
          {TextInputType? type, bool secret = false, String? Function(String)? check}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          obscureText: secret,
          decoration: InputDecoration(labelText: label),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return context.t.required;
            return check?.call(v);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final up = widget.signUp;
    return Scaffold(
      appBar: AppBar(title: const Text('فتح الوهاب · Fathoul Wahab')),
      body: Form(
        key: form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Image.asset('assets/logo.png', height: 140),
          const SizedBox(height: 16),
          const LanguagePicker(),
          const SizedBox(height: 16),
          Text(up ? t.requestMembership : t.signIn,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          if (up) field(name, t.fullName),
          if (up)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PhoneField(
                  code: dialCode, number: phone, onCode: (v) => setState(() => dialCode = v)),
            ),
          field(email, t.email,
              type: TextInputType.emailAddress,
              check: (v) => v.contains('@') ? null : t.badEmail),
          if (!up) field(password, t.password, secret: true),
          if (up) field(area, t.neighbourhood),
          if (up)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GenderField(gender, onChanged: (v) => setState(() => gender = v)),
            ),
          if (up && cells.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: cell,
                isExpanded: true,
                decoration: InputDecoration(labelText: t.wantedCell),
                items: [
                  DropdownMenuItem(value: '', child: Text(t.none)),
                  for (final (id, label) in cells)
                    DropdownMenuItem(value: id, child: Text(label)),
                ],
                onChanged: (v) => setState(() => cell = v!),
              ),
            ),
          if (up)
            OutlinedButton.icon(
              icon: Icon(photo == null ? Icons.photo_camera : Icons.check),
              label: Text(t.photo),
              onPressed: () async {
                final file = await pickPhoto();
                if (file != null && mounted) setState(() => photo = file);
              },
            ),
          if (up)
            CheckboxListTile(
              value: consent,
              onChanged: (v) => setState(() => consent = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(t.consent),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(up ? t.send : t.signIn),
          ),
          TextButton(
            onPressed: () => context.go(up ? '/login' : '/signup'),
            child: Text(up ? t.haveAccount : t.requestMembership),
          ),
          if (!up)
            TextButton(onPressed: () => context.go('/forgot'), child: Text(t.forgot)),
        ]),
      ),
    );
  }
}

/// Réinitialisation par code reçu par e-mail (aucun lien à ouvrir).
class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});

  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  final email = TextEditingController();
  final code = TextEditingController();
  bool sent = false;

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(
        title: Text(t.changePassword),
        leading: BackButton(onPressed: () => context.go('/login')),
      ),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: t.email),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () async {
            try {
              await db.auth.resetPasswordForEmail(email.text.trim());
              if (mounted) setState(() => sent = true);
            } catch (e) {
              debugPrint('$e');
              if (context.mounted) show(context, authError(context, e));
            }
          },
          child: Text(t.sendCode),
        ),
        if (sent) ...[
          const SizedBox(height: 24),
          TextField(controller: code, decoration: InputDecoration(labelText: t.code)),
          const SizedBox(height: 12),
          NewPasswordForm(onSubmit: (value) async {
            // Le code ne sert qu'une fois : ne pas le revérifier après un premier succès.
            if (db.auth.currentSession == null) {
              await db.auth.verifyOTP(
                  email: email.text.trim(), token: code.text.trim(), type: OtpType.recovery);
            }
            await savePassword(value);
            if (context.mounted) context.go('/');
          }),
        ],
      ]),
    );
  }
}

void show(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> savePassword(String value) => db.auth.updateUser(
    UserAttributes(password: value, data: {'password_pending': false}));

/// Nouveau mot de passe, saisi deux fois.
class NewPasswordForm extends StatefulWidget {
  const NewPasswordForm({super.key, required this.onSubmit});
  final Future<void> Function(String) onSubmit;

  @override
  State<NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends State<NewPasswordForm> {
  final form = GlobalKey<FormState>();
  final password = TextEditingController();
  final again = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    password.dispose();
    again.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.onSubmit(password.text);
    } catch (e) {
      debugPrint('$e');
      if (mounted) show(context, authError(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Form(
      key: form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextFormField(
          controller: password,
          obscureText: true,
          decoration: InputDecoration(labelText: t.newPassword, helperText: t.shortPassword),
          validator: (v) => (v ?? '').length < 8 ? t.shortPassword : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: again,
          obscureText: true,
          decoration: InputDecoration(labelText: t.confirmPassword),
          validator: (v) => v != password.text ? t.passwordMismatch : null,
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: busy ? null : submit, child: Text(t.confirm)),
      ]),
    );
  }
}

/// Premier mot de passe après acceptation, ou changement depuis le profil.
class PasswordScreen extends StatelessWidget {
  const PasswordScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t.changePassword)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          NewPasswordForm(onSubmit: (value) async {
            await savePassword(value);
            if (!context.mounted) return;
            show(context, context.t.passwordSaved);
            context.canPop() ? context.pop() : context.go('/');
          }),
        ]),
      );
}

/// Écran d'un compte qui n'est pas encore (ou plus) accepté.
class StatusScreen extends ConsumerWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return Scaffold(
      body: SafeArea(
        child: Loaded<Profile?>(
          ref.watch(profileProvider),
          onRetry: () => ref.invalidate(profileProvider),
          (p) {
            final (title, text) = switch (p?.status) {
              'rejected' => (t.rejectedTitle, p?.rejectionReason ?? ''),
              'suspended' => (t.suspendedTitle, ''),
              _ => (t.pendingTitle, t.pendingText),
            };
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text(text, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(
                    onPressed: () => ref.invalidate(profileProvider), child: Text(t.refresh)),
                TextButton(onPressed: () => db.auth.signOut(), child: Text(t.signOut)),
                const SizedBox(height: 24),
                const LanguagePicker(),
              ]),
            );
          },
        ),
      ),
    );
  }
}
