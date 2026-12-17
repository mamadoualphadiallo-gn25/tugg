import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/school_data.dart';
import '../services/grade_calculator.dart';
import '../widgets/ui.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.controller, required this.onPrintStudent});

  final AppController controller;
  final Future<void> Function(Student) onPrintStudent;

  @override
  Widget build(BuildContext context) {
    final students = List<Student>.from(controller.data.students)
      ..sort((a, b) {
        final av = GradeCalculator.averageFor(controller.data, a.id, controller.selectedPeriod) ?? -1;
        final bv = GradeCalculator.averageFor(controller.data, b.id, controller.selectedPeriod) ?? -1;
        return bv.compareTo(av);
      });
    final averages = students.map((student) => GradeCalculator.averageFor(controller.data, student.id, controller.selectedPeriod)).whereType<double>().toList();
    final classAverage = averages.isEmpty ? null : averages.reduce((a, b) => a + b) / averages.length;
    final below = averages.where((value) => value < 10).length;
    return ListView(padding: const EdgeInsets.fromLTRB(28, 26, 28, 34), children: <Widget>[
      PageHeader(
        title: 'Bulletins et classement',
        subtitle: 'Consultez les résultats puis imprimez le bulletin individuel au format A4.',
        trailing: SizedBox(
          width: 210,
          child: DropdownButtonFormField<String>(
            value: controller.selectedPeriod,
            decoration: const InputDecoration(isDense: true, prefixIcon: Icon(Icons.calendar_month_outlined)),
            items: SchoolPeriods.all.map((period) => DropdownMenuItem(value: period, child: Text(period))).toList(),
            onChanged: (value) {
              if (value != null) controller.selectPeriod(value);
            },
          ),
        ),
      ),
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth > 850 ? 3 : 1;
        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: count == 1 ? 4.4 : 2.5,
          children: <Widget>[
            MetricCard(label: 'Moyenne de classe', value: classAverage == null ? '—' : _number(classAverage), icon: Icons.analytics_outlined, color: AppColors.blue, note: controller.selectedPeriod),
            MetricCard(label: 'Élèves classés', value: averages.length.toString(), icon: Icons.format_list_numbered_rounded, color: AppColors.green, note: 'Avec au moins une note'),
            MetricCard(label: 'Sous 10 / 20', value: below.toString(), icon: Icons.trending_down_rounded, color: AppColors.amber, note: 'Suivi pédagogique'),
          ],
        );
      }),
      const SizedBox(height: 18),
      if (students.isEmpty)
        const SurfaceCard(child: EmptyState(title: 'Aucun bulletin disponible', message: 'Importez les notes mensuelles pour calculer les moyennes et les rangs.', icon: Icons.description_outlined))
      else
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: const BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
              child: const Row(children: <Widget>[
                SizedBox(width: 48, child: Text('RANG', style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
                Expanded(child: Text('ÉLÈVE', style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
                SizedBox(width: 120, child: Text('MOYENNE', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
                SizedBox(width: 145, child: Text('MENTION', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
                SizedBox(width: 125, child: Text('BULLETIN', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
              ]),
            ),
            for (final student in students)
              _ReportRow(
                student: student,
                average: GradeCalculator.averageFor(controller.data, student.id, controller.selectedPeriod),
                rank: GradeCalculator.rankFor(controller.data, student.id, controller.selectedPeriod),
                onPrint: () => onPrintStudent(student),
              ),
          ]),
        ),
    ]);
  }

  static String _number(double value) => value.toStringAsFixed(2).replaceAll('.', ',');
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.student, required this.average, required this.rank, required this.onPrint});
  final Student student;
  final double? average;
  final int? rank;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) => Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
        child: Row(children: <Widget>[
          SizedBox(width: 48, child: Text(rank == null ? '—' : rank.toString().padLeft(2, '0'), style: const TextStyle(color: AppColors.navySoft, fontWeight: FontWeight.w800))),
          Expanded(child: Text(student.fullName, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700))),
          SizedBox(width: 120, child: Center(child: Text(average == null ? '—' : average!.toStringAsFixed(2).replaceAll('.', ',') + ' /20', style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)))),
          SizedBox(width: 145, child: Center(child: Text(GradeCalculator.mention(average), style: TextStyle(color: average != null && average! >= 10 ? AppColors.green : AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600)))),
          SizedBox(width: 125, child: Center(child: IconButton(tooltip: 'Imprimer le bulletin', onPressed: onPrint, icon: const Icon(Icons.print_rounded, color: AppColors.rose)))),
        ]),
      );
}
