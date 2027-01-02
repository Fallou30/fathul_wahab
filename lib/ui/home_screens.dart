import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data.dart';
import '../dates.dart';
import 'announcements_screen.dart';
import 'attendance_screen.dart';
import 'about.dart';
import 'common.dart';
import 'lock.dart';
import 'money_screen.dart';
import 'notification_prefs.dart';
import 'notifications_screen.dart';
import 'obligations.dart';
import 'phone_field.dart';
import 'planning_screen.dart';
import 'profile.dart';
import 'programs.dart';
import 'publications.dart';
import 'reminders_screen.dart';
import 'role_cards.dart';
import 'tasks_screen.dart';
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
        final lang = Localizations.localeOf(context).languageCode;
        final theme = Theme.of(context);
        final now = DateTime.now();
        final dahiraToday = ref.watch(dahiraTodayProvider).valueOrNull ??
            now.weekday == ref.watch(dahiraDayProvider);
        final recent = (ref.watch(announcementsProvider).valueOrNull ?? const <Map<String, dynamic>>[])
            .where((a) => a['status'] == 'published' && !isImportant(a))
            .take(3)
            .toList();

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider);
            ref.invalidate(commissionsProvider);
            ref.invalidate(announcementsProvider);
            ref.invalidate(tasksProvider);
            ref.invalidate(postsProvider);
            ref.invalidate(obligationsProvider);
            ref.invalidate(channelsProvider);
            ref.invalidate(programsProvider);
            refreshMoney(ref);
          },
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0B4D2E), Color(0xFF1B7F4E)],
                      ),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: DefaultTextStyle.merge(
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                      child: Column(children: [
                        CircleAvatar(
                          radius: 47,
                          backgroundColor: const Color(0xFFE8C66A),
                          child: Avatar(me.photoPath, me.fullName, radius: 44),
                        ),
                        const SizedBox(height: 12),
                        Text(t.greeting),
                        Text(me.fullName,
                            style: theme.textTheme.titleLarge?.copyWith(color: Colors.white)),
                        if (me.adminTitle != null) Text(me.adminTitle!),
                        Text(formatDay(now, lang)),
                        if (dahiraToday)
                          Chip(
                            avatar: const Icon(Icons.event_available, size: 18),
                            label: Text(t.dahiraDay),
                          ),
                      ]),
                    ),
                  ),
                ),
                // Les programmes dont la date est connue passent en tête.
                const Programs(upcoming: true),
                const MyObligations(),
                const ImportantNews(),
                // Les présences ne se proposent que le jour du dahira, à ceux qui les prennent.
                if (dahiraToday && takesAttendance(ref, me))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: FilledButton.icon(
                      icon: const Icon(Icons.how_to_reg),
                      label: Text(t.attendance),
                      onPressed: () => openAttendance(context),
                    ),
                  ),
                const MoneyCard(),
                const NextHostingCard(),
                const SizedBox(height: 12),
                const MyTasksCard(),
                if (recent.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(t.announcements, style: theme.textTheme.titleMedium),
                  for (final a in recent)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.campaign_outlined),
                        title: Text(localized(a, 'title', lang)),
                        subtitle: Text(localized(a, 'body', lang),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => openAnnouncements(context),
                      ),
                    ),
                ],
                const AboutTile(),
                const Publications(),
                if (mine.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(t.myCommissions, style: theme.textTheme.titleMedium),
                ],
                for (final c in mine)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.groups),
                      title: Text(c.label(lang)),
                      subtitle: Text(roleNames[c.roles[me.id]]!),
                    ),
                  ),
                const Programs(upcoming: false),
              ]),
        );
      },
    );
  }
}

bool takesAttendance(WidgetRef ref, Profile me) =>
    managesAttendance(me) ||
    (ref.watch(takersProvider).valueOrNull?.contains(me.id) ?? false) ||
    (ref.watch(cellsProvider).valueOrNull ?? const <Cell>[]).any((c) => c.leaderId == me.id);

void openAttendance(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (c) => Scaffold(
            appBar: AppBar(title: Text(c.t.attendance)), body: const AttendanceScreen())));

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = ref.watch(settingsProvider).theme;
    final scale = ref.watch(settingsProvider).scale;
    final me = ref.watch(profileProvider).valueOrNull;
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
      Text(t.textSize, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<double>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 0.9, label: Text('A', style: TextStyle(fontSize: 12))),
          ButtonSegment(value: 1, label: Text('A', style: TextStyle(fontSize: 16))),
          ButtonSegment(value: 1.2, label: Text('A', style: TextStyle(fontSize: 20))),
          ButtonSegment(value: 1.4, label: Text('A', style: TextStyle(fontSize: 24))),
        ],
        selected: {scale},
        onSelectionChanged: (s) => ref.read(settingsProvider.notifier).setScale(s.first),
      ),
      const SizedBox(height: 24),
      if (me != null) ...[
        Text(t.myProfile, style: Theme.of(context).textTheme.titleMedium),
        MyProfileCard(me, key: ValueKey(me.id)),
        MyPhoneCard(me.phone),
        const RoleCards(),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.checklist),
            title: Text(t.tasks),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (c) =>
                    Scaffold(appBar: AppBar(title: Text(c.t.tasks)), body: const TasksList()))),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.payments),
            title: Text(t.money),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const Locked(MoneyScreen()))),
          ),
        ),
        if (takesAttendance(ref, me))
          Card(
            child: ListTile(
              leading: const Icon(Icons.how_to_reg),
              title: Text(t.attendance),
              onTap: () => openAttendance(context),
            ),
          ),
      ],
      const NotificationPrefsCard(),
      const HostPreferenceCard(),
      const ReminderVoices(),
      if (me != null && (me.can('manage_announcements') || me.has('dieuwrigne')))
        Card(
          child: ListTile(
            leading: const Icon(Icons.alarm),
            title: Text(t.reminders),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (c) => Scaffold(
                    appBar: AppBar(title: Text(c.t.reminders)), body: const ReminderRules()))),
          ),
        ),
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
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: () => showAboutDialog(
          context: context,
          applicationName: 'Fathoul Wahab',
          applicationVersion: const String.fromEnvironment('APP_VERSION'),
          children: [Text(t.privacy)],
        ),
        icon: const Icon(Icons.info_outline),
        label: Text(t.about),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
        onPressed: () => deleteMyAccount(context),
        icon: const Icon(Icons.delete_forever),
        label: Text(t.deleteAccount),
      ),
    ]);
  }
}
