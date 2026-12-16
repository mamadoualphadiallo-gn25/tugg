import 'package:excel/excel.dart';

import '../models/school_data.dart';

class WorkbookImportResult {
  WorkbookImportResult(this.data, this.sourceSheets, this.gradeCount);
  final SchoolData data;
  final List<String> sourceSheets;
  final int gradeCount;
  int get studentCount => data.students.length;
  int get subjectCount => data.subjects.length;
}

class WorkbookImporter {
  static const Map<String, String> _months = <String, String>{
    'septembre': 'Septembre', 'octobre': 'Octobre', 'novembre': 'Novembre',
    'decembre': 'Décembre', 'janvier': 'Janvier', 'fevrier': 'Février',
    'mars': 'Mars', 'avril': 'Avril', 'mai': 'Mai', 'juin': 'Juin',
  };

  static WorkbookImportResult parse(List<int> bytes) {
    final workbook = Excel.decodeBytes(bytes);
    final data = SchoolData(students: <Student>[], subjects: <Subject>[], grades: <GradeRecord>[]);
    final settings = _findSheet(workbook, 'parametre');
    final roster = _findSheet(workbook, 'inscription') ?? _findRosterSheet(workbook);
    if (roster == null) throw const FormatException('Aucune feuille avec Matricule, Nom et Prénom n’a été trouvée.');
    _readProfile(data.profile, settings, roster);

    final rosterRows = <int, Student>{};
    final byRegistration = <String, Student>{};
    final start = _normalize(roster.sheetName) == 'inscription' ? 6 : _findHeaderRow(roster) + 1;
    for (var row = start; row <= roster.maxRows; row++) {
      final registration = _text(roster, row, 2);
      final lastName = _text(roster, row, 3);
      final firstName = _text(roster, row, 4);
      if (lastName.isEmpty && firstName.isEmpty) continue;
      final student = Student(
        registrationNumber: registration,
        lastName: lastName,
        firstName: firstName,
        sex: _text(roster, row, 5),
        birthDate: _date(roster, row, 6),
        birthPlace: _text(roster, row, 7),
      );
      data.students.add(student);
      rosterRows[row] = student;
      if (registration.isNotEmpty) byRegistration[_normalize(registration)] = student;
    }
    if (data.students.isEmpty) throw const FormatException('Aucun élève reconnu dans la feuille d’inscription.');

    if (settings != null) {
      for (var row = 10; row <= 21; row++) {
        final name = _text(settings, row, 1);
        if (name.isEmpty) continue;
        final coefficient = _number(settings, row, 2) ?? 1;
        data.subjects.add(Subject(name: name, coefficient: coefficient > 0 ? coefficient : 1, order: data.subjects.length + 1));
      }
    }
    if (data.subjects.isEmpty) {
      for (final sheet in workbook.tables.values) {
        if (!_months.containsKey(_normalize(sheet.sheetName))) continue;
        for (var column = 6; column <= 17; column++) {
          final name = _text(sheet, 5, column);
          if (name.isNotEmpty) data.subjects.add(Subject(name: name, coefficient: _number(sheet, 4, column) ?? 1, order: data.subjects.length + 1));
        }
        break;
      }
    }

    final subjects = <String, Subject>{};
    for (final subject in data.subjects) {
      subjects[_normalize(subject.name)] = subject;
    }
    final sourceSheets = <String>[];
    for (final sheet in workbook.tables.values) {
      final month = _months[_normalize(sheet.sheetName)];
      if (month == null) continue;
      sourceSheets.add(sheet.sheetName);
      final columns = <int, Subject>{};
      for (var column = 6; column <= 17; column++) {
        var name = _text(sheet, 5, column);
        if (name.isEmpty && column - 6 < data.subjects.length) name = data.subjects[column - 6].name;
        if (name.isEmpty) continue;
        final key = _normalize(name);
        var subject = subjects[key];
        if (subject == null) {
          subject = Subject(name: name, coefficient: 1, order: data.subjects.length + 1);
          data.subjects.add(subject);
          subjects[key] = subject;
        }
        final coefficient = _number(sheet, 4, column);
        if (coefficient != null && coefficient > 0) subject.coefficient = coefficient;
        columns[column] = subject;
      }
      for (var row = 6; row <= sheet.maxRows; row++) {
        final registration = _text(sheet, row, 2);
        final student = registration.isNotEmpty ? byRegistration[_normalize(registration)] : rosterRows[row];
        if (student == null) continue;
        for (final entry in columns.entries) {
          final score = _number(sheet, row, entry.key);
          if (score != null && score >= 0 && score <= 20) {
            data.grades.add(GradeRecord(studentId: student.id, subjectId: entry.value.id, period: month, score: score));
          }
        }
      }
    }
    if (sourceSheets.isEmpty) throw const FormatException('Aucune feuille mensuelle de notes reconnue.');
    return WorkbookImportResult(data, sourceSheets, data.grades.length);
  }

  static Sheet? _findSheet(Excel workbook, String name) {
    for (final sheet in workbook.tables.values) {
      if (_normalize(sheet.sheetName) == name) return sheet;
    }
    return null;
  }

  static Sheet? _findRosterSheet(Excel workbook) {
    for (final sheet in workbook.tables.values) {
      for (var row = 1; row <= 12; row++) {
        final text = <String>[_text(sheet, row, 1), _text(sheet, row, 2), _text(sheet, row, 3), _text(sheet, row, 4), _text(sheet, row, 5)].map(_normalize).join(' ');
        if (text.contains('matricule') && text.contains('nom') && text.contains('prenom')) return sheet;
      }
    }
    return null;
  }

  static int _findHeaderRow(Sheet sheet) {
    for (var row = 1; row <= 12; row++) {
      final text = <String>[_text(sheet, row, 1), _text(sheet, row, 2), _text(sheet, row, 3)].map(_normalize).join(' ');
      if (text.contains('matricule') && text.contains('nom') && text.contains('prenom')) return row;
    }
    return 5;
  }

  static void _readProfile(SchoolProfile profile, Sheet? settings, Sheet roster) {
    if (settings != null) {
      final className = _text(settings, 4, 2);
      final teacher = _text(settings, 6, 2);
      if (className.isNotEmpty) profile.className = className;
      if (teacher.isNotEmpty) profile.classTeacher = teacher;
    }
    final match = RegExp(r'École\s*:\s*(.*?)\s*\|\s*Classe\s*:\s*(.*?)\s*\|\s*Année scolaire\s*:\s*(.*)', caseSensitive: false).firstMatch(_text(roster, 2, 1));
    if (match != null) {
      profile.schoolName = match.group(1)?.trim() ?? profile.schoolName;
      profile.className = match.group(2)?.trim() ?? profile.className;
      profile.schoolYear = match.group(3)?.trim() ?? profile.schoolYear;
    }
  }

  static String _text(Sheet sheet, int row, int column) {
    if (row < 1 || column < 1 || row > sheet.rows.length) return '';
    final cells = sheet.rows[row - 1];
    if (column > cells.length) return '';
    final value = cells[column - 1]?.value;
    return switch (value) {
      null => '',
      TextCellValue() => value.value.toString().trim(),
      IntCellValue() => value.value.toString(),
      DoubleCellValue() => value.value.toString(),
      BoolCellValue() => value.value ? 'TRUE' : 'FALSE',
      DateCellValue() => _dateString(value.asDateTimeLocal()),
      DateTimeCellValue() => _dateString(value.asDateTimeLocal()),
      TimeCellValue() => value.toString(),
      FormulaCellValue() => '',
    };
  }

  static double? _number(Sheet sheet, int row, int column) {
    if (row < 1 || row > sheet.rows.length || column < 1 || column > sheet.rows[row - 1].length) return null;
    final value = sheet.rows[row - 1][column - 1]?.value;
    if (value is IntCellValue) return value.value.toDouble();
    if (value is DoubleCellValue) return value.value;
    return double.tryParse(_text(sheet, row, column).replaceAll(' ', '').replaceAll(',', '.'));
  }

  static DateTime? _date(Sheet sheet, int row, int column) {
    if (row < 1 || row > sheet.rows.length || column < 1 || column > sheet.rows[row - 1].length) return null;
    final value = sheet.rows[row - 1][column - 1]?.value;
    if (value is DateCellValue) return value.asDateTimeLocal();
    if (value is DateTimeCellValue) return value.asDateTimeLocal();
    final text = _text(sheet, row, column);
    final iso = DateTime.tryParse(text);
    if (iso != null) return iso;
    final match = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})$').firstMatch(text.trim());
    if (match == null) return null;
    final day = int.tryParse(match.group(1) ?? '');
    final month = int.tryParse(match.group(2) ?? '');
    var year = int.tryParse(match.group(3) ?? '');
    if (day == null || month == null || year == null) return null;
    if (year < 100) year += 2000;
    return DateTime(year, month, day);
  }

  static String _dateString(DateTime date) => date.year.toString() + '-' + date.month.toString().padLeft(2, '0') + '-' + date.day.toString().padLeft(2, '0');

  static String _normalize(String input) {
    var value = input.trim().toLowerCase();
    const replacements = <String, String>{'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u'};
    replacements.forEach((from, to) => value = value.replaceAll(from, to));
    return value;
  }
}
