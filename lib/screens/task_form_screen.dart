import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';

/// Form tambah / edit tugas (task == null berarti tambah).
class TaskFormScreen extends StatefulWidget {
  final TaskItem? task;
  const TaskFormScreen({super.key, this.task});
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _course, _desc;
  DateTime? _deadline; // nullable: belum dipilih
  late Priority _priority;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title);
    _course = TextEditingController(text: t?.courseName);
    _desc = TextEditingController(text: t?.description);
    _deadline = t?.deadline;
    _priority = t?.priority ?? Priority.medium;
  }

  @override
  void dispose() {
    _title.dispose();
    _course.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial =
        (_deadline != null && !_deadline!.isBefore(today)) ? _deadline! : today;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(now.year + 3),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_deadline ?? DateTime(now.year, 1, 1, 23, 59)));
    if (t == null) return;
    setState(() => _deadline = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_deadline == null) {
      showMsg(context, 'Tenggat wajib dipilih');
      return;
    }
    final p = context.read<AppProvider>();
    final old = widget.task;
    if ((old == null || _deadline != old.deadline) &&
        _deadline!.isBefore(DateTime.now())) {
      showMsg(context, 'Tenggat tidak boleh di masa lalu');
      return;
    }
    p.saveTask(TaskItem(
      id: old?.id ?? p.newId(),
      title: _title.text.trim(),
      courseName: _course.text.trim(),
      description: _desc.text.trim(),
      deadline: _deadline!,
      priority: _priority,
      status: old?.status ?? 0,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final courseNames = context.read<AppProvider>().courses.map((c) => c.name).toSet().toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? 'Tambah Tugas' : 'Edit Tugas')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Judul tugas'),
              validator: (v) => Logic.validateRequired(v, 'Judul'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _course,
              decoration: InputDecoration(
                labelText: 'Mata kuliah',
                helperText: courseNames.isEmpty
                    ? null
                    : 'Ketik manual atau ketuk ikon kanan untuk pilih dari jadwal',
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
            OutlinedButton.icon(
              onPressed: _pickDeadline,
              icon: const Icon(Icons.event),
              label: Text(_deadline == null
                  ? 'Pilih tenggat'
                  : DateFormat('d MMM y, HH.mm', 'id_ID').format(_deadline!)),
            ),
            const SizedBox(height: 14),
            const Text('Prioritas', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            SegmentedButton<Priority>(
              segments: [
                for (final pr in Priority.values)
                  ButtonSegment(value: pr, label: Text(pr.label)),
              ],
              selected: {_priority},
              onSelectionChanged: (s) => setState(() => _priority = s.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Simpan')),
          ]),
        ),
      ),
    );
  }
}
