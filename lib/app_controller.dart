import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'models/school_data.dart';
import 'services/data_store.dart';
import 'services/workbook_importer.dart';

class AppController extends ChangeNotifier {
  SchoolData data = SchoolData();
  String selectedPeriod = 'Octobre';
  bool isReady = false;

  Future<void> load() async {
    data = await DataStore.load() ?? SchoolData();
    isReady = true;
    notifyListeners();
  }

  Future<WorkbookImportResult> importWorkbook(List<int> bytes, {required bool replace}) async {
    final result = WorkbookImporter.parse(bytes);
    if (replace) {
      data = result.data;
    } else {
      _merge(result.data);
    }
    await _persist();
    notifyListeners();
    return result;
  }

  Future<void> importBackup(String source, {required bool replace}) async {
    final incoming = DataStore.importJson(source);
    if (replace) {
      data = incoming;
    } else {
      _merge(incoming);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> updateProfile(SchoolProfile profile) async {
    data.profile = profile;
    await _persist();
    notifyListeners();
  }

  Future<void> saveStudent(Student student) async {
    final index = data.students.indexWhere((item) => item.id == student.id);
    if (index < 0) {
      data.students.add(student);
    } else {
      data.students[index] = student;
    }
    data.students.sort((a, b) => a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase()));
    await _persist();
    notifyListeners();
  }

  Future<void> deleteStudent(String id) async {
    data.students.removeWhere((student) => student.id == id);
    data.grades.removeWhere((grade) => grade.studentId == id);
    await _persist();
    notifyListeners();
  }

  Future<void> saveScore(String studentId, String subjectId, String period, double? score) async {
    final index = data.grades.indexWhere((grade) =>
        grade.studentId == studentId && grade.subjectId == subjectId && grade.period.toLowerCase() == period.toLowerCase());
    if (score == null) {
      if (index >= 0) data.grades.removeAt(index);
    } else if (index < 0) {
      data.grades.add(GradeRecord(studentId: studentId, subjectId: subjectId, period: period, score: score));
    } else {
      data.grades[index].score = score;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> saveScores(Map<String, double?> drafts, String subjectId, String period) async {
    for (final entry in drafts.entries) {
      final index = data.grades.indexWhere((grade) =>
          grade.studentId == entry.key && grade.subjectId == subjectId && grade.period.toLowerCase() == period.toLowerCase());
      if (entry.value == null) {
        if (index >= 0) data.grades.removeAt(index);
      } else if (index < 0) {
        data.grades.add(GradeRecord(studentId: entry.key, subjectId: subjectId, period: period, score: entry.value));
      } else {
        data.grades[index].score = entry.value;
      }
    }
    await _persist();
    notifyListeners();
  }

  double? score(String studentId, String subjectId, String period) {
    for (final grade in data.grades.reversed) {
      if (grade.studentId == studentId && grade.subjectId == subjectId && grade.period.toLowerCase() == period.toLowerCase()) {
        return grade.score;
      }
    }
    return null;
  }

  Future<void> saveSubject(Subject subject) async {
    final index = data.subjects.indexWhere((item) => item.id == subject.id);
    if (index < 0) {
      subject.order = data.subjects.length + 1;
      data.subjects.add(subject);
    } else {
      data.subjects[index] = subject;
    }
    data.subjects.sort((a, b) => a.order.compareTo(b.order));
    await _persist();
    notifyListeners();
  }

  Future<void> deleteSubject(String id) async {
    data.subjects.removeWhere((subject) => subject.id == id);
    data.grades.removeWhere((grade) => grade.subjectId == id);
    await _persist();
    notifyListeners();
  }

  void selectPeriod(String period) {
    selectedPeriod = period;
    notifyListeners();
  }

  Future<void> _persist() => DataStore.save(data);

  void _merge(SchoolData incoming) {
    data.profile.schoolName = _choose(incoming.profile.schoolName, data.profile.schoolName);
    data.profile.schoolYear = _choose(incoming.profile.schoolYear, data.profile.schoolYear);
    data.profile.className = _choose(incoming.profile.className, data.profile.className);
    data.profile.classTeacher = _choose(incoming.profile.classTeacher, data.profile.classTeacher);
    data.profile.ministry = _choose(incoming.profile.ministry, data.profile.ministry);
    data.profile.region = _choose(incoming.profile.region, data.profile.region);
    data.profile.district = _choose(incoming.profile.district, data.profile.district);
    data.profile.slogan = _choose(incoming.profile.slogan, data.profile.slogan);
    data.profile.city = _choose(incoming.profile.city, data.profile.city);
    data.profile.director = _choose(incoming.profile.director, data.profile.director);
    data.profile.passThreshold = incoming.profile.passThreshold;
    data.profile.passDecision = incoming.profile.passDecision;
    data.profile.failDecision = incoming.profile.failDecision;
    data.profile.annualPassDecision = incoming.profile.annualPassDecision;
    data.profile.annualFailDecision = incoming.profile.annualFailDecision;
    if (incoming.profile.mentionRules.isNotEmpty) {
      data.profile.mentionRules = incoming.profile.mentionRules;
    }
    final subjects = <String, Subject>{};
    for (final subject in data.subjects) {
      subjects[_key(subject.name)] = subject;
    }
    final subjectMap = <String, String>{};
    for (final subject in incoming.subjects) {
      final key = _key(subject.name);
      final existing = subjects[key];
      if (existing == null) {
        data.subjects.add(subject);
        subjects[key] = subject;
        subjectMap[subject.id] = subject.id;
      } else {
        existing.coefficient = subject.coefficient;
        existing.order = subject.order;
        subjectMap[subject.id] = existing.id;
      }
    }

    final students = <String, Student>{};
    for (final student in data.students) {
      if (student.registrationNumber.trim().isNotEmpty) {
        students[_key(student.registrationNumber)] = student;
      }
      students.putIfAbsent(_key(student.fullName), () => student);
    }
    final studentMap = <String, String>{};
    for (final student in incoming.students) {
      final registration = _key(student.registrationNumber);
      final fullName = _key(student.fullName);
      final existing = (registration.isNotEmpty ? students[registration] : null) ?? students[fullName];
      if (existing == null) {
        data.students.add(student);
        if (registration.isNotEmpty) students[registration] = student;
        students[fullName] = student;
        studentMap[student.id] = student.id;
      } else {
        existing.registrationNumber = student.registrationNumber;
        existing.lastName = student.lastName;
        existing.firstName = student.firstName;
        existing.sex = student.sex;
        existing.birthDate = student.birthDate;
        existing.birthPlace = student.birthPlace;
        existing.guardianName = student.guardianName;
        existing.guardianPhone = student.guardianPhone;
        existing.observations = student.observations;
        studentMap[student.id] = existing.id;
      }
    }
    for (final grade in incoming.grades) {
      final studentId = studentMap[grade.studentId];
      final subjectId = subjectMap[grade.subjectId];
      if (studentId == null || subjectId == null) continue;
      final index = data.grades.indexWhere((item) =>
          item.studentId == studentId && item.subjectId == subjectId && item.period.toLowerCase() == grade.period.toLowerCase());
      final merged = GradeRecord(studentId: studentId, subjectId: subjectId, period: grade.period, score: grade.score);
      if (index < 0) {
        data.grades.add(merged);
      } else {
        data.grades[index] = merged;
      }
    }
  }

  static String _choose(String incoming, String current) =>
      incoming.trim().isNotEmpty ? incoming : current;

  static String _key(String value) {
    var key = value.trim().toLowerCase();
    const replacements = <String, String>{
      'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c',
      'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i',
      'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'ú': 'u',
      'û': 'u', 'ü': 'u', 'œ': 'oe',
    };
    replacements.forEach((from, to) => key = key.replaceAll(from, to));
    return key.replaceAll(RegExp(r'\s+'), ' ');
  }
}
