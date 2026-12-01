enum Priority { low, medium, high }

extension PriorityX on Priority {
  String get label => switch (this) {
        Priority.low => 'Rendah',
        Priority.medium => 'Sedang',
        Priority.high => 'Tinggi',
      };
}

/// Akun mahasiswa (disimpan lokal, password di-hash).
class UserProfile {
  final String name, nim, email, passHash;
  const UserProfile({
    required this.name,
    required this.nim,
    required this.email,
    required this.passHash,
  });

  UserProfile copyWith({String? name, String? nim}) => UserProfile(
        name: name ?? this.name,
        nim: nim ?? this.nim,
        email: email,
        passHash: passHash,
      );

  Map<String, dynamic> toJson() =>
      {'name': name, 'nim': nim, 'email': email, 'passHash': passHash};

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String,
        nim: j['nim'] as String,
        email: j['email'] as String,
        passHash: j['passHash'] as String,
      );
}

/// Sesi kuliah mingguan. weekday: 1 = Senin ... 7 = Minggu.
class Course {
  static const modes = ['Offline', 'Online'];

  final String id, name, lecturer, room, building, note, mode;
  final int weekday, startMin, endMin;

  const Course({
    required this.id,
    required this.name,
    required this.room,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    this.lecturer = '',
    this.building = '',
    this.note = '',
    this.mode = 'Offline',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lecturer': lecturer,
        'room': room,
        'building': building,
        'note': note,
        'mode': mode,
        'weekday': weekday,
        'startMin': startMin,
        'endMin': endMin,
      };

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        name: j['name'] as String,
        lecturer: (j['lecturer'] as String?) ?? '',
        room: j['room'] as String,
        building: (j['building'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        mode: (j['mode'] as String?) ?? 'Offline',
        weekday: j['weekday'] as int,
        startMin: j['startMin'] as int,
        endMin: j['endMin'] as int,
      );
}

class TaskItem {
  static const statusLabels = ['To Do', 'Doing', 'Done'];

  final String id, title, courseName, description;
  final DateTime deadline;
  final Priority priority;
  final int status; // 0 = To Do (0%), 1 = Doing (50%), 2 = Done (100%)

  const TaskItem({
    required this.id,
    required this.title,
    required this.courseName,
    required this.deadline,
    this.description = '',
    this.priority = Priority.medium,
    int? status,
    bool done = false,
  }) : status = status ?? (done ? 2 : 0);

  bool get done => status == 2;
  int get percent => status.clamp(0, 2) * 50;
  String get statusLabel => statusLabels[status.clamp(0, 2)];

  TaskItem copyWith({int? status, bool? done}) => TaskItem(
        id: id,
        title: title,
        courseName: courseName,
        description: description,
        deadline: deadline,
        priority: priority,
        status: (status ?? (done != null ? (done ? 2 : 0) : this.status))
            .clamp(0, 2),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'courseName': courseName,
        'description': description,
        'deadline': deadline.toIso8601String(),
        'priority': priority.index,
        'status': status,
        'done': done,
      };

  factory TaskItem.fromJson(Map<String, dynamic> j) {
    final rawStatus = j['status'];
    final parsedStatus = rawStatus is int
        ? rawStatus.clamp(0, 2)
        : ((j['done'] as bool?) == true ? 2 : 0);
    return TaskItem(
      id: j['id'] as String,
      title: j['title'] as String,
      courseName: j['courseName'] as String,
      description: (j['description'] as String?) ?? '',
      deadline: DateTime.parse(j['deadline'] as String),
      priority: Priority.values[j['priority'] as int],
      status: parsedStatus,
    );
  }
}

/// Kartu Kanban kelompok. status: 0 = To Do, 1 = Doing, 2 = Done.
class KanbanCard {
  final String id, title;
  final List<String> assignees;
  final Map<String, int> memberStatuses;
  final int status;
  const KanbanCard({
    required this.id,
    required this.title,
    required this.assignees,
    this.memberStatuses = const {},
    this.status = 0,
  });

  String get assignee => assignees.join(', ');

  int statusOf(String member) => (memberStatuses[member] ?? status).clamp(0, 2);

  int percentOf(String member) => statusOf(member) * 50;

  int get overallPercent {
    if (assignees.isEmpty) return status.clamp(0, 2) * 50;
    final sum = assignees.fold<int>(0, (acc, m) => acc + percentOf(m));
    return (sum / assignees.length).round();
  }

  static int computeCardStatus(
    List<String> assignees,
    Map<String, int> memberStatuses, {
    int fallback = 0,
  }) {
    if (assignees.isEmpty) return fallback.clamp(0, 2);
    final statuses = [for (final m in assignees) (memberStatuses[m] ?? fallback).clamp(0, 2)];
    if (statuses.every((s) => s == 2)) return 2;
    if (statuses.every((s) => s == 0)) return 0;
    return 1;
  }

  KanbanCard copyWith({
    int? status,
    Map<String, int>? memberStatuses,
  }) =>
      KanbanCard(
        id: id,
        title: title,
        assignees: assignees,
        memberStatuses: memberStatuses ?? this.memberStatuses,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'assignees': assignees,
        'memberStatuses': memberStatuses,
        'status': status,
      };

  factory KanbanCard.fromJson(Map<String, dynamic> j) {
    final rawList = j['assignees'];
    final List<String> parsedAssignees;
    if (rawList is List) {
      parsedAssignees = rawList
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      final single = (j['assignee'] as String?)?.trim() ?? '';
      parsedAssignees = single.isEmpty ? [] : [single];
    }

    final fallbackStatus = ((j['status'] as int?) ?? 0).clamp(0, 2);
    final rawStatuses = j['memberStatuses'];
    final parsedStatuses = <String, int>{};
    for (final m in parsedAssignees) {
      final val = rawStatuses is Map ? rawStatuses[m] : null;
      parsedStatuses[m] = (val is int ? val : fallbackStatus).clamp(0, 2);
    }

    return KanbanCard(
      id: j['id'] as String,
      title: j['title'] as String,
      assignees: parsedAssignees,
      memberStatuses: parsedStatuses,
      status: computeCardStatus(
        parsedAssignees,
        parsedStatuses,
        fallback: fallbackStatus,
      ),
    );
  }
}

class ExamItem {
  static const modes = ['Offline', 'Online', 'Take Home'];

  final String id, courseName, type, mode, room, note;
  final DateTime date;
  final int endMin;

  const ExamItem({
    required this.id,
    required this.courseName,
    required this.date,
    required this.endMin,
    this.type = 'UAS',
    this.mode = 'Offline',
    this.room = '',
    this.note = '',
  });

  int get startMin => date.hour * 60 + date.minute;

  ExamItem copyWith({
    String? courseName,
    String? type,
    String? mode,
    DateTime? date,
    int? endMin,
    String? room,
    String? note,
  }) =>
      ExamItem(
        id: id,
        courseName: courseName ?? this.courseName,
        type: type ?? this.type,
        mode: mode ?? this.mode,
        date: date ?? this.date,
        endMin: endMin ?? this.endMin,
        room: room ?? this.room,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseName': courseName,
        'type': type,
        'mode': mode,
        'date': date.toIso8601String(),
        'endMin': endMin,
        'room': room,
        'note': note,
      };

  factory ExamItem.fromJson(Map<String, dynamic> j) => ExamItem(
        id: j['id'] as String,
        courseName: j['courseName'] as String,
        type: (j['type'] as String?) ?? 'UAS',
        mode: (j['mode'] as String?) ?? 'Offline',
        date: DateTime.parse(j['date'] as String),
        endMin: j['endMin'] as int,
        room: (j['room'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
      );
}

class StudySession {
  final String course;
  final int minutes;
  final DateTime date;
  const StudySession({
    required this.course,
    required this.minutes,
    required this.date,
  });

  Map<String, dynamic> toJson() =>
      {'course': course, 'minutes': minutes, 'date': date.toIso8601String()};

  factory StudySession.fromJson(Map<String, dynamic> j) => StudySession(
        course: j['course'] as String,
        minutes: j['minutes'] as int,
        date: DateTime.parse(j['date'] as String),
      );
}

/// Baris input kalkulator IP (tidak disimpan).
class GradeEntry {
  String name;
  int sks;
  String grade;
  GradeEntry({this.name = '', this.sks = 3, this.grade = 'A'});
}
