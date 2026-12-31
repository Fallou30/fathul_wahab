import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data.dart';
import 'offline.dart';

// Fournies à la compilation avec --dart-define. La clé « anon » est publique :
// la protection des données vient des règles de la base.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    runApp(const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('SUPABASE_URL / SUPABASE_ANON_KEY manquantes')),
      ),
    ));
    return;
  }
  await Supabase.initialize(
      url: supabaseUrl, publishableKey: supabaseAnonKey, httpClient: OfflineClient());
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [prefsProvider.overrideWithValue(prefs)],
    child: const App(),
  ));
}
