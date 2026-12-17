import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../models/school_data.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController schoolName;
  late final TextEditingController slogan;
  late final TextEditingController ministry;
  late final TextEditingController region;
  late final TextEditingController district;
  late final TextEditingController year;
  late final TextEditingController className;
  late final TextEditingController city;
  late final TextEditingController teacher;
  late final TextEditingController director;
  late final TextEditingController passThreshold;
  late final TextEditingController passDecision;
  late final TextEditingController failDecision;
  late final TextEditingController annualPassDecision;
  late final TextEditingController annualFailDecision;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.data.profile;
    schoolName = TextEditingController(text: p.schoolName);
    slogan = TextEditingController(text: p.slogan);
    ministry = TextEditingController(text: p.ministry);
    region = TextEditingController(text: p.region);
    district = TextEditingController(text: p.district);
    year = TextEditingController(text: p.schoolYear);
    className = TextEditingController(text: p.className);
    city = TextEditingController(text: p.city);
    teacher = TextEditingController(text: p.classTeacher);
    director = TextEditingController(text: p.director);
    passThreshold = TextEditingController(text: p.passThreshold.toString().replaceAll('.', ','));
    passDecision = TextEditingController(text: p.passDecision);
    failDecision = TextEditingController(text: p.failDecision);
    annualPassDecision = TextEditingController(text: p.annualPassDecision);
    annualFailDecision = TextEditingController(text: p.annualFailDecision);
  }

  @override
  void dispose() {
    for (final c in <TextEditingController>[schoolName, slogan, ministry, region, district, year, className, city, teacher, director, passThreshold, passDecision, failDecision, annualPassDecision, annualFailDecision]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(28, 26, 28, 34), children: <Widget>[
        const PageHeader(title: 'Établissement et paramètres', subtitle: 'Ces informations apparaissent sur les bulletins imprimés.'),
        SurfaceCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            const Text('Identité de l’établissement', style: TextStyle(color: AppColors.navy, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 15),
            TextField(controller: schoolName, decoration: const InputDecoration(labelText: 'Nom de l’école')),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              Expanded(child: TextField(controller: ministry, decoration: const InputDecoration(labelText: 'Ministère'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: slogan, decoration: const InputDecoration(labelText: 'Devise de l’école'))),
            ]),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              Expanded(child: TextField(controller: region, decoration: const InputDecoration(labelText: 'Inspection régionale'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: district, decoration: const InputDecoration(labelText: 'Direction préfectorale / communale'))),
            ]),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              Expanded(child: TextField(controller: className, decoration: const InputDecoration(labelText: 'Classe'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: year, decoration: const InputDecoration(labelText: 'Année scolaire'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: city, decoration: const InputDecoration(labelText: 'Ville'))),
            ]),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              Expanded(child: TextField(controller: teacher, decoration: const InputDecoration(labelText: 'Professeur principal'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: director, decoration: const InputDecoration(labelText: 'Directeur / directrice'))),
            ]),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              SizedBox(width: 150, child: TextField(controller: passThreshold, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Seuil de réussite / 20'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: passDecision, decoration: const InputDecoration(labelText: 'Décision si réussite'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: failDecision, decoration: const InputDecoration(labelText: 'Décision si échec'))),
            ]),
            const SizedBox(height: 11),
            Row(children: <Widget>[
              Expanded(child: TextField(controller: annualPassDecision, decoration: const InputDecoration(labelText: 'Décision annuelle si réussite'))),
              const SizedBox(width: 11),
              Expanded(child: TextField(controller: annualFailDecision, decoration: const InputDecoration(labelText: 'Décision annuelle si échec'))),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 7, runSpacing: 4, children: <Widget>[
              for (final rule in widget.controller.data.profile.mentionRules)
                Chip(label: Text(rule.label + ' ≥ ' + rule.minimum.toString().replaceAll('.', ','))),
            ]),
            const SizedBox(height: 15),
            Align(alignment: Alignment.centerRight, child: FilledButton.icon(
              onPressed: saving ? null : _saveProfile,
              style: FilledButton.styleFrom(backgroundColor: AppColors.rose, foregroundColor: Colors.white),
              icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded, size: 18),
              label: const Text('Enregistrer les informations'),
            )),
          ]),
        ),
        const SizedBox(height: 18),
        SurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(children: <Widget>[
            Padding(padding: const EdgeInsets.fromLTRB(18, 16, 12, 13), child: Row(children: <Widget>[
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text('Matières et coefficients', style: TextStyle(color: AppColors.navy, fontSize: 16, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('Les coefficients servent au calcul des moyennes mensuelles.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
              ])),
              FilledButton.icon(onPressed: _addSubject, style: FilledButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white), icon: const Icon(Icons.add_rounded, size: 17), label: const Text('Ajouter')),
            ])),
            const Divider(height: 1, color: AppColors.line),
            for (final subject in widget.controller.data.subjects)
              _SubjectEditor(
                key: ValueKey<String>(subject.id),
                subject: subject,
                onSave: (coefficient) async {
                  subject.coefficient = coefficient;
                  await widget.controller.saveSubject(subject);
                },
                onDelete: () => _deleteSubject(subject),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        const SurfaceCard(child: Row(children: <Widget>[
          Icon(Icons.folder_copy_outlined, color: AppColors.blue, size: 25),
          SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            Text('Sauvegarde locale', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
            SizedBox(height: 4),
            Text('Les données sont enregistrées automatiquement sur cet ordinateur. Utilisez les boutons du haut pour exporter ou restaurer une sauvegarde JSON.', style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.45)),
          ])),
        ])),
      ]);

  Future<void> _saveProfile() async {
    setState(() => saving = true);
    final profile = SchoolProfile(
      schoolName: schoolName.text.trim(),
      slogan: slogan.text.trim(),
      ministry: ministry.text.trim(),
      region: region.text.trim(),
      district: district.text.trim(),
      schoolYear: year.text.trim(),
      className: className.text.trim(),
      city: city.text.trim(),
      classTeacher: teacher.text.trim(),
      director: director.text.trim(),
      passThreshold: double.tryParse(passThreshold.text.replaceAll(',', '.')) ?? widget.controller.data.profile.passThreshold,
      passDecision: passDecision.text.trim(),
      failDecision: failDecision.text.trim(),
      annualPassDecision: annualPassDecision.text.trim(),
      annualFailDecision: annualFailDecision.text.trim(),
      mentionRules: widget.controller.data.profile.mentionRules,
    );
    await widget.controller.updateProfile(profile);
    if (mounted) {
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informations enregistrées.')));
    }
  }

  Future<void> _addSubject() async {
    final name = TextEditingController();
    final coef = TextEditingController(text: '1');
    final result = await showDialog<Subject>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Ajouter une matière'),
        content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Nom de la matière')),
          const SizedBox(height: 12),
          TextField(controller: coef, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coefficient')),
        ])),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
          FilledButton(onPressed: () {
            final value = double.tryParse(coef.text.replaceAll(',', '.'));
            if (name.text.trim().isEmpty || value == null || value <= 0) return;
            Navigator.pop(d, Subject(name: name.text.trim(), coefficient: value, order: widget.controller.data.subjects.length + 1));
          }, child: const Text('Ajouter')),
        ],
      ),
    );
    name.dispose();
    coef.dispose();
    if (result != null) await widget.controller.saveSubject(result);
  }

  Future<void> _deleteSubject(Subject subject) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Supprimer cette matière ?'),
        content: Text('Les notes de « ' + subject.name + ' » seront aussi supprimées.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) await widget.controller.deleteSubject(subject.id);
  }
}

class _SubjectEditor extends StatelessWidget {
  const _SubjectEditor({super.key, required this.subject, required this.onSave, required this.onDelete});
  final Subject subject;
  final Future<void> Function(double) onSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
        child: Row(children: <Widget>[
          Expanded(child: Text(subject.name, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600))),
          SizedBox(width: 118, child: TextFormField(
            key: ValueKey<String>(subject.id + subject.coefficient.toString()),
            initialValue: subject.coefficient.toString().replaceAll('.', ','),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'Coefficient', isDense: true),
            onFieldSubmitted: (value) {
              final parsed = double.tryParse(value.replaceAll(',', '.'));
              if (parsed != null && parsed > 0) onSave(parsed);
            },
          )),
          IconButton(onPressed: onDelete, tooltip: 'Supprimer la matière', icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFBF5960))),
        ]),
      );
}
