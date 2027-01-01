import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'announcements_screen.dart';
import 'commissions_screen.dart';
import 'offline_bar.dart';
import 'common.dart';
import 'home_screens.dart';
import 'members_screen.dart';
import 'notifications_screen.dart';
import 'planning_screen.dart';
import 'programs.dart';
import 'publications.dart';
import 'push.dart';
import 'voice.dart';

/// Relit les listes gardées en mémoire.
void reload(WidgetRef ref) {
  ref.invalidate(profileProvider);
  ref.invalidate(announcementsProvider);
  ref.invalidate(directoryProvider);
  ref.invalidate(allProfilesProvider);
  ref.invalidate(commissionsProvider);
  ref.invalidate(postsProvider);
  ref.invalidate(channelsProvider);
  ref.invalidate(clipsProvider);
  ref.invalidate(programsProvider);
}

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) startPush();
    saveLanguage();
  }

  /// La langue des e-mails et des notifications est celle de l'application.
  Future<void> saveLanguage() async {
    final id = db.auth.currentUser?.id;
    if (id == null) return;
    final code = ref.read(settingsProvider).locale.languageCode;
    try {
      await db.from('profiles').update({'lang': code}).eq('id', id);
    } catch (e) {
      debugPrint('$e'); // Hors connexion ou base pas à jour : sans gravité.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final unread = ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.where((n) => n['read_at'] == null)
            .length ??
        0;
    // Les notifications suivent la langue choisie.
    ref.listen(settingsProvider.select((s) => s.locale), (_, __) {
      startPush();
      saveLanguage();
    });
    // Petit message à l'écran quand une notification arrive.
    ref.listen(notificationsProvider, (before, after) {
      final old = before?.valueOrNull, now = after.valueOrNull;
      if (old == null || now == null || now.isEmpty) return;
      if (old.any((n) => n['id'] == now.first['id'])) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(notificationText(context, now.first))));
      ref.invalidate(announcementsProvider);
    });

    final titles = [t.home, t.announcements, t.planning, t.members, t.commissions];
    const pages = [
      HomeTab(), AnnouncementsTab(), PlanningTab(), MembersTab(), CommissionsTab(),
    ];
    const icons = [Icons.home, Icons.campaign, Icons.calendar_month, Icons.people, Icons.groups];
    // Le titre est relu à chaque affichage pour suivre un changement de langue.
    void open(Widget page, String Function(BuildContext) title) =>
        Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (c) => Scaffold(appBar: AppBar(title: Text(title(c))), body: page)));

    return Scaffold(
      appBar: AppBar(title: Text(titles[index]), actions: [
        PendingButton(onSent: () => reload(ref)),
        VoiceButtons(screenClips[index], key: ValueKey(index), compact: true),
        const EnablePushButton(),
        IconButton(
          tooltip: t.notifications,
          onPressed: () => open(const NotificationsList(), (c) => c.t.notifications),
          icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications)),
        ),
        IconButton(
          tooltip: t.settings,
          onPressed: () => open(const SettingsTab(), (c) => c.t.settings),
          icon: const Icon(Icons.settings),
        ),
      ]),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        selectedIndex: index,
        onDestinationSelected: (i) {
          // L'ancienne liste reste affichée pendant la mise à jour.
          reload(ref);
          setState(() => index = i);
        },
        destinations: [
          for (var i = 0; i < titles.length; i++)
            NavigationDestination(icon: Icon(icons[i]), label: titles[i]),
        ],
      ),
    );
  }
}
