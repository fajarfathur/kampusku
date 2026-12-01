import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/exam_parser.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';

/// Form tambah / edit jadwal ujian (atau sunting draft hasil OCR/PDF).
class ExamFormScreen extends StatefulWidget {
  final ExamItem? exam;
  final ParsedExam? draft;
  const ExamFormScreen({super.key, this.exam, this.draft});

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  static const _types = ['UTS', 'UAS', 'Praktikum', 'Kuis'];

  final _form = GlobalKey<FormState>();
  late final TextEditingController _course, _room, _note;
  late String _type;
  late String _mode;
  late DateTime _date;
  late int _endMin;

  bool get _isDraft => widget.draft != null;

  @override
  void initState() {
    super.initState();
    final e = widget.exam;
    final d = widget.draft;
    _course = TextEditingController(text: e?.courseName ?? d?.courseName ?? '');
    _room = TextEditingController(text: e?.room ?? d?.room ?? '');
    _note = TextEditingController(text: e?.note ?? d?.note ?? '');
    final rawType = e?.type ?? d?.type ?? 'UAS';
    _type = _types.contains(rawType) ? rawType : 'UAS';
    final rawMode = e?.mode ?? d?.mode ?? 'Offline';
    _mode = ExamItem.modes.contains(rawMode) ? rawMode : 'Offline';
    final now = DateTime.now();
    _date = e?.date ?? d?.date ?? DateTime(now.year, now.month, now.day, 8, 0);
    _endMin = e?.endMin ?? d?.endMin ?? (_date.hour * 60 + _date.minute + 90);
  }

  @override
  void dispose() {
    for (final c in [_course, _room, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final allowPast = widget.exam != null || _isDraft;
    final firstDate = allowPast ? DateTime(now.year - 1) : today;
    final initial = _date.isBefore(firstDate) ? firstDate : _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _pickTime(bool isStart) async {
    final cur = isStart ? (_date.hour * 60 + _date.minute) : _endMin;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _date = DateTime(
          _date.year,
          _date.month,
          _date.day,
          picked.hour,
          picked.minute,
        );
        final start = picked.hour * 60 + picked.minute;
        if (_endMin <= start) _endMin = start + 90;
      } else {
        _endMin = picked.hour * 60 + picked.minute;
      }
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final start = _date.hour * 60 + _date.minute;
    if (_endMin <= start) {
      showMsg(context, 'Jam selesai harus setelah jam mulai');
      return;
    }
    if (_isDraft) {
      Navigator.pop(
        context,
        ParsedExam(
          courseName: _course.text.trim(),
          type: _type,
          mode: _mode,
          date: _date,
          endMin: _endMin,
          room: _room.text.trim(),
          note: _note.text.trim(),
          selected: widget.draft!.selected,
        ),
      );
      return;
    }

    final p = context.read<AppProvider>();
    p.saveExam(ExamItem(
      id: widget.exam?.id ?? p.newId(),
      courseName: _course.text.trim(),
      type: _type,
      mode: _mode,
      date: _date,
      endMin: _endMin,
      room: _room.text.trim(),
      note: _note.text.trim(),
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.exam != null || _isDraft;
    final courseNames =
        context.read<AppProvider>().courses.map((c) => c.name).toSet().toList();
    final startMin = _date.hour * 60 + _date.minute;

    return Scaffold(
      appBar: AppBar(
        title: Text(edit ? 'Edit Jadwal Ujian' : 'Tambah Jadwal Ujian'),
        actions: [
          if (widget.exam != null)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final p = context.read<AppProvider>();
                if (await confirmDialog(
                  context,
                  'Hapus jadwal ujian?',
                  '${widget.exam!.courseName} akan dihapus.',
                )) {
                  p.deleteExam(widget.exam!.id);
                  nav.pop();
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _course,
                decoration: InputDecoration(
                  labelText: 'Mata kuliah',
                  suffixIcon: courseNames.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Pilih dari jadwal',
                          icon: const Icon(Icons.arrow_drop_down_circle_outlined),
                          onPressed: () async {
                            final picked = await pickCourseNameSheet(
                              context,
                              courseNames,
                            );
                            if (picked != null && mounted) {
                              setState(() => _course.text = picked);
                            }
                          },
                        ),
                ),
                validator: (v) => Logic.validateRequired(v, 'Mata kuliah'),
              ),
              const SizedBox(height: 14),
              const Text('Jenis ujian', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: [
                  for (final t in _types) ButtonSegment(value: t, label: Text(t)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 14),
              const Text('Pelaksanaan', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: [
                  for (final m in ExamItem.modes) ButtonSegment(value: m, label: Text(m)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event),
                label: Text(DateFormat('EEEE, d MMM y', 'id_ID').format(_date)),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(true),
                    icon: const Icon(Icons.access_time),
                    label: Text('Mulai ${Logic.fmtMin(startMin)}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(false),
                    icon: const Icon(Icons.access_time_filled),
                    label: Text('Selesai ${Logic.fmtMin(_endMin)}'),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              TextFormField(
                controller: _room,
                decoration: const InputDecoration(labelText: 'Ruang / Lokasi (opsional)'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Catatan (mis. No. Kursi)'),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _save, child: const Text('Simpan')),
            ],
          ),
        ),
      ),
    );
  }
}
