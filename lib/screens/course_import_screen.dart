import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/exam_parser.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'course_form_screen.dart';

/// Halaman pratinjau hasil OCR/PDF jadwal kuliah sebelum disimpan ke daftar kuliah.
class CourseImportScreen extends StatefulWidget {
  final String sourceLabel;
  final String rawText;
  final List<ParsedCourse> drafts;

  const CourseImportScreen({
    super.key,
    required this.sourceLabel,
    required this.rawText,
    required this.drafts,
  });

  @override
  State<CourseImportScreen> createState() => _CourseImportScreenState();
}

class _CourseImportScreenState extends State<CourseImportScreen> {
  late final TextEditingController _rawController;
  late List<ParsedCourse> _drafts;

  @override
  void initState() {
    super.initState();
    _rawController = TextEditingController(text: widget.rawText);
    _drafts = [...widget.drafts];
  }

  @override
  void dispose() {
    _rawController.dispose();
    super.dispose();
  }

  void _reparse() {
    final parsed = CourseParser.parse(_rawController.text);
    setState(() => _drafts = parsed);
    showMsg(
      context,
      parsed.isEmpty
          ? 'Belum ada baris hari & jam kuliah yang cocok'
          : 'Ditemukan ${parsed.length} jadwal kuliah',
    );
  }

  Future<void> _editDraft(int index) async {
    final updated = await Navigator.push<ParsedCourse>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseFormScreen(draft: _drafts[index]),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _drafts[index] = updated);
    }
  }

  Future<void> _addManualRow() async {
    final created = await Navigator.push<ParsedCourse>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseFormScreen(
          draft: ParsedCourse(
            name: '',
            weekday: DateTime.now().weekday,
            startMin: 8 * 60,
            endMin: 10 * 60,
          ),
        ),
      ),
    );
    if (created != null && mounted) {
      setState(() => _drafts.add(created));
    }
  }

  void _saveSelected() {
    final selected = _drafts
        .where((d) => d.selected && d.name.trim().isNotEmpty)
        .toList();
    if (selected.isEmpty) {
      showMsg(context, 'Pilih minimal 1 jadwal kuliah untuk disimpan');
      return;
    }
    final p = context.read<AppProvider>();
    final res = p.saveCourses([for (final d in selected) d.toCourse(p.newId())]);
    Navigator.pop(context, res);
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _drafts.where((d) => d.selected).length;
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: Text('Pratinjau Import ${widget.sourceLabel}')),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _drafts.isEmpty
                          ? 'Tidak ada jadwal terdeteksi otomatis'
                          : 'Ditemukan ${_drafts.length} jadwal kuliah',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _drafts.isEmpty
                          ? 'Periksa teks hasil ekstraksi di bawah atau tambah manual.'
                          : 'Centang jadwal yang ingin disimpan dan ketuk ikon edit jika perlu penyesuaian.',
                      style: TextStyle(fontSize: 12, color: sec),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OcrRawTextCard(
                controller: _rawController,
                onReparse: _reparse,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _drafts.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
                    child: Row(children: [
                      Checkbox(
                        value: _drafts[i].selected,
                        onChanged: (v) =>
                            setState(() => _drafts[i].selected = v ?? true),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                StatusBadge(
                                  label: Logic.dayNames[_drafts[i].weekday - 1],
                                  tone: Tone.info,
                                ),
                                StatusBadge(
                                  label: _drafts[i].mode,
                                  tone: Logic.modeTone(_drafts[i].mode),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _drafts[i].name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Logic.fmtMin(_drafts[i].startMin)}–${Logic.fmtMin(_drafts[i].endMin)}'
                              '${_drafts[i].room.isEmpty ? '' : ' · ${_drafts[i].room}'}'
                              '${_drafts[i].lecturer.isEmpty ? '' : ' · ${_drafts[i].lecturer}'}',
                              style: TextStyle(fontSize: 12, color: sec),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit baris',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editDraft(i),
                      ),
                    ]),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _addManualRow,
                icon: const Icon(Icons.add),
                label: const Text('Tambah baris manual'),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton(
              onPressed: selectedCount == 0 ? null : _saveSelected,
              child: Text('Simpan $selectedCount Jadwal Kuliah'),
            ),
          ),
        ),
      ]),
    );
  }
}
