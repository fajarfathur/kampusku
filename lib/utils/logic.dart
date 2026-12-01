import '../models/models.dart';

enum Tone { success, warning, danger, info }

typedef NextClass = ({Course course, DateTime start, DateTime end});

/// Logika bisnis murni (mudah diuji).
class Logic {
  Logic._();

  static const Map<String, double> gradeScale = {
    'A': 4.0,
    'AB': 3.5,
    'B': 3.0,
    'BC': 2.5,
    'C': 2.0,
    'D': 1.0,
    'E': 0.0,
  };

  static const dayNames = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];

  // ---------- Validasi ----------
  static String? validateRequired(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null;

  static String? validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Format email tidak valid';
  }

  static String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    return v.length < 6 ? 'Password minimal 6 karakter' : null;
  }

  static double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  // ---------- Jadwal ----------
  static String fmtMin(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}.${(m % 60).toString().padLeft(2, '0')}';

  static Course? findConflict(Course c, List<Course> all) {
    for (final o in all) {
      if (o.id == c.id || o.weekday != c.weekday) continue;
      if (c.startMin < o.endMin && o.startMin < c.endMin) return o;
    }
    return null;
  }

  static NextClass? nextClass(List<Course> courses, DateTime now) {
    NextClass? best;
    for (final c in courses) {
      final shift = (c.weekday - now.weekday + 7) % 7;
      var day = DateTime(now.year, now.month, now.day + shift);
      var start = day.add(Duration(minutes: c.startMin));
      var end = day.add(Duration(minutes: c.endMin));
      if (end.isBefore(now)) {
        day = DateTime(now.year, now.month, now.day + shift + 7);
        start = day.add(Duration(minutes: c.startMin));
        end = day.add(Duration(minutes: c.endMin));
      }
      if (best == null || start.isBefore(best.start)) {
        best = (course: c, start: start, end: end);
      }
    }
    return best;
  }

  static String countdownText(NextClass n, DateTime now) {
    if (!n.start.isAfter(now)) return 'Sedang berlangsung';
    final d = n.start.difference(now);
    if (d.inDays >= 1) return '${d.inDays} hari lagi';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return h > 0 ? '$h j $m m lagi' : '${d.inMinutes} m lagi';
  }

  // ---------- Tugas ----------
  static double smartScore(TaskItem t, DateTime now) {
    final hours = t.deadline.difference(now).inHours;
    final urgency =
        hours < 0 ? 100.0 : (hours >= 168 ? 0.0 : (168 - hours) / 168 * 60);
    return urgency + t.priority.index * 15;
  }

  static List<TaskItem> sortTasks(List<TaskItem> tasks, DateTime now) {
    final list = [...tasks];
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      return smartScore(b, now).compareTo(smartScore(a, now));
    });
    return list;
  }

  static int _dayDiff(DateTime d, DateTime now) =>
      DateTime(d.year, d.month, d.day)
          .difference(DateTime(now.year, now.month, now.day))
          .inDays;

  static String deadlineLabel(DateTime d, DateTime now) {
    if (d.isBefore(now)) return 'Terlambat';
    final diff = _dayDiff(d, now);
    return diff == 0 ? 'Hari ini' : 'H-$diff';
  }

  static Tone deadlineTone(DateTime d, DateTime now) {
    if (d.isBefore(now)) return Tone.danger;
    final diff = _dayDiff(d, now);
    if (diff <= 1) return Tone.danger;
    if (diff <= 3) return Tone.warning;
    return Tone.info;
  }

  static Tone modeTone(String mode) => switch (mode) {
        'Online' => Tone.success,
        'Take Home' => Tone.warning,
        _ => Tone.info,
      };

  // ---------- Akademik ----------
  static int totalSks(List<GradeEntry> e) => e.fold<int>(0, (s, x) => s + x.sks);

  static double calcIp(List<GradeEntry> entries) {
    final sks = totalSks(entries);
    if (sks == 0) return 0;
    final pts = entries.fold<double>(
        0, (s, e) => s + e.sks * (gradeScale[e.grade] ?? 0));
    return pts / sks;
  }

  static double calcIpk({
    required double prevIpk,
    required int prevSks,
    required double ip,
    required int sks,
  }) {
    final total = prevSks + sks;
    if (total == 0) return 0;
    return (prevIpk * prevSks + ip * sks) / total;
  }

  static double? requiredIp({
    required double targetIpk,
    required double currentIpk,
    required int doneSks,
    required int nextSks,
  }) {
    if (nextSks <= 0) return null;
    return (targetIpk * (doneSks + nextSks) - currentIpk * doneSks) / nextSks;
  }
}
