import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Provides RTL [WidgetsLocalizations] and Material/Cupertino fallbacks
/// for Sorani Kurdish (`ckb`), which is not bundled in Flutter's default
/// global localizations.
class CkbWidgetsLocalizations extends DefaultWidgetsLocalizations {
  const CkbWidgetsLocalizations();

  @override
  TextDirection get textDirection => TextDirection.rtl;

  static const LocalizationsDelegate<WidgetsLocalizations> delegate =
      _CkbWidgetsLocalizationsDelegate();
}

class _CkbWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const _CkbWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ckb';

  @override
  Future<WidgetsLocalizations> load(Locale locale) {
    return SynchronousFuture<WidgetsLocalizations>(
      const CkbWidgetsLocalizations(),
    );
  }

  @override
  bool shouldReload(_CkbWidgetsLocalizationsDelegate old) => false;
}

class CkbMaterialLocalizations extends DefaultMaterialLocalizations {
  const CkbMaterialLocalizations();

  static const LocalizationsDelegate<MaterialLocalizations> delegate =
      _CkbMaterialLocalizationsDelegate();
}

class _CkbMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _CkbMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ckb';

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    return SynchronousFuture<MaterialLocalizations>(
      const CkbMaterialLocalizations(),
    );
  }

  @override
  bool shouldReload(_CkbMaterialLocalizationsDelegate old) => false;
}

class CkbCupertinoLocalizations extends DefaultCupertinoLocalizations {
  const CkbCupertinoLocalizations();

  static const LocalizationsDelegate<CupertinoLocalizations> delegate =
      _CkbCupertinoLocalizationsDelegate();
}

class _CkbCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CkbCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ckb';

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    return SynchronousFuture<CupertinoLocalizations>(
      const CkbCupertinoLocalizations(),
    );
  }

  @override
  bool shouldReload(_CkbCupertinoLocalizationsDelegate old) => false;
}
