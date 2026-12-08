import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_endpoints.dart';

/// NFR-4.1: Progress Photos များကို Public Gallery ထဲ မပေါ်စေရန်
/// ApplicationDocumentsDirectory/private_photos/ အတွင်း .nomedia နှင့်
/// AES-256 ကုဒ်ဝှက်စနစ်ဖြင့် သိမ်းဆည်းပေးသော Sandboxed File Service ဖြစ်သည်။
class SandboxFileService {
  final Future<Directory> Function() _documentsDirProvider;
  final SharedPreferences? _prefs;

  SandboxFileService({
    Future<Directory> Function()? documentsDirProvider,
    SharedPreferences? prefs,
  })  : _documentsDirProvider = documentsDirProvider ?? getApplicationDocumentsDirectory,
        _prefs = prefs;

  Future<Directory> _ensurePrivatePhotosDir() async {
    final docs = await _documentsDirProvider();
    final photosDir = Directory('${docs.path}${Platform.pathSeparator}private_photos');
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    // Android Gallery Indexer များ ဓာတ်ပုံကို Scan မဖတ်စေရန် .nomedia ဖန်တီးခြင်း
    final nomedia = File('${photosDir.path}${Platform.pathSeparator}.nomedia');
    if (!await nomedia.exists()) {
      await nomedia.writeAsString('');
    }
    return photosDir;
  }

  Future<Directory> ensureExportsDir() async {
    final docs = await _documentsDirProvider();
    final exportsDir = Directory('${docs.path}${Platform.pathSeparator}exports');
    if (!await exportsDir.exists()) {
      await exportsDir.create(recursive: true);
    }
    return exportsDir;
  }

  Future<enc.Key> _getOrCreateAesKey() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    var b64 = prefs.getString(StorageKeys.aesKeyB64);
    if (b64 == null || b64.isEmpty) {
      final random = Random.secure();
      final bytes = Uint8List.fromList(List<int>.generate(32, (_) => random.nextInt(256)));
      b64 = base64Encode(bytes);
      await prefs.setString(StorageKeys.aesKeyB64, b64);
    }
    return enc.Key.fromBase64(b64);
  }

  /// FR-3.1 & NFR-4.1: ဓာတ်ပုံ Bytes ကို AES-256 ဖြင့် Encrypt လုပ်ပြီး
  /// Sandboxed Folder ထဲသို့ သိမ်းဆည်းကာ Relative Path ပြန်ပေးသည်။
  Future<String> saveEncryptedPhoto(Uint8List plainBytes, {String? fileName}) async {
    final dir = await _ensurePrivatePhotosDir();
    final safeName = fileName ?? 'skin_${DateTime.now().toUtc().millisecondsSinceEpoch}.enc';
    final target = File('${dir.path}${Platform.pathSeparator}$safeName');

    final key = await _getOrCreateAesKey();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encryptBytes(plainBytes, iv: iv);

    // ရှေ့ဆုံး 16 bytes တွင် IV ကို တွဲသိမ်းပြီး ကျန် Bytes များကို Ciphertext အဖြစ် သိမ်းသည်
    final combined = Uint8List(16 + encrypted.bytes.length);
    combined.setRange(0, 16, iv.bytes);
    combined.setRange(16, combined.length, encrypted.bytes);
    await target.writeAsBytes(combined, flush: true);

    return 'private_photos/$safeName';
  }

  /// Source File မှ ဓာတ်ပုံကို ဖတ်၍ AES-256 Encrypt လုပ်သိမ်းဆည်းသည်။
  Future<String> importAndEncryptPhoto(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    return saveEncryptedPhoto(bytes);
  }

  /// Relative Path မှ Encrypted ဓာတ်ပုံကို ပြန်လည် Decrypt လုပ်၍ Memory Bytes ပြန်ပေးသည်။
  Future<Uint8List?> readDecryptedPhoto(String relativePath) async {
    final docs = await _documentsDirProvider();
    final normalized = relativePath.replaceAll('/', Platform.pathSeparator);
    final file = File('${docs.path}${Platform.pathSeparator}$normalized');
    if (!await file.exists()) return null;

    final combined = await file.readAsBytes();
    if (combined.length <= 16) return null;

    final iv = enc.IV(Uint8List.fromList(combined.sublist(0, 16)));
    final cipherBytes = Uint8List.fromList(combined.sublist(16));

    final key = await _getOrCreateAesKey();
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final decrypted = encrypter.decryptBytes(enc.Encrypted(cipherBytes), iv: iv);
    return Uint8List.fromList(decrypted);
  }

  /// Export ဖိုင် (CSV/PDF) ကို Sandboxed Exports Folder ထဲသို့ ရေးသားသိမ်းဆည်းသည်။
  Future<File> writeExportFile(String fileName, Uint8List bytes) async {
    final dir = await ensureExportsDir();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    return file.writeAsBytes(bytes, flush: true);
  }
}
