import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'about.dart';
import 'common.dart';
import 'publications.dart';

/// Page du visiteur : présentation seulement, aucune donnée des membres.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Image.asset('assets/logo.png', height: 240),
          const SizedBox(height: 24),
          const LanguagePicker(),
          const SizedBox(height: 24),
          Text(t.welcomeText, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => context.go('/signup'), child: Text(t.requestMembership)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => context.go('/login'), child: Text(t.signIn)),
          const AboutTile(),
          const Publications(),
        ]),
      ),
    );
  }
}
