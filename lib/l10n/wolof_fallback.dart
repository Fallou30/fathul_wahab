import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Flutter ne traduit pas ses propres boutons système en wolof :
/// on emprunte le français pour ceux-là seulement.
class _Fallback<T> extends LocalizationsDelegate<T> {
  const _Fallback(this.source);
  final LocalizationsDelegate<T> source;

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'wo';

  @override
  Future<T> load(Locale locale) => source.load(const Locale('fr'));

  @override
  bool shouldReload(_Fallback<T> old) => false;

  @override
  Type get type => T;
}

const wolofFallbackDelegates = <LocalizationsDelegate<dynamic>>[
  _Fallback<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
  _Fallback<CupertinoLocalizations>(GlobalCupertinoLocalizations.delegate),
  _Fallback<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
];
