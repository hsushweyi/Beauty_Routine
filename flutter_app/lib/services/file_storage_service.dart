import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

/// NFR-4.1 (Sandboxed Directory) & NFR-5.2 (Export Directory):
/// ဓာတ်ပုံများ Public Gallery ထဲတွင် မပေါ်စေရန် ApplicationDocumentsDirectory/private_photos/
/// အတွင်း သိမ်းဆည်းပေးပြီး Relative Path ဖြင့် စီမံခန့်ခွဲသည့် Service ဖြစ်သည်။
class FileStorageService {
  static const String privatePhotosFolder = 'private_photos';
  static const String exportsFolder = 'exports';

  final Future<Directory> Function()? _baseDirProvider;

  FileStorageService({Future<Directory> Function()? baseDirProvider})
      : _baseDirProvider = baseDirProvider;

  Future<Directory> _getBaseDir() async {
    if (_baseDirProvider != null) {
      return _baseDirProvider();
    }
    return getApplicationDocumentsDirectory();
  }

  /// Sandboxed private_photos ဖိုဒါကို ရယူပြီး .nomedia ဖိုင် ဖန်တီးပေးသည်။
  Future<Directory> ensurePrivatePhotosDir() async {
    final base = await _getBaseDir();
    final dir = Directory('${base.path}${Platform.pathSeparator}$privatePhotosFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    // Android MediaScanner မှ Gallery ထဲသို့ မထည့်မိစေရန် .nomedia ဖန်တီးခြင်း
    final nomedia = File('${dir.path}${Platform.pathSeparator}.nomedia');
    if (!await nomedia.exists()) {
      await nomedia.create();
    }
    return dir;
  }

  /// Exported CSV / PDF ဖိုင်များ သိမ်းဆည်းရန် ဖိုဒါ ဖန်တီးပေးသည်။
  Future<Directory> ensureExportsDir() async {
    final base = await _getBaseDir();
    final dir = Directory('${base.path}${Platform.pathSeparator}$exportsFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Relative Path မှ Absolute File Path သို့ ပြောင်းလဲပေးသည်။
  Future<File> resolveRelativeFile(String relativePath) async {
    final base = await _getBaseDir();
    final normalized = relativePath.replaceAll('/', Platform.pathSeparator);
    return File('${base.path}${Platform.pathSeparator}$normalized');
  }

  /// Encrypted Byte များကို private_photos/ ထဲသို့ သိမ်းဆည်းပြီး Relative Path ပြန်ပေးသည်။
  Future<String> writePrivateBytes(String fileName, Uint8List bytes) async {
    final dir = await ensurePrivatePhotosDir();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return '$privatePhotosFolder/$fileName';
  }

  /// Relative Path မှ Encrypted Byte များကို ပြန်လည်ဖတ်ယူသည်။
  Future<Uint8List?> readPrivateBytes(String relativePath) async {
    final file = await resolveRelativeFile(relativePath);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  /// Private File ကို ဖျက်သိမ်းပေးသည်။
  Future<void> deletePrivateFile(String relativePath) async {
    final file = await resolveRelativeFile(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Export ဖိုင် (CSV / PDF) ကို exports/ ဖိုဒါထဲသို့ ရေးသားပေးသည်။
  Future<File> writeExportFile(String fileName, Uint8List bytes) async {
    final dir = await ensureExportsDir();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    return file.writeAsBytes(bytes, flush: true);
  }
}
