import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../utils/logic.dart';

/// State global aplikasi + penyimpanan lokal (offline-first).
class AppProvider extends ChangeNotifier {
  late SharedPreferences _p;

  UserProfile? user;
  bool loggedIn = false;
  bool darkMode = false;
  List<Course> courses = [];
  List<TaskItem> tasks = [];
  List<KanbanCard> cards = [];
  List<StudySession> sessions = [];
  List<ExamItem> exams = [];
  int _idSeq = 0;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    darkMode = _p.getBool('dark') ?? false;
    loggedIn = _p.getBool('loggedIn') ?? false;
    final u = _p.getString('user');
    if (u != null) {
      user = UserProfile.fromJson(jsonDecode(u) as Map<String, dynamic>);
    }
    courses = _load('courses', Course.fromJson);
    tasks = _load('tasks', TaskItem.fromJson);
    cards = _load('cards', KanbanCard.fromJson);
    sessions = _load('sessions', StudySession.fromJson);
    exams = _load('exams', ExamItem.fromJson);
  }

  List<T> _load<T>(String key, T Function(Map<String, dynamic>) f) {
    final raw = _p.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => f(e as Map<String, dynamic>))
        .toList();
  }

  void _save(String key, List<Map<String, dynamic>> data) {
    _p.setString(key, jsonEncode(data));
    notifyListeners();
  }

  String newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

  // ---------- Auth ----------
  Future<void> register({
    required String name,
    required String nim,
    required String email,
    required String password,
  }) async {
    user = UserProfile(
      name: name.trim(),
      nim: nim.trim(),
      email: email.trim(),
      passHash: _hash(password),
    );
    loggedIn = true;
    await _p.setString('user', jsonEncode(user!.toJson()));
    await _p.setBool('loggedIn', true);
    notifyListeners();
  }

  bool login(String email, String password) {
    final u = user;
    if (u == null) return false;
    final ok = u.email.toLowerCase() == email.trim().toLowerCase() &&
        u.passHash == _hash(password);
    if (ok) {
      loggedIn = true;
      _p.setBool('loggedIn', true);
      notifyListeners();
    }
    return ok;
  }

  Future<void> logout() async {
    loggedIn = false;
    await _p.setBool('loggedIn', false);
    notifyListeners();
  }

  Future<void> updateProfile(String name, String nim) async {
    user = user?.copyWith(name: name.trim(), nim: nim.trim());
    if (user != null) await _p.setString('user', jsonEncode(user!.toJson()));
    notifyListeners();
  }

  Future<void> setDarkMode(bool v) async {
    darkMode = v;
    await _p.setBool('dark', v);
    notifyListeners();
  }

  // ---------- Jadwal ----------
  /// Mengembalikan pesan error jika bentrok, atau null jika berhasil.
  String? saveCourse(Course c) {
    final conflict = Logic.findConflict(c, courses);
    if (conflict != null) {
      return 'Bentrok dengan ${conflict.name} '
          '(${Logic.fmtMin(conflict.startMin)}–${Logic.fmtMin(conflict.endMin)})';
    }
    final i = courses.indexWhere((e) => e.id == c.id);
    if (i >= 0) {
      courses[i] = c;
    } else {
      courses.add(c);
    }
    _save('courses', courses.map((e) => e.toJson()).toList());
    return null;
  }

  ({int saved, List<String> conflicts}) saveCourses(List<Course> items) {
    var saved = 0;
    final conflicts = <String>[];
    for (final c in items) {
      final conflict = Logic.findConflict(c, courses);
      if (conflict != null) {
        conflicts.add('${c.name} (bentrok dengan ${conflict.name})');
      } else {
        courses.add(c);
        saved++;
      }
    }
    if (saved > 0) {
      _save('courses', courses.map((e) => e.toJson()).toList());
    }
    return (saved: saved, conflicts: conflicts);
  }

  void deleteCourse(String id) {
    courses.removeWhere((e) => e.id == id);
    _save('courses', courses.map((e) => e.toJson()).toList());
  }

  void clearCourses() {
    if (courses.isEmpty) return;
    courses.clear();
    _save('courses', []);
  }

  // ---------- Tugas ----------
  void saveTask(TaskItem t) {
    final i = tasks.indexWhere((e) => e.id == t.id);
    if (i >= 0) {
      tasks[i] = t;
    } else {
      tasks.add(t);
    }
    _save('tasks', tasks.map((e) => e.toJson()).toList());
  }

  void toggleTask(String id) {
    final i = tasks.indexWhere((e) => e.id == id);
    if (i < 0) return;
    tasks[i] = tasks[i].copyWith(done: !tasks[i].done);
    _save('tasks', tasks.map((e) => e.toJson()).toList());
  }

  void updateTaskStatus(String id, int status) {
    final i = tasks.indexWhere((e) => e.id == id);
    if (i < 0) return;
    tasks[i] = tasks[i].copyWith(status: status.clamp(0, 2));
    _save('tasks', tasks.map((e) => e.toJson()).toList());
  }

  void deleteTask(String id) {
    tasks.removeWhere((e) => e.id == id);
    _save('tasks', tasks.map((e) => e.toJson()).toList());
  }

  // ---------- Kelompok (Kanban) ----------
  void addCard(String title, List<String> assignees) {
    final cleaned = <String>[];
    for (final name in assignees) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty && !cleaned.contains(trimmed)) {
        cleaned.add(trimmed);
      }
    }
    cards.add(KanbanCard(
      id: newId(),
      title: title.trim(),
      assignees: cleaned,
      memberStatuses: {for (final m in cleaned) m: 0},
    ));
    _save('cards', cards.map((e) => e.toJson()).toList());
  }

  void moveCard(String id, int status) {
    final i = cards.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final c = cards[i];
    final next = status.clamp(0, 2);
    final updatedMembers = {for (final m in c.assignees) m: next};
    cards[i] = c.copyWith(status: next, memberStatuses: updatedMembers);
    _save('cards', cards.map((e) => e.toJson()).toList());
  }

  void updateMemberStatus(String id, String member, int status) {
    final i = cards.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final c = cards[i];
    final next = status.clamp(0, 2);
    final updatedMembers = {
      for (final m in c.assignees) m: c.statusOf(m),
      member: next,
    };
    final cardStatus = KanbanCard.computeCardStatus(c.assignees, updatedMembers);
    cards[i] = c.copyWith(status: cardStatus, memberStatuses: updatedMembers);
    _save('cards', cards.map((e) => e.toJson()).toList());
  }

  void deleteCard(String id) {
    cards.removeWhere((e) => e.id == id);
    _save('cards', cards.map((e) => e.toJson()).toList());
  }

  // ---------- Pomodoro ----------
  void addSession(StudySession s) {
    sessions.add(s);
    _save('sessions', sessions.map((e) => e.toJson()).toList());
  }

  // ---------- Jadwal Ujian ----------
  void saveExam(ExamItem e) {
    final i = exams.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      exams[i] = e;
    } else {
      exams.add(e);
    }
    _save('exams', exams.map((x) => x.toJson()).toList());
  }

  void saveExams(List<ExamItem> items) {
    if (items.isEmpty) return;
    exams.addAll(items);
    _save('exams', exams.map((x) => x.toJson()).toList());
  }

  void deleteExam(String id) {
    exams.removeWhere((x) => x.id == id);
    _save('exams', exams.map((x) => x.toJson()).toList());
  }

  void clearExams() {
    if (exams.isEmpty) return;
    exams.clear();
    _save('exams', []);
  }
}
