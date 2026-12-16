import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../models/school_data.dart';
import '../widgets/ui.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  String? subjectId;
  final Map<String, String> drafts = <String, String>{};
  bool saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureSubject();
  }

  @override
  void didUpdateWidget(covariant GradesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureSubject();
  }

  void _ensureSubject() {
    final subjects = widget.controller.data.subjects;
    if (subjects.isNotEmpty && !subjects.any((subject) => subject.id == subjectId)) {
      subjectId = subjects.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final students = List<Student>.from(controller.data.students)
      ..sort((a, b) => a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase()));
    final subjects = controller.data.subjects;
    Subject? selectedSubject;
    for (final subject in subjects) {
      if (subject.id == subjectId) {
        selectedSubject = subject;
        break;
      }
    }
    return ListView(padding: const EdgeInsets.fromLTRB(28, 26, 28, 34), children: <Widget>[
      const PageHeader(title: 'Saisie des notes', subtitle: 'Enregistrez une matière pour toute la classe, période par période.'),
      SurfaceCard(
        child: Row(children: <Widget>[
          Expanded(child: DropdownButtonFormField<String>(
            value: controller.selectedPeriod,
            decoration: const InputDecoration(labelText: 'Période', prefixIcon: Icon(Icons.calendar_month_outlined)),
            items: SchoolPeriods.all.map((period) => DropdownMenuItem(value: period, child: Text(period))).toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => drafts.clear());
              controller.selectPeriod(value);
            },
          )),
          const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<String>(
            value: selectedSubject?.id,
            decoration: const InputDecoration(labelText: 'Matière', prefixIcon: Icon(Icons.menu_book_outlined)),
            items: subjects.map((subject) => DropdownMenuItem(value: subject.id, child: Text(subject.name + '  ·  coef. ' + _coefficient(subject.coefficient)))).toList(),
            onChanged: (value) => setState(() {
              subjectId = value;
              drafts.clear();
            }),
          )),
          const SizedBox(width: 13),
          FilledButton.icon(
            onPressed: drafts.isEmpty || saving || selectedSubject == null ? null : () => _save(selectedSubject!.id, controller.selectedPeriod),
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17)),
            icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded, size: 18),
            label: const Text('Enregistrer'),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      if (students.isEmpty)
        const SurfaceCard(child: EmptyState(title: 'Aucun élève à noter', message: 'Importez le classeur ou créez les fiches élèves avant de saisir les notes.', icon: Icons.edit_note_rounded))
      else if (selectedSubject == null)
        const SurfaceCard(child: EmptyState(title: 'Aucune matière', message: 'Ajoutez une matière dans la page Établissement.', icon: Icons.menu_book_outlined))
      else
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 14),
              decoration: const BoxDecoration(color: Color(0xFFFFF4F9), borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
              child: Row(children: <Widget>[
                Expanded(child: Text('Notes de ' + selectedSubject.name, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800))),
                Text('Coefficient ' + _coefficient(selectedSubject.coefficient), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(width: 20),
                const SizedBox(width: 102, child: Text('NOTE /20', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w800))),
              ]),
            ),
            for (var index = 0; index < students.length; index++)
              _GradeRow(
                student: students[index],
                number: index + 1,
                fieldKey: selectedSubject.id + controller.selectedPeriod + students[index].id,
                initial: drafts[students[index].id] ?? _existing(students[index].id, selectedSubject.id, controller.selectedPeriod),
                dirty: drafts.containsKey(students[index].id),
                onChanged: (value) => setState(() => drafts[students[index].id] = value),
              ),
          ]),
        ),
      const SizedBox(height: 12),
      const Text('Les notes vides sont ignorées. La note 0 est conservée et compte dans la moyenne.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
    ]);
  }

  String _existing(String studentId, String subject, String period) {
    final value = widget.controller.score(studentId, subject, period);
    if (value == null) return '';
    return value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2).replaceAll('.', ',');
  }

  Future<void> _save(String subject, String period) async {
    final parsed = <String, double?>{};
    for (final entry in drafts.entries) {
      final value = entry.value.trim().replaceAll(',', '.');
      if (value.isEmpty) {
        parsed[entry.key] = null;
        continue;
      }
      final score = double.tryParse(value);
      if (score == null || score < 0 || score > 20) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chaque note doit être comprise entre 0 et 20.')));
        return;
      }
      parsed[entry.key] = score;
    }
    setState(() => saving = true);
    await widget.controller.saveScores(parsed, subject, period);
    if (mounted) {
      setState(() {
        saving = false;
        drafts.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes enregistrées.')));
    }
  }

  static String _coefficient(double value) => value.toString().replaceAll('.', ',');
}

class _GradeRow extends StatelessWidget {
  const _GradeRow({required this.student, required this.number, required this.fieldKey, required this.initial, required this.dirty, required this.onChanged});
  final Student student;
  final int number;
  final String fieldKey;
  final String initial;
  final bool dirty;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 9),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line.withValues(alpha: .8)))),
        child: Row(children: <Widget>[
          SizedBox(width: 34, child: Text(number.toString().padLeft(2, '0'), style: const TextStyle(color: AppColors.muted, fontSize: 11))),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text(student.fullName, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700)),
            Text(student.registrationNumber.isEmpty ? 'Sans matricule' : student.registrationNumber, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          ])),
          Container(
            width: 102,
            decoration: BoxDecoration(color: dirty ? const Color(0xFFFFF4D9) : AppColors.canvas, borderRadius: BorderRadius.circular(11), border: Border.all(color: dirty ? AppColors.amber : AppColors.line)),
            child: TextFormField(
              key: ValueKey<String>(fieldKey),
              initialValue: initial,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}([,.]\d{0,2})?$'))],
              decoration: const InputDecoration(hintText: '—', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9)),
              onChanged: onChanged,
            ),
          ),
        ]),
      );
}
