import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'common.dart';
import 'commissions_screen.dart';
import 'members_screen.dart';
import 'role_cards.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final titles = [t.home, t.members, t.commissions, t.settings];
    const pages = [HomeTab(), MembersTab(), CommissionsTab(), SettingsTab()];
    const icons = [Icons.home, Icons.people, Icons.groups, Icons.settings];
    return Scaffold(
      appBar: AppBar(title: Text(titles[index])),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: [
          for (var i = 0; i < 4; i++)
            NavigationDestination(icon: Icon(icons[i]), label: titles[i]),
        ],
      ),
    );
  }
}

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
          const SizedBox(height: 16),
          Text(t.myCommissions, style: Theme.of(context).textTheme.titleMedium),
          if (mine.isEmpty) ListTile(title: Text(t.none)),
          for (final c in mine)
            Card(
              child: ListTile(title: Text(c.name), subtitle: Text(roleNames[c.roles[me.id]]!)),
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
      const SizedBox(height: 32),
      OutlinedButton.icon(
        onPressed: () => db.auth.signOut(),
        icon: const Icon(Icons.logout),
        label: Text(t.signOut),
      ),
    ]);
  }
}
