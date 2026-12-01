import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'ipk_screen.dart';
import 'pomodoro_screen.dart';
import 'task_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int) onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final now = DateTime.now();
    final first = (p.user?.name.trim().split(' ').first) ?? 'Mahasiswa';
    final next = Logic.nextClass(p.courses, now);
    final done = p.tasks.where((t) => t.done).length;
    final total = p.tasks.length;
    final avgProgress = total == 0
        ? 0.0
        : p.tasks.fold<int>(0, (sum, t) => sum + t.percent) / (total * 100);
    final upcoming = Logic.sortTasks(p.tasks.where((t) => !t.done).toList(), now)
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(now),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: sec)),
          Text('Halo, $first',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          _nextClassCard(next, now),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: AppCard(
                child: Row(children: [
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: Stack(alignment: Alignment.center, children: [
                      CircularProgressIndicator(
                        value: avgProgress,
                        strokeWidth: 7,
                        backgroundColor: const Color(0xFFE3E9F0),
                        color: AppColors.teal,
                      ),
                      Text('${(avgProgress * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Progres tugas', style: TextStyle(fontSize: 12, color: sec)),
                      Text('$done dari $total selesai',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Deadline terdekat',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                TextButton(onPressed: () => widget.onNavigate(2), child: const Text('Lihat semua')),
              ]),
              if (upcoming.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Tidak ada tugas aktif. Tambahkan di tab Tugas.',
                      style: TextStyle(color: sec)),
                )
              else
                for (final t in upcoming.take(3))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${t.courseName} · ${DateFormat('d MMM HH.mm', 'id_ID').format(t.deadline)}'),
                    trailing: StatusBadge(
                        label: Logic.deadlineLabel(t.deadline, now),
                        tone: Logic.deadlineTone(t.deadline, now)),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: t.id))),
                  ),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _quick(Icons.timer_outlined, 'Pomodoro',
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PomodoroScreen()))),
            _quick(Icons.calculate_outlined, 'Hitung IPK',
                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IpkScreen()))),
            _quick(Icons.calendar_month_outlined, 'Jadwal', () => widget.onNavigate(1)),
            _quick(Icons.groups_outlined, 'Kelompok', () => widget.onNavigate(3)),
          ]),
        ],
      ),
    );
  }

  Widget _quick(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(children: [
              Icon(icon, color: AppColors.tealDark),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  Widget _nextClassCard(NextClass? n, DateTime now) {
    if (n == null) {
      return AppCard(
        onTap: () => widget.onNavigate(1),
        child: const Row(children: [
          Icon(Icons.event_busy),
          SizedBox(width: 12),
          Expanded(child: Text('Belum ada jadwal kuliah. Ketuk untuk menambahkan.')),
        ]),
      );
    }
    final c = n.course;
    return AppCard(
      color: AppColors.navy,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('KELAS BERIKUTNYA',
              style: TextStyle(color: Color(0xFFBFE9E5), fontSize: 12, fontWeight: FontWeight.w600)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: AppColors.teal, borderRadius: BorderRadius.circular(999)),
            child: Text(Logic.countdownText(n, now),
                style: const TextStyle(
                    color: Color(0xFF0B2540), fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 8),
        Text(c.name,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          '${Logic.dayNames[c.weekday - 1]}, ${Logic.fmtMin(c.startMin)} – ${Logic.fmtMin(c.endMin)} · ${c.room}${c.building.isEmpty ? '' : ', ${c.building}'}'
          '${c.lecturer.isEmpty ? '' : ' · ${c.lecturer}'}',
          style: const TextStyle(color: Color(0xFFD6E2F0), fontSize: 13),
        ),
      ]),
    );
  }
}
