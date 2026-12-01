import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});
  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  static const _breakMin = 5;
  int _focusMin = 25;
  bool _isFocus = true;
  bool _running = false;
  late int _remaining;
  String _course = 'Umum';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = _focusMin * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (_remaining > 1) {
      setState(() => _remaining--);
      return;
    }
    _timer?.cancel();
    if (_isFocus) {
      context.read<AppProvider>().addSession(
          StudySession(course: _course, minutes: _focusMin, date: DateTime.now()));
      showMsg(context, 'Sesi fokus selesai! Istirahat $_breakMin menit.');
    } else {
      showMsg(context, 'Istirahat selesai. Siap fokus lagi?');
    }
    setState(() {
      _isFocus = !_isFocus;
      _remaining = (_isFocus ? _focusMin : _breakMin) * 60;
      _running = false;
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _isFocus = true;
      _remaining = _focusMin * 60;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final names = ['Umum', ...p.courses.map((c) => c.name).toSet()];
    if (!names.contains(_course)) _course = 'Umum';
    final total = (_isFocus ? _focusMin : _breakMin) * 60;
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');
    final today = p.sessions.where((s) {
      final n = DateTime.now();
      return s.date.year == n.year && s.date.month == n.month && s.date.day == n.day;
    }).toList();
    final perCourse = <String, int>{};
    for (final s in today) {
      perCourse[s.course] = (perCourse[s.course] ?? 0) + s.minutes;
    }
    final todayTotal = today.fold<int>(0, (a, s) => a + s.minutes);
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    final recent = p.sessions.reversed.take(8).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Fokus Belajar')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: SizedBox(
            width: 220,
            height: 220,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 220,
                height: 220,
                child: CircularProgressIndicator(
                  value: _remaining / total,
                  strokeWidth: 12,
                  backgroundColor: const Color(0xFFE3E9F0),
                  color: _isFocus ? AppColors.teal : AppColors.navy,
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$mm:$ss',
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700)),
                Text(_isFocus ? 'Fokus' : 'Istirahat', style: TextStyle(color: sec)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        if (!_running && _isFocus)
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            for (final m in [15, 25, 45])
              ChoiceChip(
                label: Text('$m menit'),
                selected: _focusMin == m,
                onSelected: (_) => setState(() {
                  _focusMin = m;
                  _remaining = m * 60;
                }),
              ),
          ]),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _course,
          decoration: const InputDecoration(labelText: 'Mata kuliah'),
          items: [for (final n in names) DropdownMenuItem(value: n, child: Text(n))],
          onChanged: _running ? null : (v) => setState(() => _course = v ?? 'Umum'),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: _toggle,
              icon: Icon(_running ? Icons.pause : Icons.play_arrow),
              label: Text(_running ? 'Jeda' : 'Mulai Fokus'),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: OutlinedButton(onPressed: _reset, child: const Text('Reset')),
          ),
        ]),
        const SizedBox(height: 24),
        const Text('Statistik hari ini',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        AppCard(
          child: today.isEmpty
              ? Text('Belum ada sesi fokus hari ini.', style: TextStyle(color: sec))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Total $todayTotal menit',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final e in perCourse.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${e.key} · ${e.value} menit', style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                            value: e.value / todayTotal,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                            color: AppColors.teal),
                      ]),
                    ),
                ]),
        ),
        const SizedBox(height: 16),
        const Text('Riwayat sesi',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Text('Riwayat akan muncul setelah sesi fokus selesai.', style: TextStyle(color: sec))
        else
          for (final s in recent)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.timer_outlined),
              title: Text(s.course),
              subtitle: Text(DateFormat('d MMM y, HH.mm', 'id_ID').format(s.date)),
              trailing: Text('${s.minutes} mnt'),
            ),
      ]),
    );
  }
}
