import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'app_controller.dart';
import 'models/school_data.dart';
import 'services/data_store.dart';
import 'services/report_pdf.dart';
import 'screens/dashboard_screen.dart';
import 'screens/grades_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/students_screen.dart';
import 'widgets/ui.dart';

void main() => runApp(const BulletinScolaireApp());

class BulletinScolaireApp extends StatefulWidget {
  const BulletinScolaireApp({super.key});

  @override
  State<BulletinScolaireApp> createState() => _BulletinScolaireAppState();
}

class _BulletinScolaireAppState extends State<BulletinScolaireApp> {
  final AppController controller = AppController();

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Bulletin Scolaire',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.rose, brightness: Brightness.light),
          scaffoldBackgroundColor: AppColors.canvas,
          fontFamily: 'Segoe UI',
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.rose, width: 1.5)),
          ),
        ),
        home: _ApplicationFrame(controller: controller),
      );

  Future<void> _importWorkbook(BuildContext context) async {
    try {
      final item = await FilePicker.pickFile(
        dialogTitle: 'Choisir le classeur scolaire',
        type: FileType.custom,
        allowedExtensions: const <String>['xlsx'],
      );
      if (item == null) return;
      final bytes = await item.readAsBytes();
      if (bytes.isEmpty) throw const FormatException('Le fichier sélectionné est vide.');

      var replace = true;
      if (controller.data.students.isNotEmpty) {
        final choice = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Importer le classeur'),
            content: const Text('Le classeur contient les inscriptions, les matières et les notes mensuelles. Si vous aviez déjà importé ce fichier avec des noms incorrects ou 0 note, choisissez « Remplacer les données » pour corriger les anciennes fiches.'),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Fusionner')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Remplacer les données')),
            ],
          ),
        );
        if (choice == null) return;
        replace = choice;
      }
      final result = await controller.importWorkbook(bytes, replace: replace);
      if (!context.mounted) return;
      final guardians = result.data.students.where((student) => student.guardianName.isNotEmpty || student.guardianPhone.isNotEmpty).length;
      final emptyPeriods = result.emptyGradeSheets;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Importation terminée'),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: <Widget>[
                Text(result.data.profile.schoolName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(result.data.profile.className + ' · ' + result.data.profile.schoolYear),
                const SizedBox(height: 12),
                Text(result.studentCount.toString() + ' élèves, dont ' + guardians.toString() + ' avec contact parent/tuteur'),
                Text(result.subjectCount.toString() + ' matières'),
                Text(result.gradeCount.toString() + ' notes importées'),
                const SizedBox(height: 10),
                const Text('Notes par mois', style: TextStyle(fontWeight: FontWeight.w700)),
                for (final entry in result.gradeCounts.entries)
                  Text(entry.key + ' : ' + entry.value.toString()),
                if (emptyPeriods.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    'Aucune note saisie dans : ' + emptyPeriods.join(', ') + '. Ces onglets sont restés vides dans le fichier.',
                    style: const TextStyle(color: Color(0xFF9A5B12)),
                  ),
                ],
              ]),
            ),
          ),
          actions: <Widget>[
            FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fermer')),
          ],
        ),
      );
    } catch (error) {
      final detail = error is FormatException ? error.message.toString() : error.toString();
      _message(context, 'Import impossible : ' + detail, isError: true);
    }
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Enregistrer la sauvegarde',
        fileName: 'bulletin-scolaire-sauvegarde.json',
        bytes: Uint8List.fromList(utf8.encode(DataStore.exportJson(controller.data))),
        allowedExtensions: const <String>['json'],
      );
      if (saved == null) return;
      _message(context, 'La sauvegarde a été enregistrée.');
    } catch (error) {
      _message(context, 'Sauvegarde impossible : ' + error.toString(), isError: true);
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    try {
      final item = await FilePicker.pickFile(
        dialogTitle: 'Choisir une sauvegarde',
        type: FileType.custom,
        allowedExtensions: const <String>['json'],
      );
      if (item == null) return;
      final bytes = await item.readAsBytes();
      if (bytes.isEmpty) throw const FormatException('La sauvegarde est vide.');
      final replace = controller.data.students.isEmpty
          ? true
          : await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Restaurer la sauvegarde'),
                content: const Text('Remplacer les données actuelles ou fusionner les élèves et les notes ?'),
                actions: <Widget>[
                  TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Fusionner')),
                  FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Remplacer')),
                ],
              ),
            );
      if (replace == null) return;
      await controller.importBackup(utf8.decode(bytes), replace: replace);
      _message(context, 'La sauvegarde a été restaurée.');
    } catch (error) {
      _message(context, 'Restauration impossible : ' + error.toString(), isError: true);
    }
  }


  void _message(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? const Color(0xFFB3334D) : AppColors.navy,
      behavior: SnackBarBehavior.floating,
    ));
  }
}

class _ApplicationFrame extends StatefulWidget {
  const _ApplicationFrame({required this.controller});

  final AppController controller;

  @override
  State<_ApplicationFrame> createState() => _ApplicationFrameState();
}

class _ApplicationFrameState extends State<_ApplicationFrame> {
  int selectedPage = 0;

  static const List<_PageInfo> pages = <_PageInfo>[
    _PageInfo('Vue générale', Icons.space_dashboard_rounded),
    _PageInfo('Élèves', Icons.groups_2_rounded),
    _PageInfo('Notes', Icons.edit_note_rounded),
    _PageInfo('Bulletins', Icons.description_rounded),
    _PageInfo('Établissement', Icons.apartment_rounded),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          if (!widget.controller.isReady) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.rose)));
          }
          return Scaffold(
            body: SafeArea(
              child: LayoutBuilder(builder: (context, constraints) {
                final compact = constraints.maxWidth < 980;
                return Row(children: <Widget>[
                  if (!compact)
                    _SideMenu(
                      selected: selectedPage,
                      pages: pages,
                      school: widget.controller.data.profile.schoolName,
                      onSelect: (index) => setState(() => selectedPage = index),
                    )
                  else
                    _CompactMenu(
                      selected: selectedPage,
                      pages: pages,
                      onSelect: (index) => setState(() => selectedPage = index),
                    ),
                  Expanded(
                    child: Column(children: <Widget>[
                      _TopBar(
                        title: pages[selectedPage].label,
                        onImport: () => (context.findAncestorStateOfType<_BulletinScolaireAppState>()?._importWorkbook(context)),
                        onExport: () => (context.findAncestorStateOfType<_BulletinScolaireAppState>()?._exportBackup(context)),
                        onRestore: () => (context.findAncestorStateOfType<_BulletinScolaireAppState>()?._restoreBackup(context)),
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: selectedPage,
                          children: <Widget>[
                            DashboardScreen(controller: widget.controller, onShowStudents: () => setState(() => selectedPage = 1)),
                            StudentsScreen(controller: widget.controller, onPrintStudent: (student) => _print(student)),
                            GradesScreen(controller: widget.controller),
                            ReportsScreen(controller: widget.controller, onPrintStudent: (student) => _print(student)),
                            SettingsScreen(controller: widget.controller),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ]);
              }),
            ),
          );
        },
      );

  Future<void> _print(Student student) async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) => createReportPdf(widget.controller.data, student, widget.controller.selectedPeriod),
        name: 'Bulletin-' + student.lastName + '-' + widget.controller.selectedPeriod + '.pdf',
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Création du bulletin impossible : ' + error.toString())));
      }
    }
  }
}

class _PageInfo {
  const _PageInfo(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _SideMenu extends StatelessWidget {
  const _SideMenu({required this.selected, required this.pages, required this.school, required this.onSelect});

  final int selected;
  final List<_PageInfo> pages;
  final String school;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
        width: 246,
        color: AppColors.navy,
        padding: const EdgeInsets.fromLTRB(16, 22, 14, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Row(children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.school_rounded, color: Colors.white, size: 23),
            ),
            const SizedBox(width: 11),
            const Expanded(child: Text('NIALY\\nSCOLARITÉ', style: TextStyle(color: Colors.white, fontSize: 14, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: .7))),
          ]),
          const SizedBox(height: 30),
          const Padding(
            padding: EdgeInsets.only(left: 11, bottom: 10),
            child: Text('ESPACE DE GESTION', style: TextStyle(color: Color(0xFF92A0B7), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          ),
          for (var i = 0; i < pages.length; i++)
            _MenuButton(info: pages[i], selected: selected == i, onTap: () => onSelect(i)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.navySoft, borderRadius: BorderRadius.circular(15)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              const Icon(Icons.cloud_done_outlined, color: Color(0xFF79D6B4), size: 19),
              const SizedBox(height: 8),
              const Text('Données protégées', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 4),
              Text(school, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFB8C3D3), fontSize: 10, height: 1.35)),
            ]),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text('Application locale · v1.0', style: TextStyle(color: Color(0xFF8997AE), fontSize: 10)),
          ),
        ]),
      );
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.info, required this.selected, required this.onTap});
  final _PageInfo info;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.rose : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: <Widget>[
              Icon(info.icon, color: selected ? Colors.white : const Color(0xFFB6C0D0), size: 20),
              const SizedBox(width: 12),
              Text(info.label, style: TextStyle(color: selected ? Colors.white : const Color(0xFFD5DCE7), fontSize: 13, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      );
}

class _CompactMenu extends StatelessWidget {
  const _CompactMenu({required this.selected, required this.pages, required this.onSelect});
  final int selected;
  final List<_PageInfo> pages;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Container(
        width: 68,
        color: AppColors.navy,
        child: Column(children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.school_rounded, color: Colors.white)),
          ),
          for (var i = 0; i < pages.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Tooltip(
                message: pages[i].label,
                child: IconButton(
                  onPressed: () => onSelect(i),
                  style: IconButton.styleFrom(
                    backgroundColor: selected == i ? AppColors.rose : Colors.transparent,
                    foregroundColor: selected == i ? Colors.white : const Color(0xFFB6C0D0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: Icon(pages[i].icon),
                ),
              ),
            ),
        ]),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onImport, required this.onExport, required this.onRestore});
  final String title;
  final VoidCallback onImport;
  final VoidCallback onExport;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) => Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 26),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(children: <Widget>[
          Expanded(child: Text(title, style: const TextStyle(color: AppColors.navy, fontSize: 18, fontWeight: FontWeight.w800))),
          IconButton(tooltip: 'Restaurer une sauvegarde JSON', onPressed: onRestore, icon: const Icon(Icons.settings_backup_restore_rounded, color: AppColors.navySoft)),
          IconButton(tooltip: 'Exporter une sauvegarde JSON', onPressed: onExport, icon: const Icon(Icons.save_alt_rounded, color: AppColors.navySoft)),
          const SizedBox(width: 5),
          FilledButton.icon(
            onPressed: onImport,
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: const Text('Importer Excel'),
          ),
          const SizedBox(width: 12),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.roseLight, borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.person_outline_rounded, color: AppColors.rose),
          ),
        ]),
      );
}
