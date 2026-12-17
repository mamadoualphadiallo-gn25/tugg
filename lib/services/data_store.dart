import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/school_data.dart';

class DataStore {
  static Future<File> _dataFile() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File(directory.path + Platform.pathSeparator + 'bulletin-scolaire.json');
  }

  static Future<SchoolData?> load() async {
    final file = await _dataFile();
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      return SchoolData.fromJson(Map<String, dynamic>.from(decoded as Map));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(SchoolData data) async {
    final file = await _dataFile();
    final temp = File(file.path + '.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(data.toJson()));
    if (await file.exists()) await file.delete();
    await temp.rename(file.path);
  }

  static String exportJson(SchoolData data) => const JsonEncoder.withIndent('  ').convert(data.toJson());

  static SchoolData importJson(String source) =>
      SchoolData.fromJson(Map<String, dynamic>.from(jsonDecode(source) as Map));
}
