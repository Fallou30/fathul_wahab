import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data.dart';
import 'common.dart';
import 'notification_prefs.dart';
import 'phone_field.dart';
import 'planning_screen.dart';
import 'role_cards.dart';
import 'voice.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final me = ref.watch(profileProvider).valueOrNull;
    if (me == null) return const Center(child: CircularProgressIndicator());
    return Loaded<List<Commission>>(
      ref.watch(commissionsProvider),
      onRetry: () => ref.invalidate(commissionsProvider),
      (commissions) {
        final mine = commissions.where((c) => c.roles.containsKey(me.id)).toList();
        final roleNames = {'head': t.head, 'deputy': t.deputy, 'member': t.member};
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text(t.greeting),
          Text(me.fullName, style: Theme.of(context).textTheme.headlineMedium),
          if (me.adminTitle != null) Text(me.adminTitle!),
          const NextHostingCard(),
          const SizedBox(height: 16),
          Text(t.myCommissions, style: Theme.of(context).textTheme.titleMedium),
          if (mine.isEmpty) ListTile(title: Text(t.none)),
          for (final c in mine)
            Card(
              child: ListTile(title: Text(c.label(Localizations.localeOf(context).languageCode)), subtitle: Text(roleNames[c.roles[me.id]]!)),
            ),
          const SizedBox(height: 16),
          const RoleCards(),
        ]);
      },
    );
  }
}

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = ref.watch(settingsProvider).theme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(t.language, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      const LanguagePicker(),
      const SizedBox(height: 24),
      Text(t.theme, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      DropdownButtonFormField<ThemeMode>(
        initialValue: theme,
        items: [
          DropdownMenuItem(value: ThemeMode.system, child: Text(t.themeSystem)),
          DropdownMenuItem(value: ThemeMode.light, child: Text(t.themeLight)),
          DropdownMenuItem(value: ThemeMode.dark, child: Text(t.themeDark)),
        ],
        onChanged: (m) => ref.read(settingsProvider.notifier).setTheme(m!),
      ),
      const SizedBox(height: 24),
      if (ref.watch(profileProvider).valueOrNull case final me?) MyPhoneCard(me.phone),
      const NotificationPrefsCard(),
      const HostPreferenceCard(),
      const ReminderVoices(),
      const SizedBox(height: 32),
      OutlinedButton.icon(
        onPressed: () => context.push('/password'),
        icon: const Icon(Icons.lock_outline),
        label: Text(t.changePassword),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () => db.auth.signOut(),
        icon: const Icon(Icons.logout),
        label: Text(t.signOut),
      ),
    ]);
  }
}
