import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/more/data/settings_repository.dart';
import '../database/database_provider.dart';
import '../database/seed_data.dart';

enum PrinterConnectionType {
  none('none'),
  network('network'),
  devicePath('device_path');

  const PrinterConnectionType(this.key);
  final String key;

  static PrinterConnectionType fromKey(String? raw) {
    for (final v in PrinterConnectionType.values) {
      if (v.key == raw) return v;
    }
    return PrinterConnectionType.none;
  }
}

@immutable
class PrinterSettings {
  const PrinterSettings({
    this.shopName = 'Fresh Mini-Market',
    this.shopSubtitle = 'Grocery & Daily Needs',
    this.receiptFooter = 'Thank you for shopping with us!',
    this.showQr = true,
    this.connectionType = PrinterConnectionType.none,
    this.host = '192.168.1.100',
    this.port = 9100,
    this.devicePath = '',
    this.openCashDrawerOnCash = true,
  });

  final String shopName;
  final String shopSubtitle;
  final String receiptFooter;
  final bool showQr;
  final PrinterConnectionType connectionType;
  final String host;
  final int port;
  final String devicePath;
  final bool openCashDrawerOnCash;
}

final printerSettingsProvider = Provider<PrinterSettings>((ref) {
  final settings = ref.watch(allSettingsProvider).asData?.value ?? const {};
  return PrinterSettings(
    shopName: settings[SettingKeys.shopName] ?? 'Fresh Mini-Market',
    shopSubtitle: settings[SettingKeys.shopSubtitle] ?? '',
    receiptFooter:
        settings[SettingKeys.receiptFooter] ??
        'Thank you for shopping with us!',
    showQr: (settings[SettingKeys.receiptShowQr] ?? 'true') == 'true',
    connectionType: PrinterConnectionType.fromKey(
      settings[SettingKeys.printerType],
    ),
    host: settings[SettingKeys.printerHost] ?? '192.168.1.100',
    port: int.tryParse(settings[SettingKeys.printerPort] ?? '') ?? 9100,
    devicePath: settings[SettingKeys.printerDevicePath] ?? '',
    openCashDrawerOnCash:
        (settings[SettingKeys.openCashDrawerOnCash] ?? 'true') == 'true',
  );
});

Future<void> savePrinterSettings(
  SettingsRepository repo,
  PrinterSettings next,
) async {
  await repo.setSetting(SettingKeys.shopName, next.shopName);
  await repo.setSetting(SettingKeys.shopSubtitle, next.shopSubtitle);
  await repo.setSetting(SettingKeys.receiptFooter, next.receiptFooter);
  await repo.setSetting(SettingKeys.receiptShowQr, next.showQr.toString());
  await repo.setSetting(SettingKeys.printerType, next.connectionType.key);
  await repo.setSetting(SettingKeys.printerHost, next.host);
  await repo.setSetting(SettingKeys.printerPort, next.port.toString());
  await repo.setSetting(SettingKeys.printerDevicePath, next.devicePath);
  await repo.setSetting(
    SettingKeys.openCashDrawerOnCash,
    next.openCashDrawerOnCash.toString(),
  );
}

final shopSettingsMapProvider = Provider<Map<String, String>>((ref) {
  ref.watch(databaseSeedProvider);
  return ref.watch(allSettingsProvider).asData?.value ?? const {};
});
