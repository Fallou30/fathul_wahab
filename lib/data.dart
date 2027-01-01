import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'files.dart';

SupabaseClient get db => Supabase.instance.client;

class Profile {
  Profile(Map<String, dynamic> m)
      : id = m['id'] as String,
        fullName = (m['full_name'] ?? '') as String,
        phone = (m['phone'] ?? '') as String,
        email = (m['email'] ?? '') as String,
        neighbourhood = (m['neighbourhood'] ?? '') as String,
        status = (m['status'] ?? 'accepted') as String,
        rejectionReason = m['rejection_reason'] as String?,
        isSuperAdmin = (m['is_super_admin'] ?? false) as bool,
        adminTitle = m['admin_title'] as String?,
        permissions = List<String>.from((m['permissions'] ?? const []) as List),
        duties = List<String>.from((m['duties'] ?? const []) as List),
        cellId = m['cell_id'] as String?,
        notifyPush = (m['notify_push'] ?? true) as bool,
        notifyEmail = (m['notify_email'] ?? false) as bool,
        photoPath = m['photo_path'] as String?,
        phoneVisible = (m['phone_visible'] ?? false) as bool,
        wantedCell = m['wanted_cell'] as String?,
        gender = (m['gender'] ?? '') as String;

  final String id, fullName, phone, email, neighbourhood, status;
  final String? rejectionReason, adminTitle;
  final bool isSuperAdmin;
  final List<String> permissions, duties;
  final String? cellId;
  final bool notifyPush, notifyEmail, phoneVisible;
  final String? photoPath, wantedCell;
  final String gender;

  bool get accepted => status == 'accepted';
  bool can(String p) => accepted && (isSuperAdmin || permissions.contains(p));
  bool has(String duty) => accepted && duties.contains(duty);
}

class Commission {
  Commission(Map<String, dynamic> m)
      : id = m['id'] as String,
        name = m['name'] as String,
        key = m['key'] as String?,
        nameAr = m['name_ar'] as String?,
        nameWo = m['name_wo'] as String?,
        roles = {
          for (final r in (m['commission_members'] ?? const []) as List)
            (r as Map)['member_id'] as String: r['role'] as String,
        };

  final String id, name;
  final String? key, nameAr, nameWo;

  String label(String lang) =>
      (lang == 'ar' ? nameAr : lang == 'wo' ? nameWo : null) ?? name;

  /// identifiant du membre -> head, deputy ou member
  final Map<String, String> roles;
}

/// Identifiant du compte connecté. La session est conservée sur l'appareil.
final userIdProvider = StreamProvider<String?>(
  (ref) => db.auth.onAuthStateChange.map((e) => e.session?.user.id).distinct(),
);

/// Compte en cours : les listes gardées sont vidées quand il change.
final accountProvider = Provider<String?>(
  (ref) => ref.watch(userIdProvider).valueOrNull ?? db.auth.currentUser?.id,
);

final profileProvider = FutureProvider<Profile?>((ref) async {
  // Au démarrage, la session enregistrée est lue avant le premier événement.
  final id = ref.watch(userIdProvider).valueOrNull ?? db.auth.currentUser?.id;
  if (id == null) return null;
  return Profile(await db.from('profiles').select().eq('id', id).single());
});

/// Toutes les fiches (réservé aux administrateurs par la base).
final allProfilesProvider = FutureProvider<List<Profile>>((ref) async {
  ref.watch(accountProvider);
  final rows = await db.from('profiles').select().order('full_name', ascending: true);
  final list = rows.map(Profile.new).toList();
  prefetch('avatars', list.map((p) => p.photoPath), fileBytes);
  return list;
});

/// Annuaire sans coordonnées privées.
final directoryProvider = FutureProvider<List<Profile>>((ref) async {
  ref.watch(accountProvider);
  final rows = await db.rpc('member_directory') as List;
  final list = rows.map((r) => Profile(Map<String, dynamic>.from(r as Map))).toList();
  prefetch('avatars', list.map((p) => p.photoPath), fileBytes);
  return list;
});

final commissionsProvider = FutureProvider<List<Commission>>((ref) async {
  ref.watch(accountProvider);
  final rows = await db
      .from('commissions')
      .select('id, name, key, name_ar, name_wo, commission_members(member_id, role)')
      .order('name', ascending: true);
  return rows.map(Commission.new).toList();
});

class Cell {
  Cell(Map<String, dynamic> m)
      : id = m['id'] as String,
        name = m['name'] as String,
        leaderId = m['leader_id'] as String?;

  final String id, name;
  final String? leaderId;
}

final cellsProvider = FutureProvider.autoDispose<List<Cell>>((ref) async {
  final rows = await db.from('cells').select().order('name', ascending: true);
  return rows.map(Cell.new).toList();
});

/// Membres des cellules dont je suis responsable, avec leur téléphone.
final myCellMembersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await db.rpc('my_cell_members') as List;
  return rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();
});

class Settings {
  const Settings(this.locale, this.theme, this.scale);
  final Locale locale;
  final ThemeMode theme;

  /// Taille du texte, en plus du réglage du téléphone.
  final double scale;
}

class SettingsNotifier extends StateNotifier<Settings> {
  SettingsNotifier(this.prefs)
      : super(Settings(
          Locale(prefs.getString('locale') ?? 'fr'),
          ThemeMode.values[prefs.getInt('theme') ?? 0],
          prefs.getDouble('scale') ?? 1,
        ));

  final SharedPreferences prefs;

  void setLocale(String code) {
    prefs.setString('locale', code);
    state = Settings(Locale(code), state.theme, state.scale);
  }

  void setTheme(ThemeMode mode) {
    prefs.setInt('theme', mode.index);
    state = Settings(state.locale, mode, state.scale);
  }

  void setScale(double scale) {
    prefs.setDouble('scale', scale);
    state = Settings(state.locale, state.theme, scale);
  }
}

final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

final settingsProvider = StateNotifierProvider<SettingsNotifier, Settings>(
  (ref) => SettingsNotifier(ref.watch(prefsProvider)),
);
