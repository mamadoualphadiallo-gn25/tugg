import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../models/school_data.dart';

class WorkbookImportResult {
  WorkbookImportResult(this.data, this.sourceSheets, this.gradeCounts);
  final SchoolData data;
  final List<String> sourceSheets;
  final Map<String, int> gradeCounts;
  int get studentCount => data.students.length;
  int get subjectCount => data.subjects.length;
  int get gradeCount => gradeCounts.values.fold<int>(0, (total, count) => total + count);
  List<String> get emptyGradeSheets => gradeCounts.entries.where((entry) => entry.value == 0).map((entry) => entry.key).toList();
}

class WorkbookImporter {
  static const Map<String, String> _months = <String, String>{
    'septembre': 'Septembre', 'octobre': 'Octobre', 'novembre': 'Novembre',
    'decembre': 'Décembre', 'janvier': 'Janvier', 'fevrier': 'Février',
    'mars': 'Mars', 'avril': 'Avril', 'mai': 'Mai', 'juin': 'Juin',
  };

  static WorkbookImportResult parse(List<int> bytes) {
    if (bytes.isEmpty) throw const FormatException('Le fichier sélectionné est vide.');
    final workbook = _XlsxWorkbook.read(bytes);
    final data = SchoolData(students: <Student>[], subjects: <Subject>[], grades: <GradeRecord>[]);
    final settings = _findSheet(workbook, 'parametre');
    final roster = _findSheet(workbook, 'inscription') ?? _findRosterSheet(workbook);
    if (roster == null) {
      throw const FormatException('Aucune feuille avec Matricule, Nom et Prénom n’a été trouvée.');
    }

    _readProfile(data.profile, settings, roster);
    final headerRow = _findHeaderRow(roster);
    final registrationColumn = _headerColumn(roster, headerRow, const <String>['matricule'], fallback: 2);
    final lastNameColumn = _headerColumn(roster, headerRow, const <String>['nom de famille', 'nom'], fallback: 3);
    final firstNameColumn = _headerColumn(roster, headerRow, const <String>['prenom'], fallback: 4);
    final sexColumn = _headerColumn(roster, headerRow, const <String>['sexe', 'genre'], fallback: 5);
    final birthDateColumn = _headerColumn(roster, headerRow, const <String>['date de naissance', 'nee le', 'naissance'], fallback: 6);
    final birthPlaceColumn = _headerColumn(roster, headerRow, const <String>['lieu de naissance'], fallback: 7);
    final guardianColumn = _headerColumn(roster, headerRow, const <String>['parent tuteur', 'parent', 'tuteur'], fallback: 8);
    final phoneColumn = _headerColumn(roster, headerRow, const <String>['telephone', 'tel parent', 'contact'], fallback: 9);
    final observationsColumn = _headerColumn(roster, headerRow, const <String>['observations', 'observation', 'remarques'], fallback: 10);

    final rosterRows = <int, Student>{};
    final byRegistration = <String, Student>{};
    for (var row = headerRow + 1; row <= roster.maxRows; row++) {
      final registration = _text(roster, row, registrationColumn);
      final lastName = _text(roster, row, lastNameColumn);
      final firstName = _text(roster, row, firstNameColumn);
      if (lastName.isEmpty && firstName.isEmpty) continue;
      final student = Student(
        id: 'xlsx-row-' + row.toString(),
        registrationNumber: registration,
        lastName: lastName,
        firstName: firstName,
        sex: _text(roster, row, sexColumn),
        birthDate: _date(_text(roster, row, birthDateColumn)),
        birthPlace: _text(roster, row, birthPlaceColumn),
        guardianName: _text(roster, row, guardianColumn),
        guardianPhone: _text(roster, row, phoneColumn),
        observations: _text(roster, row, observationsColumn),
      );
      data.students.add(student);
      rosterRows[row] = student;
      if (registration.isNotEmpty) byRegistration[_registrationKey(registration)] = student;
    }
    if (data.students.isEmpty) {
      throw const FormatException('La feuille d’inscription a été trouvée, mais aucun élève n’a été reconnu.');
    }

    if (settings != null) {
      for (var row = 10; row <= 21; row++) {
        final name = _text(settings, row, 1);
        if (name.isEmpty) continue;
        final coefficient = _number(settings, row, 2) ?? 1;
        data.subjects.add(Subject(
          name: name,
          coefficient: coefficient > 0 ? coefficient : 1,
          order: data.subjects.length + 1,
        ));
      }
    }

    final subjectsByName = <String, Subject>{
      for (final subject in data.subjects) _normalize(subject.name): subject,
    };
    final sourceSheets = <String>[];
    final gradeCounts = <String, int>{};
    for (final sheet in workbook.sheets.values) {
      final month = _months[_normalize(sheet.name)];
      if (month == null) continue;
      sourceSheets.add(sheet.name);
      gradeCounts[month] = 0;

      final columns = <int, Subject>{};
      for (var column = 6; column <= 17 && column <= sheet.maxColumns; column++) {
        final name = _text(sheet, 5, column);
        if (name.isEmpty) continue;
        var subject = subjectsByName[_normalize(name)];
        final coefficient = _number(sheet, 4, column);
        if (subject == null) {
          if (coefficient != null && coefficient <= 0) continue;
          subject = Subject(name: name, coefficient: coefficient ?? 1, order: data.subjects.length + 1);
          data.subjects.add(subject);
          subjectsByName[_normalize(name)] = subject;
        } else if (coefficient != null && coefficient > 0) {
          subject.coefficient = coefficient;
        }
        columns[column] = subject;
      }

      for (var row = 6; row <= sheet.maxRows; row++) {
        final registration = _text(sheet, row, 2);
        final studentByRegistration = registration.isNotEmpty
            ? byRegistration[_registrationKey(registration)]
            : null;
        // Workbook monthly sheets preserve roster row order; row fallback handles numeric IDs
        // whose display formatting differs between sheets (for example 001 and 1).
        final student = studentByRegistration ?? rosterRows[row];
        if (student == null) continue;
        for (final entry in columns.entries) {
          final score = _number(sheet, row, entry.key);
          if (score == null || score < 0 || score > 20) continue;
          data.grades.add(GradeRecord(
            studentId: student.id,
            subjectId: entry.value.id,
            period: month,
            score: score,
          ));
          gradeCounts[month] = (gradeCounts[month] ?? 0) + 1;
        }
      }
    }

    if (sourceSheets.isEmpty) {
      throw const FormatException('Aucune feuille mensuelle de notes reconnue.');
    }
    return WorkbookImportResult(data, sourceSheets, gradeCounts);
  }

  static _XlsxSheet? _findSheet(_XlsxWorkbook workbook, String name) {
    for (final sheet in workbook.sheets.values) {
      if (_normalize(sheet.name) == name) return sheet;
    }
    return null;
  }

  static _XlsxSheet? _findRosterSheet(_XlsxWorkbook workbook) {
    for (final sheet in workbook.sheets.values) {
      if (_months.containsKey(_normalize(sheet.name))) continue;
      for (var row = 1; row <= 15 && row <= sheet.maxRows; row++) {
        if (_isRosterHeader(sheet, row)) return sheet;
      }
    }
    return null;
  }

  static int _findHeaderRow(_XlsxSheet sheet) {
    for (var row = 1; row <= 20 && row <= sheet.maxRows; row++) {
      if (_isRosterHeader(sheet, row)) return row;
    }
    return 5;
  }

  static bool _isRosterHeader(_XlsxSheet sheet, int row) {
    final columns = <String, int>{};
    for (var column = 1; column <= sheet.maxColumns && column <= 14; column++) {
      final header = _normalize(_text(sheet, row, column));
      if (header == 'matricule') columns['matricule'] = column;
      if (header == 'nom') columns['nom'] = column;
      if (header == 'prenom') columns['prenom'] = column;
    }
    return columns.length == 3 && columns.values.toSet().length == 3;
  }

  static int _headerColumn(_XlsxSheet sheet, int row, List<String> aliases, {required int fallback}) {
    for (var column = 1; column <= sheet.maxColumns; column++) {
      final header = _normalize(_text(sheet, row, column));
      if (aliases.any((alias) => header == alias)) return column;
    }
    for (var column = 1; column <= sheet.maxColumns; column++) {
      final header = _normalize(_text(sheet, row, column));
      if (aliases.any((alias) => header.contains(alias))) return column;
    }
    return fallback;
  }

  static void _readProfile(SchoolProfile profile, _XlsxSheet? settings, _XlsxSheet roster) {
    if (settings != null) {
      final school = _setting(settings, const <String>['ecole', 'nom de lecole']);
      final className = _setting(settings, const <String>['classe']);
      final year = _setting(settings, const <String>['annee scolaire']);
      final teacher = _setting(settings, const <String>['titulaire de la classe', 'titulaire']);
      if (school.isNotEmpty) profile.schoolName = school;
      if (className.isNotEmpty) profile.className = className;
      if (year.isNotEmpty) profile.schoolYear = year;
      if (teacher.isNotEmpty) profile.classTeacher = teacher;

      final threshold = _number(settings, 25, 2);
      if (threshold != null && threshold >= 0 && threshold <= 20) profile.passThreshold = threshold;
      final passDecision = _text(settings, 26, 2);
      final failDecision = _text(settings, 27, 2);
      final annualPassDecision = _text(settings, 28, 2);
      final annualFailDecision = _text(settings, 29, 2);
      if (passDecision.isNotEmpty) profile.passDecision = passDecision;
      if (failDecision.isNotEmpty) profile.failDecision = failDecision;
      if (annualPassDecision.isNotEmpty) profile.annualPassDecision = annualPassDecision;
      if (annualFailDecision.isNotEmpty) profile.annualFailDecision = annualFailDecision;

      final rules = <MentionRule>[];
      for (var row = 33; row <= 42; row++) {
        final label = _text(settings, row, 1);
        final minimum = _number(settings, row, 2);
        if (label.isEmpty || minimum == null || minimum < 0 || minimum > 20) continue;
        rules.add(MentionRule(label: label, minimum: minimum));
      }
      if (rules.isNotEmpty) {
        rules.sort((a, b) => a.minimum.compareTo(b.minimum));
        profile.mentionRules = rules;
      }
    }

    final fallback = _text(roster, 2, 1);
    final match = RegExp(
      r'(?:É|E)cole\s*:\s*(.*?)\s*\|\s*Classe\s*:\s*(.*?)\s*\|\s*(?:Année|Annee) scolaire\s*:\s*(.*)',
      caseSensitive: false,
    ).firstMatch(fallback);
    if (match != null) {
      final school = match.group(1)?.trim() ?? '';
      final className = match.group(2)?.trim() ?? '';
      final year = match.group(3)?.trim() ?? '';
      if (school.isNotEmpty) profile.schoolName = school;
      if (className.isNotEmpty) profile.className = className;
      if (year.isNotEmpty) profile.schoolYear = year;
    }
  }

  static String _setting(_XlsxSheet sheet, List<String> labels) {
    for (var row = 1; row <= sheet.maxRows; row++) {
      final label = _normalize(_text(sheet, row, 1));
      if (labels.any((item) => label == item || label.startsWith(item))) {
        return _text(sheet, row, 2);
      }
    }
    return '';
  }

  static String _text(_XlsxSheet sheet, int row, int column) =>
      sheet.valueAt(row, column)?.trim() ?? '';

  static double? _number(_XlsxSheet sheet, int row, int column) {
    final value = _text(sheet, row, column)
        .replaceAll(' ', '')
        .replaceAll('\u00a0', '')
        .replaceAll(',', '.');
    return double.tryParse(value);
  }

  static DateTime? _date(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    final iso = DateTime.tryParse(text);
    if (iso != null) return iso;
    final serial = double.tryParse(text.replaceAll(',', '.'));
    if (serial != null && serial >= 20000 && serial <= 80000) {
      return DateTime(1899, 12, 30).add(Duration(days: serial.floor()));
    }
    final match = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(text);
    if (match == null) return null;
    final day = int.tryParse(match.group(1) ?? '');
    final month = int.tryParse(match.group(2) ?? '');
    var year = int.tryParse(match.group(3) ?? '');
    if (day == null || month == null || year == null) return null;
    if (year < 100) year += year < 50 ? 2000 : 1900;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    return date.day == day && date.month == month ? date : null;
  }

  static String _registrationKey(String input) {
    final normalized = _normalize(input);
    if (RegExp(r'^\\d+
    var value = input.trim().toLowerCase();
    const replacements = <String, String>{
      'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c',
      'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i',
      'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u',
      'û': 'u', 'ü': 'u', 'œ': 'oe',
    };
    replacements.forEach((from, to) => value = value.replaceAll(from, to));
    return value.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class _XlsxWorkbook {
  _XlsxWorkbook(this.sheets);

  final Map<String, _XlsxSheet> sheets;

  static _XlsxWorkbook read(List<int> bytes) {
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('Le fichier n’est pas un classeur Excel .xlsx valide.');
    }

    final workbookFile = archive.findFile('xl/workbook.xml');
    final relationshipsFile = archive.findFile('xl/_rels/workbook.xml.rels');
    if (workbookFile == null || relationshipsFile == null) {
      throw const FormatException('Le fichier Excel ne contient pas les éléments nécessaires du classeur.');
    }
    final workbookXml = _decode(workbookFile.content);
    final relationshipsXml = _decode(relationshipsFile.content);
    final workbookDocument = XmlDocument.parse(workbookXml);
    final relationshipsDocument = XmlDocument.parse(relationshipsXml);

    final relationships = <String, String>{};
    for (final relation in _elements(relationshipsDocument.rootElement, 'Relationship')) {
      final id = _attribute(relation, 'Id');
      final target = _attribute(relation, 'Target');
      if (id != null && target != null) relationships[id] = _worksheetPath(target);
    }

    final sharedStrings = <String>[];
    final sharedFile = archive.findFile('xl/sharedStrings.xml');
    if (sharedFile != null) {
      final sharedDocument = XmlDocument.parse(_decode(sharedFile.content));
      for (final item in _elements(sharedDocument.rootElement, 'si')) {
        sharedStrings.add(_elements(item, 't').map((element) => element.innerText).join());
      }
    }

    final sheets = <String, _XlsxSheet>{};
    for (final sheetElement in _elements(workbookDocument.rootElement, 'sheet')) {
      final name = _attribute(sheetElement, 'name');
      final relationshipId = _attribute(sheetElement, 'id', namespaceUri: 'http://schemas.openxmlformats.org/officeDocument/2006/relationships') ??
          _attribute(sheetElement, 'id');
      if (name == null || relationshipId == null) continue;
      final path = relationships[relationshipId];
      if (path == null) continue;
      final file = archive.findFile(path);
      if (file == null) continue;
      final document = XmlDocument.parse(_decode(file.content));
      sheets[name] = _XlsxSheet.read(name, document, sharedStrings);
    }
    if (sheets.isEmpty) {
      throw const FormatException('Aucun onglet lisible n’a été trouvé dans le classeur.');
    }
    return _XlsxWorkbook(sheets);
  }

  static String _decode(dynamic content) {
    if (content is! List<int>) {
      throw const FormatException('Une partie du classeur Excel est illisible.');
    }
    try {
      return utf8.decode(content);
    } catch (_) {
      throw const FormatException('Le fichier Excel contient un élément XML invalide.');
    }
  }

  static String _worksheetPath(String target) {
    var path = target.replaceAll('\\', '/');
    while (path.startsWith('/')) {
      path = path.substring(1);
    }
    if (!path.startsWith('xl/')) path = 'xl/' + path;
    if (path.contains('../')) {
      throw const FormatException('Le classeur contient un chemin d’onglet invalide.');
    }
    return path;
  }

  static Iterable<XmlElement> _elements(XmlElement parent, String localName) sync* {
    for (final child in parent.children.whereType<XmlElement>()) {
      if (child.name.local == localName) yield child;
      yield* _elements(child, localName);
    }
  }

  static String? _attribute(XmlElement element, String localName, {String? namespaceUri}) {
    for (final attribute in element.attributes) {
      if (attribute.name.local != localName) continue;
      if (namespaceUri != null && attribute.name.namespaceUri != namespaceUri) continue;
      return attribute.value;
    }
    return null;
  }
}

class _XlsxSheet {
  _XlsxSheet(this.name, this._rows, this.maxRows, this.maxColumns);

  final String name;
  final Map<int, Map<int, String>> _rows;
  final int maxRows;
  final int maxColumns;

  String? valueAt(int row, int column) => _rows[row]?[column];

  static _XlsxSheet read(String name, XmlDocument document, List<String> sharedStrings) {
    final rows = <int, Map<int, String>>{};
    var maxRow = 0;
    var maxColumn = 0;
    for (final rowElement in _XlsxWorkbook._elements(document.rootElement, 'row')) {
      final rowNumber = int.tryParse(_XlsxWorkbook._attribute(rowElement, 'r') ?? '');
      if (rowNumber == null || rowNumber < 1) continue;
      maxRow = rowNumber > maxRow ? rowNumber : maxRow;
      final row = rows.putIfAbsent(rowNumber, () => <int, String>{});
      for (final cell in rowElement.children.whereType<XmlElement>().where((element) => element.name.local == 'c')) {
        final reference = _XlsxWorkbook._attribute(cell, 'r');
        if (reference == null) continue;
        final column = _columnNumber(reference);
        if (column == null || column < 1) continue;
        maxColumn = column > maxColumn ? column : maxColumn;
        final type = _XlsxWorkbook._attribute(cell, 't') ?? '';
        final inlineText = _XlsxWorkbook._elements(cell, 't').map((element) => element.innerText).join();
        final valueElements = cell.children.whereType<XmlElement>().where((element) => element.name.local == 'v').toList();
        final rawValue = valueElements.isEmpty ? '' : valueElements.first.innerText;
        if (type == 'inlineStr') {
          row[column] = inlineText;
        } else if (type == 's') {
          final index = int.tryParse(rawValue);
          row[column] = index != null && index >= 0 && index < sharedStrings.length ? sharedStrings[index] : '';
        } else {
          row[column] = rawValue.isNotEmpty ? rawValue : inlineText;
        }
      }
    }
    return _XlsxSheet(name, rows, maxRow, maxColumn);
  }

  static int? _columnNumber(String reference) {
    final match = RegExp(r'^([A-Z]+)', caseSensitive: false).firstMatch(reference);
    final letters = match?.group(1)?.toUpperCase();
    if (letters == null) return null;
    var result = 0;
    for (final unit in letters.codeUnits) {
      result = result * 26 + unit - 64;
    }
    return result;
  }
}
).hasMatch(normalized)) {
      return int.tryParse(normalized)?.toString() ?? normalized;
    }
    return normalized;
  }

  static String _normalize(String input) {
    var value = input.trim().toLowerCase();
    const replacements = <String, String>{
      'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c',
      'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i',
      'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u',
      'û': 'u', 'ü': 'u', 'œ': 'oe',
    };
    replacements.forEach((from, to) => value = value.replaceAll(from, to));
    return value.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class _XlsxWorkbook {
  _XlsxWorkbook(this.sheets);

  final Map<String, _XlsxSheet> sheets;

  static _XlsxWorkbook read(List<int> bytes) {
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('Le fichier n’est pas un classeur Excel .xlsx valide.');
    }

    final workbookFile = archive.findFile('xl/workbook.xml');
    final relationshipsFile = archive.findFile('xl/_rels/workbook.xml.rels');
    if (workbookFile == null || relationshipsFile == null) {
      throw const FormatException('Le fichier Excel ne contient pas les éléments nécessaires du classeur.');
    }
    final workbookXml = _decode(workbookFile.content);
    final relationshipsXml = _decode(relationshipsFile.content);
    final workbookDocument = XmlDocument.parse(workbookXml);
    final relationshipsDocument = XmlDocument.parse(relationshipsXml);

    final relationships = <String, String>{};
    for (final relation in _elements(relationshipsDocument.rootElement, 'Relationship')) {
      final id = _attribute(relation, 'Id');
      final target = _attribute(relation, 'Target');
      if (id != null && target != null) relationships[id] = _worksheetPath(target);
    }

    final sharedStrings = <String>[];
    final sharedFile = archive.findFile('xl/sharedStrings.xml');
    if (sharedFile != null) {
      final sharedDocument = XmlDocument.parse(_decode(sharedFile.content));
      for (final item in _elements(sharedDocument.rootElement, 'si')) {
        sharedStrings.add(_elements(item, 't').map((element) => element.innerText).join());
      }
    }

    final sheets = <String, _XlsxSheet>{};
    for (final sheetElement in _elements(workbookDocument.rootElement, 'sheet')) {
      final name = _attribute(sheetElement, 'name');
      final relationshipId = _attribute(sheetElement, 'id', namespaceUri: 'http://schemas.openxmlformats.org/officeDocument/2006/relationships') ??
          _attribute(sheetElement, 'id');
      if (name == null || relationshipId == null) continue;
      final path = relationships[relationshipId];
      if (path == null) continue;
      final file = archive.findFile(path);
      if (file == null) continue;
      final document = XmlDocument.parse(_decode(file.content));
      sheets[name] = _XlsxSheet.read(name, document, sharedStrings);
    }
    if (sheets.isEmpty) {
      throw const FormatException('Aucun onglet lisible n’a été trouvé dans le classeur.');
    }
    return _XlsxWorkbook(sheets);
  }

  static String _decode(dynamic content) {
    if (content is! List<int>) {
      throw const FormatException('Une partie du classeur Excel est illisible.');
    }
    try {
      return utf8.decode(content);
    } catch (_) {
      throw const FormatException('Le fichier Excel contient un élément XML invalide.');
    }
  }

  static String _worksheetPath(String target) {
    var path = target.replaceAll('\\', '/');
    while (path.startsWith('/')) {
      path = path.substring(1);
    }
    if (!path.startsWith('xl/')) path = 'xl/' + path;
    if (path.contains('../')) {
      throw const FormatException('Le classeur contient un chemin d’onglet invalide.');
    }
    return path;
  }

  static Iterable<XmlElement> _elements(XmlElement parent, String localName) sync* {
    for (final child in parent.children.whereType<XmlElement>()) {
      if (child.name.local == localName) yield child;
      yield* _elements(child, localName);
    }
  }

  static String? _attribute(XmlElement element, String localName, {String? namespaceUri}) {
    for (final attribute in element.attributes) {
      if (attribute.name.local != localName) continue;
      if (namespaceUri != null && attribute.name.namespaceUri != namespaceUri) continue;
      return attribute.value;
    }
    return null;
  }
}

class _XlsxSheet {
  _XlsxSheet(this.name, this._rows, this.maxRows, this.maxColumns);

  final String name;
  final Map<int, Map<int, String>> _rows;
  final int maxRows;
  final int maxColumns;

  String? valueAt(int row, int column) => _rows[row]?[column];

  static _XlsxSheet read(String name, XmlDocument document, List<String> sharedStrings) {
    final rows = <int, Map<int, String>>{};
    var maxRow = 0;
    var maxColumn = 0;
    for (final rowElement in _XlsxWorkbook._elements(document.rootElement, 'row')) {
      final rowNumber = int.tryParse(_XlsxWorkbook._attribute(rowElement, 'r') ?? '');
      if (rowNumber == null || rowNumber < 1) continue;
      maxRow = rowNumber > maxRow ? rowNumber : maxRow;
      final row = rows.putIfAbsent(rowNumber, () => <int, String>{});
      for (final cell in rowElement.children.whereType<XmlElement>().where((element) => element.name.local == 'c')) {
        final reference = _XlsxWorkbook._attribute(cell, 'r');
        if (reference == null) continue;
        final column = _columnNumber(reference);
        if (column == null || column < 1) continue;
        maxColumn = column > maxColumn ? column : maxColumn;
        final type = _XlsxWorkbook._attribute(cell, 't') ?? '';
        final inlineText = _XlsxWorkbook._elements(cell, 't').map((element) => element.innerText).join();
        final valueElements = cell.children.whereType<XmlElement>().where((element) => element.name.local == 'v').toList();
        final rawValue = valueElements.isEmpty ? '' : valueElements.first.innerText;
        if (type == 'inlineStr') {
          row[column] = inlineText;
        } else if (type == 's') {
          final index = int.tryParse(rawValue);
          row[column] = index != null && index >= 0 && index < sharedStrings.length ? sharedStrings[index] : '';
        } else {
          row[column] = rawValue.isNotEmpty ? rawValue : inlineText;
        }
      }
    }
    return _XlsxSheet(name, rows, maxRow, maxColumn);
  }

  static int? _columnNumber(String reference) {
    final match = RegExp(r'^([A-Z]+)', caseSensitive: false).firstMatch(reference);
    final letters = match?.group(1)?.toUpperCase();
    if (letters == null) return null;
    var result = 0;
    for (final unit in letters.codeUnits) {
      result = result * 26 + unit - 64;
    }
    return result;
  }
}
