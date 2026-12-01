import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/exam_parser.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'exam_form_screen.dart';

/// Halaman pratinjau hasil OCR/PDF jadwal ujian sebelum disimpan ke daftar ujian.
class ExamImportScreen extends StatefulWidget {
  final String sourceLabel;
  final String rawText;
  final List<ParsedExam> drafts;

  const ExamImportScreen({
    super.key,
    required this.sourceLabel,
    required this.rawText,
    required this.drafts,
  });

  @override
  State<ExamImportScreen> createState() => _ExamImportScreenState();
}

class _ExamImportScreenState extends State<ExamImportScreen> {
  late final TextEditingController _rawController;
  late List<ParsedExam> _drafts;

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
    final parsed = ExamParser.parse(_rawController.text);
    setState(() => _drafts = parsed);
    showMsg(
      context,
      parsed.isEmpty
          ? 'Belum ada baris tanggal & jam ujian yang cocok'
          : 'Ditemukan ${parsed.length} jadwal ujian',
    );
  }

  Future<void> _editDraft(int index) async {
    final updated = await Navigator.push<ParsedExam>(
      context,
      MaterialPageRoute(
        builder: (_) => ExamFormScreen(draft: _drafts[index]),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _drafts[index] = updated);
    }
  }

  Future<void> _addManualRow() async {
    final now = DateTime.now();
    final created = await Navigator.push<ParsedExam>(
      context,
      MaterialPageRoute(
        builder: (_) => ExamFormScreen(
          draft: ParsedExam(
            courseName: '',
            type: ExamParser.detectDefaultType(_rawController.text),
            date: DateTime(now.year, now.month, now.day, 8, 0),
            endMin: 9 * 60 + 30,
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
        .where((d) => d.selected && d.courseName.trim().isNotEmpty)
        .toList();
    if (selected.isEmpty) {
      showMsg(context, 'Pilih minimal 1 jadwal ujian untuk disimpan');
      return;
    }
    final p = context.read<AppProvider>();
    p.saveExams([for (final d in selected) d.toExamItem(p.newId())]);
    Navigator.pop(context, selected.length);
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
                          : 'Ditemukan ${_drafts.length} jadwal ujian',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _drafts.isEmpty
                          ? 'Periksa teks OCR di bawah lalu ubah format tanggal/jam jika perlu, atau tambah manual.'
                          : 'Centang jadwal yang ingin disimpan dan ketuk ikon edit jika ada data yang perlu disesuaikan.',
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
                                  label: _drafts[i].type,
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
                              _drafts[i].courseName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${DateFormat('EEE, d MMM y', 'id_ID').format(_drafts[i].date)} · '
                              '${Logic.fmtMin(_drafts[i].startMin)}–${Logic.fmtMin(_drafts[i].endMin)}'
                              '${_drafts[i].room.isEmpty ? '' : ' · ${_drafts[i].room}'}',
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
              child: Text('Simpan $selectedCount Jadwal Ujian'),
            ),
          ),
        ),
      ]),
    );
  }
}
