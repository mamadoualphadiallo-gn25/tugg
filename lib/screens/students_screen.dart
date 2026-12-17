import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/school_data.dart';
import '../services/grade_calculator.dart';
import '../widgets/ui.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key, required this.controller, required this.onPrintStudent});

  final AppController controller;
  final Future<void> Function(Student) onPrintStudent;

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final TextEditingController searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final students = widget.controller.data.students.where((student) {
      final search = query.trim().toLowerCase();
      return search.isEmpty ||
          student.fullName.toLowerCase().contains(search) ||
          student.registrationNumber.toLowerCase().contains(search);
    }).toList()
      ..sort((a, b) => a.lastName.toLowerCase().compareTo(b.lastName.toLowerCase()));

    return ListView(padding: const EdgeInsets.fromLTRB(28, 26, 28, 34), children: <Widget>[
      PageHeader(
        title: 'Répertoire des élèves',
        subtitle: widget.controller.data.students.length.toString() + ' élèves enregistrés dans la classe',
        trailing: FilledButton.icon(
          onPressed: () => _editStudent(),
          style: FilledButton.styleFrom(backgroundColor: AppColors.rose, foregroundColor: Colors.white),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: const Text('Ajouter un élève'),
        ),
      ),
      TextField(
        controller: searchController,
        onChanged: (value) => setState(() => query = value),
        decoration: const InputDecoration(
          hintText: 'Rechercher par nom ou matricule',
          prefixIcon: Icon(Icons.search_rounded),
        ),
      ),
      const SizedBox(height: 18),
      if (students.isEmpty)
        const SurfaceCard(child: EmptyState(title: 'Aucun élève trouvé', message: 'Importez votre classeur ou ajoutez le premier élève.', icon: Icons.person_search_rounded))
      else
        ...students.map((student) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StudentCard(
                student: student,
                average: GradeCalculator.averageFor(widget.controller.data, student.id, widget.controller.selectedPeriod),
                rank: GradeCalculator.rankFor(widget.controller.data, student.id, widget.controller.selectedPeriod),
                period: widget.controller.selectedPeriod,
                onEdit: () => _editStudent(student),
                onDelete: () => _deleteStudent(student),
                onPrint: () => widget.onPrintStudent(student),
              ),
            )),
    ]);
  }

  Future<void> _editStudent([Student? student]) async {
    final formKey = GlobalKey<FormState>();
    final registration = TextEditingController(text: student?.registrationNumber ?? '');
    final lastName = TextEditingController(text: student?.lastName ?? '');
    final firstName = TextEditingController(text: student?.firstName ?? '');
    final sex = TextEditingController(text: student?.sex ?? '');
    final birthPlace = TextEditingController(text: student?.birthPlace ?? '');
    final birthDate = TextEditingController(text: student?.birthDate == null ? '' : _date(student!.birthDate!));
    final guardianName = TextEditingController(text: student?.guardianName ?? '');
    final guardianPhone = TextEditingController(text: student?.guardianPhone ?? '');
    final observations = TextEditingController(text: student?.observations ?? '');

    final result = await showDialog<Student>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(student == null ? 'Nouvel élève' : 'Modifier la fiche élève'),
        content: SizedBox(
          width: 470,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                TextFormField(controller: registration, decoration: const InputDecoration(labelText: 'Matricule')),
                const SizedBox(height: 10),
                Row(children: <Widget>[
                  Expanded(child: TextFormField(controller: lastName, decoration: const InputDecoration(labelText: 'Nom'), validator: (value) => (value ?? '').trim().isEmpty ? 'Nom obligatoire' : null)),
                  const SizedBox(width: 10),
                  Expanded(child: TextFormField(controller: firstName, decoration: const InputDecoration(labelText: 'Prénom'), validator: (value) => (value ?? '').trim().isEmpty ? 'Prénom obligatoire' : null)),
                ]),
                const SizedBox(height: 10),
                Row(children: <Widget>[
                  Expanded(child: TextFormField(controller: sex, decoration: const InputDecoration(labelText: 'Sexe'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextFormField(controller: birthDate, decoration: const InputDecoration(labelText: 'Naissance (JJ/MM/AAAA)'))),
                ]),
                const SizedBox(height: 10),
                TextFormField(controller: birthPlace, decoration: const InputDecoration(labelText: 'Lieu de naissance')),
                const SizedBox(height: 10),
                Row(children: <Widget>[
                  Expanded(child: TextFormField(controller: guardianName, decoration: const InputDecoration(labelText: 'Parent / tuteur'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextFormField(controller: guardianPhone, decoration: const InputDecoration(labelText: 'Téléphone du parent'))),
                ]),
                const SizedBox(height: 10),
                TextFormField(controller: observations, maxLines: 2, decoration: const InputDecoration(labelText: 'Observations')),
              ]),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(
                dialogContext,
                Student(
                  id: student?.id,
                  registrationNumber: registration.text.trim(),
                  lastName: lastName.text.trim(),
                  firstName: firstName.text.trim(),
                  sex: sex.text.trim(),
                  birthDate: _parseDate(birthDate.text),
                  birthPlace: birthPlace.text.trim(),
                  guardianName: guardianName.text.trim(),
                  guardianPhone: guardianPhone.text.trim(),
                  observations: observations.text.trim(),
                ),
              );
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    registration.dispose();
    lastName.dispose();
    firstName.dispose();
    sex.dispose();
    birthDate.dispose();
    birthPlace.dispose();
    guardianName.dispose();
    guardianPhone.dispose();
    observations.dispose();
    if (result != null) await widget.controller.saveStudent(result);
  }

  Future<void> _deleteStudent(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Retirer cet élève ?'),
        content: Text('La fiche et les notes de ' + student.fullName + ' seront supprimées.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed == true) await widget.controller.deleteStudent(student.id);
  }

  static DateTime? _parseDate(String source) {
    final parts = source.trim().split('/');
    if (parts.length != 3) return DateTime.tryParse(source);
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  static String _date(DateTime date) =>
      date.day.toString().padLeft(2, '0') + '/' + date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({
    required this.student,
    required this.average,
    required this.rank,
    required this.period,
    required this.onEdit,
    required this.onDelete,
    required this.onPrint,
  });

  final Student student;
  final double? average;
  final int? rank;
  final String period;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) => SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
        child: Row(children: <Widget>[
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(color: AppColors.roseLight, borderRadius: BorderRadius.circular(14)),
            child: Center(child: Text(_initials(student.fullName), style: const TextStyle(color: AppColors.rose, fontWeight: FontWeight.w800))),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Text(student.fullName, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text((student.registrationNumber.isEmpty ? 'Sans matricule' : student.registrationNumber) +
                  (student.sex.isEmpty ? '' : '   ·   ' + student.sex) +
                  (student.birthPlace.isEmpty ? '' : '   ·   ' + student.birthPlace) +
                  (student.guardianName.isEmpty ? '' : '   ·   Parent : ' + student.guardianName) +
                  (student.guardianPhone.isEmpty ? '' : '   ·   ' + student.guardianPhone),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          ),
          if (average != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(color: average! >= 10 ? const Color(0xFFEAF7F2) : const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(11)),
              child: Column(children: <Widget>[
                Text(average!.toStringAsFixed(2).replaceAll('.', ','), style: TextStyle(color: average! >= 10 ? AppColors.green : const Color(0xFFC64D54), fontWeight: FontWeight.w800)),
                Text('Rang ' + (rank?.toString() ?? '—') + ' · ' + period, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
              ]),
            ),
          const SizedBox(width: 5),
          IconButton(tooltip: 'Imprimer le bulletin', onPressed: onPrint, icon: const Icon(Icons.print_outlined, color: AppColors.navySoft)),
          IconButton(tooltip: 'Modifier', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, color: AppColors.navySoft)),
          IconButton(tooltip: 'Supprimer', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFBF5960))),
        ]),
      );

  static String _initials(String name) {
    final words = name.split(' ').where((word) => word.isNotEmpty).take(2);
    return words.map((word) => word.substring(0, 1).toUpperCase()).join();
  }
}
