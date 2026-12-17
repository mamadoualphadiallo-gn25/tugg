class SchoolData {
  SchoolData({SchoolProfile? profile, List<Student>? students, List<Subject>? subjects, List<GradeRecord>? grades})
      : profile = profile ?? SchoolProfile(),
        students = students ?? <Student>[],
        subjects = subjects ?? Subject.defaults(),
        grades = grades ?? <GradeRecord>[];

  SchoolProfile profile;
  List<Student> students;
  List<Subject> subjects;
  List<GradeRecord> grades;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'profile': profile.toJson(),
        'students': students.map((e) => e.toJson()).toList(),
        'subjects': subjects.map((e) => e.toJson()).toList(),
        'grades': grades.map((e) => e.toJson()).toList(),
      };

  factory SchoolData.fromJson(Map<String, dynamic> json) => SchoolData(
        profile: SchoolProfile.fromJson(Map<String, dynamic>.from(json['profile'] as Map? ?? <String, dynamic>{})),
        students: (json['students'] as List? ?? const <dynamic>[])
            .map((e) => Student.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        subjects: (json['subjects'] as List? ?? const <dynamic>[])
            .map((e) => Subject.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        grades: (json['grades'] as List? ?? const <dynamic>[])
            .map((e) => GradeRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class SchoolProfile {
  SchoolProfile({
    this.ministry = 'MEPU-A',
    this.region = 'IRE : CONAKRY',
    this.district = 'DEP/DCE : TOMBOLIA',
    this.schoolName = 'COMPLEXE SCOLAIRE NIALY INTERNATIONAL DE GUINEE',
    this.slogan = 'Excellence – Rigueur – Qualité',
    this.schoolYear = '2025-2026',
    this.className = '6ème',
    this.city = 'CONAKRY',
    this.classTeacher = '',
    this.director = '',
    this.passThreshold = 10,
    this.passDecision = 'Admis(e)',
    this.failDecision = 'Ajourné(e)',
    this.annualPassDecision = 'Passe en classe supérieure',
    this.annualFailDecision = 'Redouble',
    List<MentionRule>? mentionRules,
  }) : mentionRules = mentionRules ?? MentionRule.defaults();

  String ministry;
  String region;
  String district;
  String schoolName;
  String slogan;
  String schoolYear;
  String className;
  String city;
  String classTeacher;
  String director;
  double passThreshold;
  String passDecision;
  String failDecision;
  String annualPassDecision;
  String annualFailDecision;
  List<MentionRule> mentionRules;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'ministry': ministry,
        'region': region,
        'district': district,
        'schoolName': schoolName,
        'slogan': slogan,
        'schoolYear': schoolYear,
        'className': className,
        'city': city,
        'classTeacher': classTeacher,
        'director': director,
        'passThreshold': passThreshold,
        'passDecision': passDecision,
        'failDecision': failDecision,
        'annualPassDecision': annualPassDecision,
        'annualFailDecision': annualFailDecision,
        'mentionRules': mentionRules.map((rule) => rule.toJson()).toList(),
      };

  factory SchoolProfile.fromJson(Map<String, dynamic> json) => SchoolProfile(
        ministry: json['ministry'] as String? ?? 'MEPU-A',
        region: json['region'] as String? ?? 'IRE : CONAKRY',
        district: json['district'] as String? ?? 'DEP/DCE : TOMBOLIA',
        schoolName: json['schoolName'] as String? ?? 'COMPLEXE SCOLAIRE NIALY INTERNATIONAL DE GUINEE',
        slogan: json['slogan'] as String? ?? 'Excellence – Rigueur – Qualité',
        schoolYear: json['schoolYear'] as String? ?? '2025-2026',
        className: json['className'] as String? ?? '6ème',
        city: json['city'] as String? ?? 'CONAKRY',
        classTeacher: json['classTeacher'] as String? ?? '',
        director: json['director'] as String? ?? '',
        passThreshold: (json['passThreshold'] as num?)?.toDouble() ?? 10,
        passDecision: json['passDecision'] as String? ?? 'Admis(e)',
        failDecision: json['failDecision'] as String? ?? 'Ajourné(e)',
        annualPassDecision: json['annualPassDecision'] as String? ?? 'Passe en classe supérieure',
        annualFailDecision: json['annualFailDecision'] as String? ?? 'Redouble',
        mentionRules: (json['mentionRules'] as List? ?? const <dynamic>[])
            .whereType<Map>()
            .map((item) => MentionRule.fromJson(Map<String, dynamic>.from(item)))
            .toList(),
      );
}

class MentionRule {
  MentionRule({required this.label, required this.minimum});

  String label;
  double minimum;

  Map<String, dynamic> toJson() => <String, dynamic>{'label': label, 'minimum': minimum};

  factory MentionRule.fromJson(Map<String, dynamic> json) => MentionRule(
        label: json['label'] as String? ?? '',
        minimum: (json['minimum'] as num?)?.toDouble() ?? 0,
      );

  static List<MentionRule> defaults() => <MentionRule>[
        MentionRule(label: 'Insuffisant', minimum: 0),
        MentionRule(label: 'Passable', minimum: 10),
        MentionRule(label: 'Assez bien', minimum: 12),
        MentionRule(label: 'Bien', minimum: 14),
        MentionRule(label: 'Très bien', minimum: 16),
        MentionRule(label: 'Excellent', minimum: 18),
      ];
}

class Student {
  Student({
    String? id,
    this.registrationNumber = '',
    this.lastName = '',
    this.firstName = '',
    this.sex = '',
    this.birthDate,
    this.birthPlace = '',
    this.guardianName = '',
    this.guardianPhone = '',
    this.observations = '',
  }) : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final String id;
  String registrationNumber;
  String lastName;
  String firstName;
  String sex;
  DateTime? birthDate;
  String birthPlace;
  String guardianName;
  String guardianPhone;
  String observations;

  String get fullName => <String>[lastName.trim(), firstName.trim()].where((e) => e.isNotEmpty).join(' ');

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'registrationNumber': registrationNumber,
        'lastName': lastName,
        'firstName': firstName,
        'sex': sex,
        'birthDate': birthDate?.toIso8601String(),
        'birthPlace': birthPlace,
        'guardianName': guardianName,
        'guardianPhone': guardianPhone,
        'observations': observations,
      };

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'] as String?,
        registrationNumber: json['registrationNumber'] as String? ?? '',
        lastName: json['lastName'] as String? ?? '',
        firstName: json['firstName'] as String? ?? '',
        sex: json['sex'] as String? ?? '',
        birthDate: DateTime.tryParse(json['birthDate'] as String? ?? ''),
        birthPlace: json['birthPlace'] as String? ?? '',
        guardianName: json['guardianName'] as String? ?? '',
        guardianPhone: json['guardianPhone'] as String? ?? '',
        observations: json['observations'] as String? ?? '',
      );
}

class Subject {
  Subject({String? id, required this.name, this.coefficient = 1, this.order = 0})
      : id = id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final String id;
  String name;
  double coefficient;
  int order;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'coefficient': coefficient,
        'order': order,
      };

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
        id: json['id'] as String?,
        name: json['name'] as String? ?? '',
        coefficient: (json['coefficient'] as num?)?.toDouble() ?? 1,
        order: (json['order'] as num?)?.toInt() ?? 0,
      );

  static List<Subject> defaults() => <Subject>[
        Subject(name: 'Géographie', coefficient: 1, order: 1),
        Subject(name: 'Mathématique', coefficient: 2, order: 2),
        Subject(name: 'Biologie', coefficient: 1, order: 3),
        Subject(name: 'Rédaction', coefficient: 1, order: 4),
        Subject(name: 'Histoire', coefficient: 1, order: 5),
        Subject(name: 'Physique', coefficient: 1, order: 6),
        Subject(name: 'ECM', coefficient: 1, order: 7),
        Subject(name: 'Chimie', coefficient: 1, order: 8),
        Subject(name: 'Dictée et Questions', coefficient: 2, order: 9),
      ];
}

class GradeRecord {
  GradeRecord({required this.studentId, required this.subjectId, required this.period, this.score});

  String studentId;
  String subjectId;
  String period;
  double? score;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'studentId': studentId,
        'subjectId': subjectId,
        'period': period,
        'score': score,
      };

  factory GradeRecord.fromJson(Map<String, dynamic> json) => GradeRecord(
        studentId: json['studentId'] as String? ?? '',
        subjectId: json['subjectId'] as String? ?? '',
        period: json['period'] as String? ?? '',
        score: (json['score'] as num?)?.toDouble(),
      );
}

class SchoolPeriods {
  static const List<String> months = <String>[
    'Septembre', 'Octobre', 'Novembre', 'Décembre', 'Janvier',
    'Février', 'Mars', 'Avril', 'Mai', 'Juin',
  ];
  static const List<String> terms = <String>['Trimestre 1', 'Trimestre 2', 'Trimestre 3'];
  static const String annual = 'Note Finale';
  static const List<String> all = <String>[...months, ...terms, annual];

  static List<String> monthsFor(String term) {
    if (term == 'Trimestre 1') return <String>['Octobre', 'Novembre', 'Décembre'];
    if (term == 'Trimestre 2') return <String>['Janvier', 'Février', 'Mars'];
    if (term == 'Trimestre 3') return <String>['Avril', 'Mai', 'Juin'];
    return const <String>[];
  }
}
