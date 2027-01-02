import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../offline.dart';
import '../l10n/app_localizations.dart';

extension Tr on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
}

/// Échec dû au réseau (ou envoi trop lourd à garder dans le navigateur).
bool isNetworkError(Object e) => RegExp('SocketException|ClientException|TimeoutException|'
        'Failed host lookup|Failed to fetch|XMLHttpRequest|AuthRetryableFetch|stockage plein')
    .hasMatch('$e');

/// Exécute une action et affiche un message si elle échoue.
Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.t.error, noNetwork = context.t.checkConnection;
  final before = offlineState.pending;
  try {
    await action();
    // Gardé pour plus tard : l'horloge le confirme, comme sur WhatsApp.
    if (offlineState.pending > before) {
      messenger.showSnackBar(const SnackBar(
          duration: Duration(seconds: 2), content: Icon(Icons.schedule, color: Colors.white70)));
    }
    return true;
  } catch (e) {
    debugPrint('$e');
    messenger.showSnackBar(SnackBar(content: Text(isNetworkError(e) ? noNetwork : message)));
    return false;
  }
}

class Loaded<T> extends StatelessWidget {
  const Loaded(this.value, this.builder, {super.key, required this.onRetry});
  final AsyncValue<T> value;
  final Widget Function(T) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => value.when(
        skipLoadingOnReload: true,
        // Une mise à jour ratée laisse l'ancienne liste à l'écran.
        skipError: true,
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        // Sans réseau : rien d'alarmant, on réessaie tout seul.
        error: (e, _) => isNetworkError(e)
            ? _Later(onRetry)
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(context.t.error, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: onRetry, child: Text(context.t.refresh)),
                  ]),
                ),
              ),
      );
}

class LanguagePicker extends ConsumerWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'fr', label: Text('Français')),
          ButtonSegment(value: 'ar', label: Text('العربية')),
          ButtonSegment(value: 'wo', label: Text('Wolof')),
        ],
        selected: {ref.watch(settingsProvider).locale.languageCode},
        onSelectionChanged: (s) => ref.read(settingsProvider.notifier).setLocale(s.first),
      );
}

Future<bool> confirm(BuildContext context, String action) async =>
    await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text('$action ?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(MaterialLocalizations.of(c).cancelButtonLabel)),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
              ],
            )) ??
    false;

class _Later extends StatefulWidget {
  const _Later(this.retry);
  final VoidCallback retry;

  @override
  State<_Later> createState() => _LaterState();
}

class _LaterState extends State<_Later> {
  late final Timer timer = Timer.periodic(const Duration(seconds: 10), (_) => widget.retry());

  @override
  void initState() {
    super.initState();
    timer.isActive;
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
