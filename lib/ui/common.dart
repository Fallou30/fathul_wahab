import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../l10n/app_localizations.dart';

extension Tr on BuildContext {
  AppLocalizations get t => AppLocalizations.of(this);
}

/// Exécute une action et affiche un message si elle échoue.
Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.t.error;
  try {
    await action();
    return true;
  } catch (e) {
    debugPrint('$e');
    messenger.showSnackBar(SnackBar(content: Text(message)));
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
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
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
