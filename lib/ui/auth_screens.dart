import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../phone.dart';
import 'common.dart';
import 'phone_field.dart';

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
  String dialCode = '+221';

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
    try {
      if (widget.signUp) {
        await db.auth.signUp(
          email: email.text.trim(),
          password: password.text,
          data: {
            'full_name': name.text.trim(),
            'phone': internationalNumber(dialCode, phone.text),
            'neighbourhood': area.text.trim(),
            'consent': true,
          },
        );
      } else {
        await db.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      }
    } on AuthException catch (e) {
      debugPrint(e.message);
      if (mounted) say(widget.signUp ? context.t.error : context.t.badCredentials);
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
          field(password, t.password,
              secret: true, check: (v) => up && v.length < 8 ? t.shortPassword : null),
          if (up) field(area, t.neighbourhood),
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
  final password = TextEditingController();
  bool sent = false;

  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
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
            final ok = await guard(
                context, () => db.auth.resetPasswordForEmail(email.text.trim()));
            if (ok && mounted) setState(() => sent = true);
          },
          child: Text(t.sendCode),
        ),
        if (sent) ...[
          const SizedBox(height: 24),
          TextField(controller: code, decoration: InputDecoration(labelText: t.code)),
          const SizedBox(height: 12),
          TextField(
            controller: password,
            obscureText: true,
            decoration: InputDecoration(labelText: t.newPassword, helperText: t.shortPassword),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              final ok = await guard(context, () async {
                if (password.text.length < 8) throw const AuthException('short');
                await db.auth.verifyOTP(
                    email: email.text.trim(), token: code.text.trim(), type: OtpType.recovery);
                await db.auth.updateUser(UserAttributes(password: password.text));
              });
              if (ok && context.mounted) context.go('/');
            },
            child: Text(t.confirm),
          ),
        ],
      ]),
    );
  }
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
