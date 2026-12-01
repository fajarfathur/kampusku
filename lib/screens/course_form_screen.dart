import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/exam_parser.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';

/// Form tambah / edit jadwal kuliah (atau sunting draft hasil OCR/PDF).
class CourseFormScreen extends StatefulWidget {
  final Course? course;
  final ParsedCourse? draft;
  final int? initialDay;
  const CourseFormScreen({super.key, this.course, this.draft, this.initialDay});
  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _lecturer, _room, _building, _note;
  late int _day, _start, _end;
  late String _mode;

  bool get _isDraft => widget.draft != null;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    final d = widget.draft;
    _name = TextEditingController(text: c?.name ?? d?.name ?? '');
    _lecturer = TextEditingController(text: c?.lecturer ?? d?.lecturer ?? '');
    _room = TextEditingController(text: c?.room ?? d?.room ?? '');
    _building = TextEditingController(text: c?.building ?? d?.building ?? '');
    _note = TextEditingController(text: c?.note ?? d?.note ?? '');
    _day = c?.weekday ?? d?.weekday ?? widget.initialDay ?? DateTime.now().weekday;
    _start = c?.startMin ?? d?.startMin ?? 8 * 60;
    _end = c?.endMin ?? d?.endMin ?? 10 * 60;
    final rawMode = c?.mode ?? d?.mode ?? 'Offline';
    _mode = Course.modes.contains(rawMode) ? rawMode : 'Offline';
  }

  @override
  void dispose() {
    for (final c in [_name, _lecturer, _room, _building, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final cur = isStart ? _start : _end;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
    if (t == null) return;
    setState(() {
      final m = t.hour * 60 + t.minute;
      isStart ? _start = m : _end = m;
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_end <= _start) {
      showMsg(context, 'Jam selesai harus setelah jam mulai');
      return;
    }
    final room = _room.text.trim().isEmpty && _mode == 'Online'
        ? 'Online'
        : _room.text.trim();

    if (_isDraft) {
      Navigator.pop(
        context,
        ParsedCourse(
          name: _name.text.trim(),
          lecturer: _lecturer.text.trim(),
          room: room,
          building: _building.text.trim(),
          note: _note.text.trim(),
          mode: _mode,
          weekday: _day,
          startMin: _start,
          endMin: _end,
          selected: widget.draft!.selected,
        ),
      );
      return;
    }

    final p = context.read<AppProvider>();
    final c = Course(
      id: widget.course?.id ?? p.newId(),
      name: _name.text.trim(),
      lecturer: _lecturer.text.trim(),
      room: room,
      building: _building.text.trim(),
      note: _note.text.trim(),
      mode: _mode,
      weekday: _day,
      startMin: _start,
      endMin: _end,
    );
    final err = p.saveCourse(c);
    if (err != null) {
      showMsg(context, err);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.course != null || _isDraft;
    return Scaffold(
      appBar: AppBar(
        title: Text(edit ? 'Edit Jadwal' : 'Tambah Jadwal'),
        actions: [
          if (widget.course != null)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final nav = Navigator.of(context);
                final p = context.read<AppProvider>();
                if (await confirmDialog(
                  context,
                  'Hapus jadwal?',
                  '${widget.course!.name} akan dihapus dari jadwal.',
                )) {
                  p.deleteCourse(widget.course!.id);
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Mata kuliah'),
              validator: (v) => Logic.validateRequired(v, 'Mata kuliah'),
            ),
            const SizedBox(height: 14),
            const Text('Pelaksanaan', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [
                for (final m in Course.modes)
                  ButtonSegment(value: m, label: Text(m)),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
                controller: _lecturer,
                decoration: const InputDecoration(labelText: 'Dosen (opsional)')),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _room,
                  decoration: InputDecoration(
                    labelText: _mode == 'Online' ? 'Link / Platform (opsional)' : 'Ruangan',
                  ),
                  validator: _mode == 'Online'
                      ? null
                      : (v) => Logic.validateRequired(v, 'Ruangan'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                    controller: _building,
                    decoration: const InputDecoration(labelText: 'Gedung (opsional)')),
              ),
            ]),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Hari'),
              items: [
                for (var i = 0; i < 7; i++)
                  DropdownMenuItem(value: i + 1, child: Text(Logic.dayNames[i]))
              ],
              onChanged: (v) => setState(() => _day = v ?? _day),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(true),
                  icon: const Icon(Icons.schedule),
                  label: Text('Mulai ${Logic.fmtMin(_start)}'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(false),
                  icon: const Icon(Icons.schedule),
                  label: Text('Selesai ${Logic.fmtMin(_end)}'),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Simpan')),
          ]),
        ),
      ),
    );
  }
}
