import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});
  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  String _query = '';
  int _status = -1; // -1 semua, 0 To Do, 1 Doing, 2 Done
  Priority? _priority;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final now = DateTime.now();
    var list = Logic.sortTasks(p.tasks, now).where((t) {
      if (_status >= 0 && t.status != _status) return false;
      if (_priority != null && t.priority != _priority) return false;
      final q = _query.trim().toLowerCase();
      return q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.courseName.toLowerCase().contains(q);
    }).toList();
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: const Text('Tugas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const TaskFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                    hintText: 'Cari tugas atau mata kuliah…',
                    prefixIcon: Icon(Icons.search)),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<int>(
              tooltip: 'Filter prioritas',
              onSelected: (v) => setState(
                  () => _priority = v < 0 ? null : Priority.values[v]),
              itemBuilder: (_) => [
                const PopupMenuItem(value: -1, child: Text('Semua prioritas')),
                for (final pr in Priority.values.reversed)
                  PopupMenuItem(
                    value: pr.index,
                    child: Text('Prioritas ${pr.label}'),
                  ),
              ],
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _priority != null
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _priority != null
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                    Icons.tune,
                    size: 18,
                    color: _priority != null
                        ? Theme.of(context).colorScheme.onPrimaryContainer
                        : sec,
                  ),
                  if (_priority != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      _priority!.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ]),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final e in {-1: 'Semua', 0: 'To Do', 1: 'Doing', 2: 'Done'}.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(e.value),
                    selected: _status == e.key,
                    onSelected: (_) => setState(() => _status = e.key),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? EmptyState(
                  icon: Icons.task_alt,
                  title: p.tasks.isEmpty ? 'Belum ada tugas' : 'Tidak ditemukan',
                  message: p.tasks.isEmpty
                      ? 'Ketuk Tambah untuk mencatat tugas pertamamu.'
                      : 'Ubah kata kunci atau filter pencarian.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = list[i];
                    return AppCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: t.id))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      decoration: t.done ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${t.courseName} · ${DateFormat('d MMM, HH.mm', 'id_ID').format(t.deadline)}',
                                    style: TextStyle(fontSize: 12, color: sec),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            t.done
                                ? const StatusBadge(label: 'Selesai', tone: Tone.success)
                                : StatusBadge(
                                    label: Logic.deadlineLabel(t.deadline, now),
                                    tone: Logic.deadlineTone(t.deadline, now)),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(
                              child: LinearProgressIndicator(
                                value: t.percent / 100,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                                color: t.status == 2 ? AppColors.success : AppColors.teal,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 36,
                              child: Text(
                                '${t.percent}%',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusProgressMenu(
                              status: t.status,
                              tooltip: 'Ubah progres ${t.title}',
                              onSelected: (s) => p.updateTaskStatus(t.id, s),
                            ),
                          ]),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
