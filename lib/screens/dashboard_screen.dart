import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/school_data.dart';
import '../services/grade_calculator.dart';
import '../widgets/ui.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller, required this.onShowStudents});

  final AppController controller;
  final VoidCallback onShowStudents;

  @override
  Widget build(BuildContext context) {
    final data = controller.data;
    final scored = data.grades.where((grade) => grade.score != null).length;
    final average = GradeCalculator.classAverage(data, controller.selectedPeriod);
    final students = List<Student>.from(data.students)
      ..sort((a, b) {
        final av = GradeCalculator.averageFor(data, b.id, controller.selectedPeriod) ?? -1;
        final bv = GradeCalculator.averageFor(data, a.id, controller.selectedPeriod) ?? -1;
        return av.compareTo(bv);
      });
    return ListView(padding: const EdgeInsets.fromLTRB(28, 26, 28, 34), children: <Widget>[
      PageHeader(
        title: 'Bonjour, équipe pédagogique',
        subtitle: data.profile.schoolName + '  ·  ' + data.profile.className + '  ·  ' + data.profile.schoolYear,
      ),
      LayoutBuilder(builder: (context, constraints) {
        final count = constraints.maxWidth > 1180 ? 4 : constraints.maxWidth > 650 ? 2 : 1;
        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 13,
          mainAxisSpacing: 13,
          childAspectRatio: count == 1 ? 4.4 : count == 2 ? 2.35 : 1.75,
          children: <Widget>[
            MetricCard(label: 'Élèves inscrits', value: data.students.length.toString(), icon: Icons.groups_rounded, color: AppColors.blue, note: 'Dans la classe'),
            MetricCard(label: 'Matières', value: data.subjects.length.toString(), icon: Icons.menu_book_rounded, color: AppColors.rose, note: 'Coefficients configurés'),
            MetricCard(label: 'Notes saisies', value: scored.toString(), icon: Icons.task_alt_rounded, color: AppColors.green, note: 'Toutes périodes'),
            MetricCard(label: 'Moyenne de classe', value: average == null ? '—' : _number(average), icon: Icons.insights_rounded, color: AppColors.amber, note: controller.selectedPeriod),
          ],
        );
      }),
      const SizedBox(height: 19),
      SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Row(children: <Widget>[
          Container(width: 42, height: 42, decoration: BoxDecoration(color: AppColors.roseLight, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.calendar_month_rounded, color: AppColors.rose)),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text('Période consultée', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700)),
            SizedBox(height: 3),
            Text('Les indicateurs et les rangs suivent cette période.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ])),
          SizedBox(
            width: 205,
            child: DropdownButtonFormField<String>(
              value: controller.selectedPeriod,
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              items: SchoolPeriods.all.map((period) => DropdownMenuItem(value: period, child: Text(period))).toList(),
              onChanged: (value) {
                if (value != null) controller.selectPeriod(value);
              },
            ),
          ),
        ]),
      ),
      const SizedBox(height: 22),
      Row(children: <Widget>[
        const Expanded(child: Text('Meilleurs résultats', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy))),
        TextButton.icon(onPressed: onShowStudents, icon: const Icon(Icons.arrow_forward_rounded, size: 17), label: const Text('Tous les élèves')),
      ]),
      const SizedBox(height: 8),
      if (students.isEmpty)
        const SurfaceCard(child: EmptyState(title: 'Votre classe est prête', message: 'Importez le classeur Excel pour charger les inscriptions et toutes les notes mensuelles.', icon: Icons.upload_file_rounded))
      else
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(children: <Widget>[
            for (final student in students.take(7))
              _StudentResultRow(student: student, rank: GradeCalculator.rankFor(data, student.id, controller.selectedPeriod), average: GradeCalculator.averageFor(data, student.id, controller.selectedPeriod), last: student == students.take(7).last),
          ]),
        ),
      const SizedBox(height: 20),
      SurfaceCard(
        padding: const EdgeInsets.all(18),
        child: Row(children: <Widget>[
          Container(width: 45, height: 45, decoration: BoxDecoration(color: const Color(0xFFE7F6F1), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.verified_user_outlined, color: AppColors.green)),
          const SizedBox(width: 13),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text('Vos données restent sur cet ordinateur', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Une sauvegarde JSON peut être exportée depuis le haut de la fenêtre.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ])),
        ]),
      ),
    ]);
  }

  static String _number(double value) => value.toStringAsFixed(2).replaceAll('.', ',');
}

class _StudentResultRow extends StatelessWidget {
  const _StudentResultRow({required this.student, required this.rank, required this.average, required this.last});
  final Student student;
  final int? rank;
  final double? average;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(children: <Widget>[
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: rank == 1 ? const Color(0xFFFFF2D8) : AppColors.canvas, borderRadius: BorderRadius.circular(11)),
            child: Text(rank?.toString() ?? '—', style: TextStyle(color: rank == 1 ? AppColors.amber : AppColors.navySoft, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(student.fullName, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(student.registrationNumber.isEmpty ? 'Sans matricule' : 'Matricule ' + student.registrationNumber, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ])),
          Text(average == null ? '—' : average!.toStringAsFixed(2).replaceAll('.', ',') + ' /20', style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
        ]),
      );
}
