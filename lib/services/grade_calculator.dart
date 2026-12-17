import '../models/school_data.dart';

class GradeCalculator {
  static double? scoreFor(SchoolData data, String studentId, String subjectId, String period) {
    if (period == SchoolPeriods.annual) {
      return _mean(SchoolPeriods.terms.map((term) => scoreFor(data, studentId, subjectId, term)));
    }
    final months = SchoolPeriods.monthsFor(period);
    if (months.isNotEmpty) return _mean(months.map((month) => _directScore(data, studentId, subjectId, month)));
    return _directScore(data, studentId, subjectId, period);
  }

  static double? averageFor(SchoolData data, String studentId, String period) {
    if (period == SchoolPeriods.annual) {
      return _mean(SchoolPeriods.terms.map((term) => averageFor(data, studentId, term)));
    }
    final months = SchoolPeriods.monthsFor(period);
    if (months.isNotEmpty) return _mean(months.map((month) => _monthlyAverage(data, studentId, month)));
    return _monthlyAverage(data, studentId, period);
  }

  static double? _monthlyAverage(SchoolData data, String studentId, String month) {
    var weighted = 0.0;
    var totalWeight = 0.0;
    for (final record in data.grades) {
      if (record.studentId != studentId || record.period.toLowerCase() != month.toLowerCase() || record.score == null) continue;
      Subject? subject;
      for (final candidate in data.subjects) {
        if (candidate.id == record.subjectId) {
          subject = candidate;
          break;
        }
      }
      if (subject == null || subject.coefficient <= 0) continue;
      weighted += record.score! * subject.coefficient;
      totalWeight += subject.coefficient;
    }
    return totalWeight == 0 ? null : weighted / totalWeight;
  }

  static double? subjectScore(SchoolData data, String studentId, String subjectId, String period) =>
      scoreFor(data, studentId, subjectId, period);

  static int? rankFor(SchoolData data, String studentId, String period) {
    final selected = averageFor(data, studentId, period);
    if (selected == null) return null;
    final higher = data.students
        .map((student) => averageFor(data, student.id, period))
        .where((average) => average != null && average > selected)
        .length;
    return higher + 1;
  }

  static double? classAverage(SchoolData data, String period) =>
      _mean(data.students.map((student) => averageFor(data, student.id, period)));

  static String mention(double? average, [SchoolProfile? profile]) {
    if (average == null) return 'Non classé';
    final configuredRules = profile?.mentionRules;
    final rules = List<MentionRule>.from(configuredRules != null && configuredRules.isNotEmpty ? configuredRules : MentionRule.defaults())
      ..sort((a, b) => a.minimum.compareTo(b.minimum));
    String? selected;
    for (final rule in rules) {
      if (average >= rule.minimum) selected = rule.label;
    }
    return selected ?? 'Non classé';
  }

  static String decision(double? average, SchoolProfile profile, {bool annual = false}) {
    if (average == null) return 'Non classé';
    if (annual) {
      return average >= profile.passThreshold ? profile.annualPassDecision : profile.annualFailDecision;
    }
    return average >= profile.passThreshold ? profile.passDecision : profile.failDecision;
  }

  static double? _directScore(SchoolData data, String studentId, String subjectId, String period) {
    for (final grade in data.grades.reversed) {
      if (grade.studentId == studentId && grade.subjectId == subjectId && grade.period.toLowerCase() == period.toLowerCase()) {
        return grade.score;
      }
    }
    return null;
  }

  static double? _mean(Iterable<double?> values) {
    final present = values.whereType<double>().toList();
    if (present.isEmpty) return null;
    return present.reduce((a, b) => a + b) / present.length;
  }
}
