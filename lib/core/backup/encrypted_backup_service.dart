import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/more/data/settings_repository.dart';
import '../database/app_database.dart';
import '../database/seed_data.dart';
import '../utils/normalization.dart';

/// Authenticated AES/HMAC-equivalent offline backup format (`MPOSBK1`):
/// `[7-byte magic] + [16-byte random salt] + [N-byte SHA256-CTR ciphertext] + [32-byte HMAC-SHA256]`
class EncryptedBackupService {
  const EncryptedBackupService();

  static const String _magic = 'MPOSBK1';
  static const int _saltLength = 16;
  static const int _macLength = 32;

  static Uint8List encryptBytes(Uint8List plain, String passphrase) {
    if (passphrase.isEmpty) {
      throw ArgumentError('Passphrase cannot be empty.');
    }
    final rnd = Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(_saltLength, (_) => rnd.nextInt(256)),
    );
    final encKey = _deriveKey(passphrase, salt, 'enc');
    final macKey = _deriveKey(passphrase, salt, 'mac');
    final cipher = _xorKeystream(plain, encKey, salt);

    final macInput = BytesBuilder(copy: false)
      ..add(utf8.encode(_magic))
      ..add(salt)
      ..add(cipher);
    final tag = Hmac(sha256, macKey).convert(macInput.toBytes()).bytes;

    final out = BytesBuilder(copy: false)
      ..add(utf8.encode(_magic))
      ..add(salt)
      ..add(cipher)
      ..add(tag);
    return out.toBytes();
  }

  static Uint8List decryptBytes(Uint8List encrypted, String passphrase) {
    if (passphrase.isEmpty) {
      throw ArgumentError('Passphrase cannot be empty.');
    }
    final magicBytes = utf8.encode(_magic);
    final minLen = magicBytes.length + _saltLength + _macLength;
    if (encrypted.length < minLen) {
      throw const FormatException('Invalid backup file.');
    }
    final header = utf8.decode(
      encrypted.sublist(0, magicBytes.length),
      allowMalformed: true,
    );
    if (header != _magic) {
      throw const FormatException('Unsupported backup header.');
    }

    final saltStart = magicBytes.length;
    final cipherStart = saltStart + _saltLength;
    final macStart = encrypted.length - _macLength;

    final salt = encrypted.sublist(saltStart, cipherStart);
    final cipher = encrypted.sublist(cipherStart, macStart);
    final actualMac = encrypted.sublist(macStart);

    final macKey = _deriveKey(passphrase, salt, 'mac');
    final expectedMac = Hmac(
      sha256,
      macKey,
    ).convert(encrypted.sublist(0, macStart)).bytes;

    if (!_constantTimeEquals(actualMac, expectedMac)) {
      throw const FormatException('Incorrect passphrase or corrupted backup.');
    }

    final encKey = _deriveKey(passphrase, salt, 'enc');
    return _xorKeystream(cipher, encKey, salt);
  }

  static List<int> _deriveKey(
    String passphrase,
    Uint8List salt,
    String purpose,
  ) {
    var digest = sha256.convert([
      ...utf8.encode(passphrase),
      ...salt,
      ...utf8.encode(purpose),
    ]).bytes;
    for (var i = 0; i < 1000; i++) {
      digest = sha256.convert([...digest, ...salt]).bytes;
    }
    return digest;
  }

  static Uint8List _xorKeystream(
    Uint8List input,
    List<int> key,
    Uint8List salt,
  ) {
    final output = Uint8List(input.length);
    var counter = 0;
    var offset = 0;
    while (offset < input.length) {
      final block = sha256.convert([
        ...key,
        ...salt,
        counter & 0xff,
        (counter >> 8) & 0xff,
        (counter >> 16) & 0xff,
        (counter >> 24) & 0xff,
      ]).bytes;
      for (
        var i = 0;
        i < block.length && offset < input.length;
        i++, offset++
      ) {
        output[offset] = input[offset] ^ block[i];
      }
      counter++;
    }
    return output;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  Future<String> exportLiveDatabaseEncrypted({
    required AppDatabase db,
    required SettingsRepository settings,
    required String passphrase,
    String? customOutputPath,
    Directory? tempDirectory,
  }) async {
    final tmpDir = tempDirectory ?? await getTemporaryDirectory();
    final snapPath = p.join(
      tmpDir.path,
      'pos_snapshot_${DateTime.now().millisecondsSinceEpoch}.sqlite',
    );
    final escapedPath = snapPath.replaceAll("'", "''");
    await db.customStatement("VACUUM INTO '$escapedPath'");
    final snapFile = File(snapPath);
    try {
      final plainBytes = await snapFile.readAsBytes();
      final encrypted = encryptBytes(plainBytes, passphrase);

      if (customOutputPath != null) {
        await File(customOutputPath).writeAsBytes(encrypted, flush: true);
        await settings.setSetting(
          SettingKeys.lastBackupAtUtc,
          utcNow().toIso8601String(),
        );
        return customOutputPath;
      }

      final uri = await FilePicker.saveFile(
        fileName:
            'market_pos_backup_${DateTime.now().toIso8601String().substring(0, 10)}.mposbk',
        bytes: encrypted,
      );
      if (uri == null) {
        throw StateError('Backup export cancelled.');
      }
      await settings.setSetting(
        SettingKeys.lastBackupAtUtc,
        utcNow().toIso8601String(),
      );
      return uri.toString();
    } finally {
      if (await snapFile.exists()) {
        await snapFile.delete();
      }
    }
  }

  Future<void> restoreEncryptedBytesToFile({
    required Uint8List encryptedBytes,
    required String passphrase,
    required String targetDbPath,
  }) async {
    final plain = decryptBytes(encryptedBytes, passphrase);
    const sqliteHeader = 'SQLite format 3\x00';
    if (plain.length < sqliteHeader.length ||
        utf8.decode(
              plain.sublist(0, sqliteHeader.length),
              allowMalformed: true,
            ) !=
            sqliteHeader) {
      throw const FormatException(
        'Decrypted file is not a valid SQLite database.',
      );
    }
    final target = File(targetDbPath);
    await target.parent.create(recursive: true);
    await target.writeAsBytes(plain, flush: true);
  }
}

final encryptedBackupServiceProvider = Provider<EncryptedBackupService>((ref) {
  return const EncryptedBackupService();
});

final isBackupOverdueProvider = Provider<bool>((ref) {
  final settings = ref.watch(allSettingsProvider).asData?.value;
  if (settings == null) return false;
  final raw = settings[SettingKeys.lastBackupAtUtc];
  if (raw == null || raw.isEmpty) return true;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return true;
  return utcNow().difference(parsed).inHours >= 24;
});
