import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatelessWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final matches = p.tasks.where((e) => e.id == taskId);
    if (matches.isEmpty) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(
          icon: Icons.error_outline, title: 'Tugas tidak ditemukan', message: 'Tugas mungkin sudah dihapus.'));
    }
    final t = matches.first;
    final now = DateTime.now();
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tugas'), actions: [
        IconButton(
          tooltip: 'Edit',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => TaskFormScreen(task: t))),
        ),
        IconButton(
          tooltip: 'Hapus',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            final nav = Navigator.of(context);
            if (await confirmDialog(context, 'Hapus tugas?', '"${t.title}" akan dihapus.')) {
              p.deleteTask(t.id);
              nav.pop();
            }
          },
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(t.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          t.done
              ? const StatusBadge(label: 'Selesai', tone: Tone.success)
              : StatusBadge(
                  label: Logic.deadlineLabel(t.deadline, now),
                  tone: Logic.deadlineTone(t.deadline, now)),
          StatusBadge(label: 'Prioritas ${t.priority.label}', tone: Tone.info),
        ]),
        const SizedBox(height: 16),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _row(Icons.menu_book_outlined, 'Mata kuliah', t.courseName, sec),
            const Divider(height: 24),
            _row(Icons.event, 'Tenggat',
                DateFormat('EEEE, d MMMM y · HH.mm', 'id_ID').format(t.deadline), sec),
            const Divider(height: 24),
            _row(Icons.notes, 'Deskripsi',
                t.description.isEmpty ? 'Tidak ada deskripsi' : t.description, sec),
          ]),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Progres tugas', style: TextStyle(fontWeight: FontWeight.w700)),
              Text('${t.percent}%', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: t.percent / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: t.status == 2 ? AppColors.success : AppColors.teal,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('To Do')),
                  ButtonSegment(value: 1, label: Text('Doing')),
                  ButtonSegment(value: 2, label: Text('Done')),
                ],
                selected: {t.status},
                onSelectionChanged: (s) => p.updateTaskStatus(t.id, s.first),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _row(IconData i, String label, String value, Color sec) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(i, size: 20, color: sec),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 12, color: sec)),
              Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ]),
          ),
        ],
      );
}
