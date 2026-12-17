import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/school_data.dart';
import 'grade_calculator.dart';

Future<Uint8List> createReportPdf(SchoolData data, Student student, String period) async {
  final pdf = pw.Document();
  final rose = PdfColor(0.85, 0.20, 0.55);
  final navy = PdfColor(0.10, 0.15, 0.25);
  final gray = PdfColor(0.42, 0.45, 0.50);
  final subjects = List<Subject>.from(data.subjects)..sort((a, b) => a.order.compareTo(b.order));
  final average = GradeCalculator.averageFor(data, student.id, period);
  final rank = GradeCalculator.rankFor(data, student.id, period);
  var totalCoefficient = 0.0;
  var weightedTotal = 0.0;

  final tableRows = <pw.TableRow>[
    pw.TableRow(decoration: pw.BoxDecoration(color: rose), children: <pw.Widget>[
      _cell('N', white: true),
      _cell('MATIÈRES', left: true, white: true),
      _cell('COEFFICIENT', white: true),
      _cell('NOTES', white: true),
      _cell('APPRÉCIATION', white: true),
    ]),
  ];
  for (var index = 0; index < subjects.length; index++) {
    final subject = subjects[index];
    final score = GradeCalculator.subjectScore(data, student.id, subject.id, period);
    if (score != null) {
      totalCoefficient += subject.coefficient;
      weightedTotal += score * subject.coefficient;
    }
    tableRows.add(pw.TableRow(
      decoration: pw.BoxDecoration(color: index.isEven ? PdfColors.white : PdfColor(0.985, 0.975, 0.985)),
      children: <pw.Widget>[
        _cell((index + 1).toString()),
        _cell(subject.name, left: true, bold: true),
        _cell(_number(subject.coefficient)),
        _cell(score == null ? '—' : _number(score)),
        _cell(GradeCalculator.mention(score, data.profile)),
      ],
    ));
  }
  tableRows.add(pw.TableRow(decoration: pw.BoxDecoration(color: PdfColor(0.96, 0.95, 0.97)), children: <pw.Widget>[
    _cell(''),
    _cell('TOTAUX', left: true, bold: true),
    _cell(_number(totalCoefficient), bold: true),
    _cell(totalCoefficient == 0 ? '—' : _number(weightedTotal / totalCoefficient), bold: true),
    _cell(''),
  ]));

  pdf.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 30),
    build: (context) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: <pw.Widget>[
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
          _small(data.profile.ministry, navy),
          _small(data.profile.region, navy),
          _small(data.profile.district, navy),
        ])),
        pw.Expanded(flex: 2, child: pw.Column(children: <pw.Widget>[
          pw.Text('RÉPUBLIQUE DE GUINÉE', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 16, color: navy, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 3),
          pw.Text('Travail · Justice · Solidarité', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 9, color: gray)),
          pw.Container(width: 180, margin: const pw.EdgeInsets.only(top: 6), height: 1, color: gray),
        ])),
        pw.Expanded(child: pw.Align(alignment: pw.Alignment.topRight, child: pw.Container(width: 38, height: 38, decoration: pw.BoxDecoration(border: pw.Border.all(color: rose, width: 2), shape: pw.BoxShape.circle), alignment: pw.Alignment.center, child: pw.Text('CS', style: pw.TextStyle(color: rose, fontWeight: pw.FontWeight.bold, fontSize: 11))))),
      ]),
      pw.SizedBox(height: 16),
      pw.Row(children: <pw.Widget>[
        pw.Container(width: 92, height: 20, color: PdfColor(0.86, 0.18, 0.27)),
        pw.Container(width: 92, height: 20, color: PdfColor(0.93, 0.79, 0.20)),
        pw.Container(width: 34, height: 20, color: PdfColor(0.12, 0.60, 0.38)),
        pw.SizedBox(width: 13),
        pw.Expanded(child: pw.Column(children: <pw.Widget>[
          pw.Text(data.profile.schoolName.toUpperCase(), textAlign: pw.TextAlign.center, style: pw.TextStyle(color: navy, fontWeight: pw.FontWeight.bold, fontSize: 11)),
          pw.SizedBox(height: 4),
          pw.Text(data.profile.slogan, textAlign: pw.TextAlign.center, style: pw.TextStyle(color: gray, fontSize: 9)),
        ])),
      ]),
      pw.SizedBox(height: 14),
      pw.Container(height: 5, color: navy),
      pw.SizedBox(height: 18),
      pw.Center(child: pw.Text('BULLETIN DE NOTES ' + period.toUpperCase(), style: pw.TextStyle(color: navy, fontSize: 17, decoration: pw.TextDecoration.underline, fontWeight: pw.FontWeight.bold))),
      pw.SizedBox(height: 20),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
          _identity('Matricule', student.registrationNumber),
          _identity('Nom', student.lastName),
          _identity('Prénom', student.firstName),
          _identity('Né(e) le', student.birthDate == null ? '' : _date(student.birthDate!)),
          _identity('Parent / tuteur', student.guardianName),
          _identity('Téléphone parent', student.guardianPhone),
        ])),
        pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: <pw.Widget>[
          _identity('Évaluation', period),
          _identity('Année scolaire', data.profile.schoolYear),
          _identity('Classe', data.profile.className),
          _identity('Lieu de naissance', student.birthPlace),
        ])),
      ]),
      pw.SizedBox(height: 18),
      pw.Table(
        border: pw.TableBorder.all(color: PdfColor(0.23, 0.25, 0.30), width: .65),
        columnWidths: <int, pw.TableColumnWidth>{
          0: const pw.FixedColumnWidth(30),
          1: const pw.FlexColumnWidth(2.6),
          2: const pw.FlexColumnWidth(1.2),
          3: const pw.FlexColumnWidth(1),
          4: const pw.FlexColumnWidth(1.7),
        },
        children: tableRows,
      ),
      pw.SizedBox(height: 14),
      pw.Row(children: <pw.Widget>[
        pw.Expanded(child: _summary('MOYENNE GÉNÉRALE', average == null ? '—' : _number(average), navy)),
        pw.Expanded(child: _summary('RANG', rank == null ? '—' : rank.toString(), navy)),
      ]),
      pw.SizedBox(height: 9),
      pw.Row(children: <pw.Widget>[
        pw.Expanded(child: _summary('APPRÉCIATION', GradeCalculator.mention(average), navy)),
        pw.Expanded(child: _summary('MENTION', GradeCalculator.mention(average), rose)),
      ]),
      pw.SizedBox(height: 9),
      pw.Align(alignment: pw.Alignment.centerLeft, child: _summary('DÉCISION', GradeCalculator.decision(average, data.profile, annual: period == SchoolPeriods.annual), navy)),
      pw.Spacer(),
      pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text(data.profile.city + ', le ' + _date(DateTime.now()), style: pw.TextStyle(color: navy, fontSize: 10))),
      pw.SizedBox(height: 20),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: <pw.Widget>[
        pw.Expanded(child: pw.Center(child: pw.Text('PARENT / TUTEUR(RICE)', style: pw.TextStyle(color: navy, fontWeight: pw.FontWeight.bold, fontSize: 9)))),
        pw.Expanded(child: pw.Column(children: <pw.Widget>[
          pw.Text(data.profile.director.isEmpty ? 'DIRECTION' : data.profile.director.toUpperCase(), style: pw.TextStyle(color: navy, fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 38),
          pw.Container(width: 140, height: .7, color: gray),
          pw.SizedBox(height: 4),
          pw.Text('Signature et cachet', style: pw.TextStyle(color: gray, fontSize: 8)),
        ])),
      ]),
    ]),
  ));
  return Uint8List.fromList(await pdf.save());
}

pw.Widget _cell(String text, {bool left = false, bool white = false, bool bold = false}) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      alignment: left ? pw.Alignment.centerLeft : pw.Alignment.center,
      child: pw.Text(text, style: pw.TextStyle(
        fontSize: 8.5,
        color: white ? PdfColors.white : PdfColor(0.10, 0.15, 0.25),
        fontWeight: bold || white ? pw.FontWeight.bold : pw.FontWeight.normal,
      )),
    );

pw.Widget _small(String text, PdfColor color) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 8, color: color, fontWeight: pw.FontWeight.bold)),
    );

pw.Widget _identity(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.RichText(text: pw.TextSpan(children: <pw.TextSpan>[
        pw.TextSpan(text: label + ' : ', style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
        pw.TextSpan(text: value, style: pw.TextStyle(fontSize: 9, color: PdfColors.black, fontWeight: pw.FontWeight.bold)),
      ])),
    );

pw.Widget _summary(String label, String value, PdfColor color) => pw.Row(children: <pw.Widget>[
      pw.Text(label + '  :  ', style: pw.TextStyle(fontSize: 8.5, color: color, fontWeight: pw.FontWeight.bold)),
      pw.Text(value, style: pw.TextStyle(fontSize: 9.5, color: color, fontWeight: pw.FontWeight.bold)),
    ]);

String _number(double value) => value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2).replaceAll('.', ',');
String _date(DateTime date) => date.day.toString().padLeft(2, '0') + '/' + date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
