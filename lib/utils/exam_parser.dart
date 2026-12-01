import 'dart:ui';

import '../models/models.dart';

/// Elemen teks dengan koordinat untuk menyusun ulang baris tabel dari OCR/PDF.
class PositionedText {
  final String text;
  final Rect bounds;
  const PositionedText(this.text, this.bounds);
}

/// Draft hasil ekstraksi OCR/PDF untuk jadwal ujian.
class ParsedExam {
  String courseName;
  String type;
  String mode;
  DateTime date;
  int endMin;
  String room;
  String note;
  bool selected;

  ParsedExam({
    required this.courseName,
    required this.type,
    this.mode = 'Offline',
    required this.date,
    required this.endMin,
    this.room = '',
    this.note = '',
    this.selected = true,
  });

  int get startMin => date.hour * 60 + date.minute;

  ExamItem toExamItem(String id) => ExamItem(
        id: id,
        courseName: courseName.trim(),
        type: type,
        mode: mode,
        date: date,
        endMin: endMin,
        room: room.trim(),
        note: note.trim(),
      );
}

/// Draft hasil ekstraksi OCR/PDF untuk jadwal kuliah mingguan.
class ParsedCourse {
  String name;
  String lecturer;
  String room;
  String building;
  String note;
  String mode;
  int weekday;
  int startMin;
  int endMin;
  bool selected;

  ParsedCourse({
    required this.name,
    required this.weekday,
    required this.startMin,
    required this.endMin,
    this.lecturer = '',
    this.room = '',
    this.building = '',
    this.note = '',
    this.mode = 'Offline',
    this.selected = true,
  });

  Course toCourse(String id) => Course(
        id: id,
        name: name.trim(),
        lecturer: lecturer.trim(),
        room: room.trim().isEmpty
            ? (mode == 'Online' ? 'Online' : '-')
            : room.trim(),
        building: building.trim(),
        note: note.trim(),
        mode: mode,
        weekday: weekday,
        startMin: startMin,
        endMin: endMin,
      );
}

/// Parser teks offline untuk jadwal ujian dari hasil OCR screenshot maupun PDF.
class ExamParser {
  ExamParser._();

  static const _months = <String, int>{
    'jan': 1, 'januari': 1, 'january': 1,
    'feb': 2, 'februari': 2, 'february': 2, 'peb': 2, 'pebruari': 2,
    'mar': 3, 'maret': 3, 'march': 3,
    'apr': 4, 'april': 4,
    'mei': 5, 'may': 5,
    'jun': 6, 'juni': 6, 'june': 6,
    'jul': 7, 'juli': 7, 'july': 7,
    'agu': 8, 'agt': 8, 'agustus': 8, 'aug': 8, 'august': 8,
    'sep': 9, 'sept': 9, 'september': 9,
    'okt': 10, 'oktober': 10, 'oct': 10, 'october': 10,
    'nov': 11, 'nop': 11, 'november': 11, 'nopember': 11,
    'des': 12, 'desember': 12, 'dec': 12, 'december': 12,
  };

  static final _numDateWithYearRe = RegExp(
    r'(?<!:)\b(\d{1,2})\s*[/\-\.]\s*(\d{1,2})\s*[/\-\.]\s*(\d{2,4})\b(?!:)',
  );
  static final _shortSlashDateRe = RegExp(
    r'(?<!:)\b(\d{1,2})\s*/\s*(\d{1,2})\b(?!:)',
  );
  static final _isoDateRe = RegExp(r'\b(20\d{2})\s*[/\-]\s*(\d{1,2})\s*[/\-]\s*(\d{1,2})\b');
  static final _wordDateRe = RegExp(
    r'\b(\d{1,2})\s+([A-Za-z]+)(?:\s+(20\d{2}))?\b',
    caseSensitive: false,
  );
  static final _academicYearRe = RegExp(r'\b20\d{2}\s*[/\-]\s*20\d{2}\b');
  static final _semesterWordRe = RegExp(
    r'\b(?:ganjil?|genap|semester\s*(?:\d+|[ivx]+))\b',
    caseSensitive: false,
  );
  static final _classCodeRe = RegExp(
    r'\b[A-Z]{2,6}(?:\s*[A-Z0-9]{1,5}){0,2}\s*\d{2,4}[A-Z]?(?:\s+[A-Z]{2,5})?\b',
  );
  static final _lecturerDegreeRe = RegExp(
    r'(?:,\s*(?:S\.?\s*[A-Za-z]{1,6}\.?|M\.?\s*[A-Za-z\.]{1,8}|ST\.?|MT\.?|MSF\.?|Ph\.?D\.?|SE\.?|MM\.?|SH\.?|MH\.?)|^(?:Prof|Dr|Ir)\.\s+|\b(?:S\.?Kom|M\.?Kom|M\.?Xom|S\.?T|M\.?T|M\.?S\.?F)\b\.?)',
    caseSensitive: false,
  );
  static final _timeRangeRe = RegExp(
    r'\b([01]?\d|2[0-3])[:\.]?([0-5]\d)(?:[:\.]\d{2})?\s*(?:-|–|—|s\.?/?d\.?|to|sampai)\s*([01]?\d|2[0-3])[:\.]?([0-5]\d)(?:[:\.]\d{2})?(?:\s*(?:wib|wita|wit))?\b',
    caseSensitive: false,
  );
  static final _singleTimeRe = RegExp(
    r'\b([01]?\d|2[0-3])[:\.]([0-5]\d)(?:[:\.]\d{2})?(?:\s*(?:wib|wita|wit))?\b',
    caseSensitive: false,
  );
  static final _roomRe = RegExp(
    r'\b(?:ruang(?:an)?|r\.|gd\.?|gedung|lab(?:oratorium)?|kelas|kls)\s*[:\.]?\s*[A-Za-z0-9\.\-/]+(?:\s+\d+[A-Za-z0-9\-]*)?|\b[A-Z]\s*\d{2,4}[A-Z!]?\b|\b(?:online|daring|zoom)\b',
    caseSensitive: false,
  );
  static final _dayPrefixRe = RegExp(
    r'\b(?:senin|selasa|rabu|kamis|jumat|jum\x27at|sabtu|minggu|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b,?',
    caseSensitive: false,
  );
  static final _modeWordRe = RegExp(
    r'\b(?:take[\s\-]?home|bawa\s+pulang|offline|luring|online|daring|zoom|gmeet|google\s*meet|ms\s*teams|teams|virtual)\b',
    caseSensitive: false,
  );
  static final _weekdays = <String, int>{
    'senin': 1, 'monday': 1, 'sen': 1,
    'selasa': 2, 'tuesday': 2, 'sel': 2,
    'rabu': 3, 'wednesday': 3, 'rab': 3,
    'kamis': 4, 'thursday': 4, 'kam': 4,
    'jumat': 5, "jum'at": 5, 'friday': 5, 'jum': 5,
    'sabtu': 6, 'saturday': 6, 'sab': 6,
    'minggu': 7, 'ahad': 7, 'sunday': 7, 'min': 7,
  };
  static final _courseCodeRe = RegExp(r'\b[A-Z]{2,5}[\-\s]?\d{2,5}[A-Z]?\b');
  static final _headerNoiseRe = RegExp(
    r'\b(?:mata\s*kuliah|jadwal\s*ujian|kartu\s*ujian|kartu\s*rencana|semester|program\s*studi|prodi|fakultas|universitas|institut|politeknik|tanggal|hari|pukul|waktu|ruang(?:an)?|dosen|pengawas|paraf|tanda\s*tangan|nim|nama\s*mahasiswa|sks|kode\s*mk|no\.?)\b',
    caseSensitive: false,
  );

  /// Mengelompokkan elemen teks berkoordinat menjadi baris-baris tabel secara horizontal.
  static String groupLinesIntoRows(List<PositionedText> items) {
    final valid = items.where((e) => e.text.trim().isNotEmpty).toList();
    if (valid.isEmpty) return '';

    valid.sort((a, b) => a.bounds.center.dy.compareTo(b.bounds.center.dy));
    final heights = valid.map((e) => e.bounds.height).where((h) => h > 0).toList();
    final avgHeight = heights.isEmpty
        ? 16.0
        : heights.reduce((a, b) => a + b) / heights.length;
    final tolerance = (avgHeight * 0.6).clamp(6.0, 28.0);

    final rows = <List<PositionedText>>[];
    for (final item in valid) {
      final cy = item.bounds.center.dy;
      if (rows.isEmpty) {
        rows.add([item]);
        continue;
      }
      final lastRow = rows.last;
      final lastAvgY =
          lastRow.fold<double>(0, (s, e) => s + e.bounds.center.dy) /
              lastRow.length;
      if ((cy - lastAvgY).abs() <= tolerance) {
        lastRow.add(item);
      } else {
        rows.add([item]);
      }
    }

    final buffer = StringBuffer();
    final colGap = (avgHeight * 0.85).clamp(10.0, 32.0);
    for (final row in rows) {
      row.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      final rowBuf = StringBuffer();
      PositionedText? prev;
      for (final item in row) {
        final t = item.text.trim();
        if (prev == null) {
          rowBuf.write(t);
        } else {
          final gap = item.bounds.left - prev.bounds.right;
          rowBuf.write(gap > colGap ? ' | ' : ' ');
          rowBuf.write(t);
        }
        prev = item;
      }
      buffer.writeln(rowBuf.toString());
    }
    return buffer.toString();
  }

  /// Mendeteksi jenis ujian bawaan dari teks dokumen (UTS / UAS / Praktikum / Kuis).
  static String detectDefaultType(String rawText) {
    final lower = rawText.toLowerCase();
    if (lower.contains('uts') || lower.contains('tengah semester')) return 'UTS';
    if (lower.contains('uas') || lower.contains('akhir semester')) return 'UAS';
    if (lower.contains('praktikum')) return 'Praktikum';
    if (lower.contains('kuis') || lower.contains('quiz')) return 'Kuis';
    return 'UAS';
  }

  /// Mem-parsing teks hasil OCR/PDF menjadi daftar draf jadwal ujian.
  static List<ParsedExam> parse(String rawText, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final defaultType = detectDefaultType(rawText);
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final results = <ParsedExam>[];
    final usedLineIndices = <int>{};
    DateTime? activeDate;
    int? lastStartMinOnActiveDate;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final parsedDate = _extractDate(line, ref);
      final parsedTime = _extractTimeRange(line);

      if (parsedDate != null && parsedTime == null) {
        // Baris hanya berisi tanggal (mis. header tanggal di jadwal per hari / sel merged).
        activeDate = parsedDate;
        lastStartMinOnActiveDate = null;
        continue;
      }

      if (parsedTime == null) continue;
      final startMin = parsedTime.startHour * 60 + parsedTime.startMinute;

      // Tangani sel tanggal yang ter-merge secara vertikal (rowspan):
      // tanggal bisa muncul tepat di baris sesudah ujian pertama pada hari itu.
      DateTime? effectiveDate = parsedDate;
      if (effectiveDate == null) {
        DateTime? upcomingDate;
        for (var j = i + 1; j < lines.length && j <= i + 2; j++) {
          final nd = _extractDate(lines[j], ref);
          final nt = _extractTimeRange(lines[j]);
          if (nd != null && nt == null) {
            upcomingDate = nd;
            break;
          }
        }
        if (upcomingDate != null &&
            (activeDate == null ||
                (lastStartMinOnActiveDate != null &&
                    startMin < lastStartMinOnActiveDate))) {
          effectiveDate = upcomingDate;
        } else {
          effectiveDate = activeDate ?? upcomingDate;
        }
      }
      if (effectiveDate == null) continue;

      if (effectiveDate != activeDate) {
        activeDate = effectiveDate;
        lastStartMinOnActiveDate = startMin;
      } else {
        lastStartMinOnActiveDate = startMin;
      }

      if (line.contains('|')) {
        final piped = _tryParseExamPipeRow(
          line,
          effectiveDate: effectiveDate,
          parsedTime: parsedTime,
          defaultType: defaultType,
          rawText: rawText,
        );
        if (piped != null) {
          usedLineIndices.add(i);
          results.add(piped);
          continue;
        }
      }

      final rawRoom = _extractRoom(line);
      final lineMode = detectExamMode(line, fallbackText: rawText);
      var finalRoom = (lineMode == 'Take Home' || lineMode == 'Online')
          ? ''
          : rawRoom;
      final lecturer = _extractLecturer(line);
      var course = _extractCourseCandidate(line, lecturer: lecturer);

      // Jika nama mata kuliah kosong pada baris tanggal/jam, cek baris tepat sebelum atau sesudahnya.
      if (course.isEmpty && i > 0 && !usedLineIndices.contains(i - 1)) {
        final prev = lines[i - 1];
        if (_extractTimeRange(prev) == null && !_isNoiseLine(prev)) {
          final prevLec = _extractLecturer(prev);
          course = _extractCourseCandidate(prev, lecturer: prevLec);
          if (course.isNotEmpty) usedLineIndices.add(i - 1);
        }
      }
      if (course.isEmpty && i + 1 < lines.length) {
        final next = lines[i + 1];
        if (_extractTimeRange(next) == null &&
            _extractDate(next, ref) == null &&
            !_isNoiseLine(next)) {
          final nextLec = _extractLecturer(next);
          course = _extractCourseCandidate(next, lecturer: nextLec);
          if (course.isNotEmpty) usedLineIndices.add(i + 1);
          if (finalRoom.isEmpty && lineMode == 'Offline') {
            finalRoom = _extractRoom(next);
          }
        }
      }
      if (finalRoom.isEmpty &&
          lineMode == 'Offline' &&
          i + 1 < lines.length &&
          !usedLineIndices.contains(i + 1)) {
        final nextRoom = _extractRoom(lines[i + 1]);
        if (nextRoom.isNotEmpty && _extractTimeRange(lines[i + 1]) == null) {
          finalRoom = nextRoom;
        }
      }

      if (course.isEmpty) continue;
      usedLineIndices.add(i);

      final examDate = DateTime(
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        parsedTime.startHour,
        parsedTime.startMinute,
      );
      final lineType = _detectLineType(line) ?? defaultType;

      results.add(ParsedExam(
        courseName: course,
        type: lineType,
        mode: lineMode,
        date: examDate,
        endMin: parsedTime.endMin,
        room: finalRoom,
      ));
    }

    return results;
  }

  static ParsedExam? _tryParseExamPipeRow(
    String line, {
    required DateTime effectiveDate,
    required ({int startHour, int startMinute, int endMin}) parsedTime,
    required String defaultType,
    required String rawText,
  }) {
    if (_isNoiseLine(line)) return null;
    final cells = line
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (cells.length < 3) return null;

    var timeIdx = -1;
    for (var i = 0; i < cells.length; i++) {
      if (_extractTimeRange(cells[i]) != null) {
        timeIdx = i;
        break;
      }
    }
    if (timeIdx < 0) return null;

    final body = <String>[];
    for (var i = timeIdx + 1; i < cells.length; i++) {
      body.add(cells[i]);
    }
    if (body.isEmpty) return null;

    var mode = detectExamMode(line, fallbackText: rawText);
    var room = '';
    var contentEnd = body.length;

    // Kolom paling kanan setelah Dosen biasanya adalah Ruangan / Online / Take Home.
    if (body.length >= 2) {
      final candidate = body.last.replaceAll(RegExp(r'[\.]+$'), '').trim();
      final looksLikeLecturer =
          candidate.contains(',') || _lecturerDegreeRe.hasMatch(candidate);
      if (!looksLikeLecturer && candidate.length <= 24) {
        contentEnd = body.length - 1;
        final colMode = detectExamMode(candidate);
        if (colMode == 'Take Home' || colMode == 'Online') {
          mode = colMode;
        } else {
          room = candidate;
        }
      }
    }

    final nameAndLecturer = body.sublist(0, contentEnd);
    if (nameAndLecturer.isEmpty) return null;

    var lecturerIdx = -1;
    for (var i = 0; i < nameAndLecturer.length; i++) {
      final cell = nameAndLecturer[i];
      if (cell.contains(',') || _lecturerDegreeRe.hasMatch(cell)) {
        lecturerIdx = i;
        break;
      }
    }

    String courseName;
    if (lecturerIdx > 0) {
      courseName = nameAndLecturer.sublist(0, lecturerIdx).join(' ').trim();
    } else if (nameAndLecturer.length >= 2 && lecturerIdx < 0) {
      courseName = nameAndLecturer.first;
    } else {
      final joined = nameAndLecturer.join(' ').trim();
      final lec = _extractLecturer(joined);
      courseName = _extractCourseCandidate(joined, lecturer: lec);
    }

    courseName = courseName
        .replaceAll(_academicYearRe, ' ')
        .replaceAll(_semesterWordRe, ' ')
        .replaceAll(_classCodeRe, ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    if (courseName.length < 3 || _isNoiseLine(courseName)) return null;

    return ParsedExam(
      courseName: courseName,
      type: _detectLineType(line) ?? defaultType,
      mode: mode,
      date: DateTime(
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        parsedTime.startHour,
        parsedTime.startMinute,
      ),
      endMin: parsedTime.endMin,
      room: room,
    );
  }

  static String detectExamMode(String line, {String fallbackText = ''}) {
    final l = line.toLowerCase();
    if (RegExp(r'\b(?:take[\s\-]?home|bawa\s+pulang)\b').hasMatch(l)) {
      return 'Take Home';
    }
    if (RegExp(r'\b(?:online|daring|zoom|gmeet|google\s*meet|teams|virtual)\b')
        .hasMatch(l)) {
      return 'Online';
    }
    if (RegExp(r'\b(?:offline|luring)\b').hasMatch(l)) {
      return 'Offline';
    }
    final f = fallbackText.toLowerCase();
    if (RegExp(r'\btake[\s\-]?home\b').hasMatch(f) &&
        !f.contains('offline') &&
        !f.contains('online')) {
      return 'Take Home';
    }
    return 'Offline';
  }

  static String detectCourseMode(String line) {
    final l = line.toLowerCase();
    if (RegExp(r'\b(?:online|daring|zoom|gmeet|google\s*meet|teams|virtual)\b')
        .hasMatch(l)) {
      return 'Online';
    }
    return 'Offline';
  }

  static int? extractWeekday(String line) {
    for (final m in _dayPrefixRe.allMatches(line)) {
      final key = m.group(0)!.replaceAll(',', '').toLowerCase();
      final day = _weekdays[key];
      if (day != null) return day;
    }
    return null;
  }

  static String? _detectLineType(String line) {
    final lower = line.toLowerCase();
    if (RegExp(r'\buts\b').hasMatch(lower)) return 'UTS';
    if (RegExp(r'\buas\b').hasMatch(lower)) return 'UAS';
    if (RegExp(r'\bpraktikum\b').hasMatch(lower)) return 'Praktikum';
    if (RegExp(r'\b(?:kuis|quiz)\b').hasMatch(lower)) return 'Kuis';
    return null;
  }

  static DateTime? _extractDate(String line, DateTime ref) {
    final withoutTimes = line.replaceAll(_timeRangeRe, ' ');

    final iso = _isoDateRe.firstMatch(withoutTimes);
    if (iso != null) {
      final y = int.tryParse(iso.group(1)!);
      final m = int.tryParse(iso.group(2)!);
      final d = int.tryParse(iso.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }

    for (final word in _wordDateRe.allMatches(withoutTimes)) {
      final d = int.tryParse(word.group(1)!);
      final monthKey = word.group(2)!.toLowerCase();
      final m = _months[monthKey];
      if (d != null && m != null && d >= 1 && d <= 31) {
        final y = word.group(3) != null ? int.parse(word.group(3)!) : ref.year;
        return DateTime(y, m, d);
      }
    }

    final numMatch = _numDateWithYearRe.firstMatch(withoutTimes);
    if (numMatch != null) {
      final d = int.tryParse(numMatch.group(1)!);
      final m = int.tryParse(numMatch.group(2)!);
      if (d != null && m != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        final parsedY = int.parse(numMatch.group(3)!);
        final y = parsedY < 100 ? 2000 + parsedY : parsedY;
        return DateTime(y, m, d);
      }
    }

    final slashMatch = _shortSlashDateRe.firstMatch(withoutTimes);
    if (slashMatch != null) {
      final d = int.tryParse(slashMatch.group(1)!);
      final m = int.tryParse(slashMatch.group(2)!);
      if (d != null && m != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(ref.year, m, d);
      }
    }

    return null;
  }

  static ({int startHour, int startMinute, int endMin})? _extractTimeRange(String line) {
    final range = _timeRangeRe.firstMatch(line);
    if (range != null) {
      final sh = int.parse(range.group(1)!);
      final sm = int.parse(range.group(2)!);
      final eh = int.parse(range.group(3)!);
      final em = int.parse(range.group(4)!);
      if (sh <= 23 && sm <= 59 && eh <= 23 && em <= 59) {
        final startMin = sh * 60 + sm;
        var endMin = eh * 60 + em;
        if (endMin <= startMin) endMin = startMin + 90;
        return (startHour: sh, startMinute: sm, endMin: endMin);
      }
    }

    // Hindari menangkap tanggal bertitik seperti 15.12.2026 sebagai jam.
    final cleaned = line
        .replaceAll(_isoDateRe, ' ')
        .replaceAll(_numDateWithYearRe, ' ')
        .replaceAll(_shortSlashDateRe, ' ');
    final single = _singleTimeRe.firstMatch(cleaned);
    if (single != null) {
      final sh = int.parse(single.group(1)!);
      final sm = int.parse(single.group(2)!);
      final startMin = sh * 60 + sm;
      return (startHour: sh, startMinute: sm, endMin: startMin + 90);
    }
    return null;
  }

  static String _extractRoom(String line) {
    final m = _roomRe.firstMatch(line);
    if (m != null) {
      return m.group(0)!.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return '';
  }

  static bool _isNoiseLine(String line) {
    final stripped = line.replaceAll(RegExp(r'[\|\-–—:,.\s\d]+'), '');
    if (stripped.length < 3) return true;
    // Baris berisi banyak kata header tabel tanpa huruf mata kuliah spesifik.
    return _headerNoiseRe.allMatches(line).length >= 2;
  }

  static String _extractCourseCandidate(String line, {String lecturer = ''}) {
    var s = line.replaceFirst(RegExp(r'^\s*\d{1,2}(?:\s*[\.\)]\s*|\s{2,})'), ' ');
    if (lecturer.isNotEmpty) {
      s = s.replaceFirst(lecturer, ' ');
    }
    s = s.replaceAll(_academicYearRe, ' ');
    s = s.replaceAll(_semesterWordRe, ' ');
    s = s.replaceAll(_classCodeRe, ' ');
    s = s.replaceAll(_timeRangeRe, ' ');
    s = s.replaceAll(_singleTimeRe, ' ');
    s = s.replaceAll(_isoDateRe, ' ');
    s = s.replaceAllMapped(
      _wordDateRe,
      (m) => _months.containsKey(m.group(2)!.toLowerCase()) ? ' ' : m.group(0)!,
    );
    s = s.replaceAll(_numDateWithYearRe, ' ');
    s = s.replaceAll(_shortSlashDateRe, ' ');
    s = s.replaceAll(_roomRe, ' ');
    s = s.replaceAll(_dayPrefixRe, ' ');
    s = s.replaceAll(_modeWordRe, ' ');
    s = s.replaceAll(_courseCodeRe, ' ');
    s = s.replaceAll(RegExp(r'\b\d+\s*sks\b', caseSensitive: false), ' ');
    s = s.replaceAll(RegExp(r'\b(?:uts|uas)\b', caseSensitive: false), ' ');
    s = s.replaceAll(RegExp(r'^\s*\d{1,2}\s*[\.\)]\s*'), ' ');
    s = s.replaceAll(RegExp(r'[\|\t\(\)]+'), ' ');
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[\-\–\—:,./]+|[\-\–\—:,./]+$'), '').trim();

    if (s.length < 3 || _isNoiseLine(s)) return '';
    return s;
  }

  static String _extractLecturer(String line) {
    // 1. Jika baris memiliki pemisah kolom (| atau tab/spasi lebar), cek per kolom.
    final cols = line
        .split(RegExp(r'\s*\|\s*|\t|\s{3,}'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (cols.length >= 2) {
      for (final col in cols) {
        if (_lecturerDegreeRe.hasMatch(col)) {
          return col;
        }
      }
    }

    // 2. Fallback untuk teks berspasi tunggal: cari segmen "Nama, Gelar."
    final m = RegExp(
      r'([A-Z][a-zA-Z\.\x27\-]+(?:\s+[A-Z][a-zA-Z\.\x27\-]+){0,6}),\s*((?:[A-Z][A-Za-z\.]{1,8}\.?(?:,\s*)?)+)',
    ).firstMatch(line);
    if (m != null) {
      final beforeComma = m.group(1)!.trim().split(RegExp(r'\s+'));
      final degrees = m.group(2)!.trim();
      final prefixIdx = beforeComma.indexWhere(
        (w) => RegExp(r'^(?:Prof|Dr|Ir|H|Hj)\.?$', caseSensitive: false).hasMatch(w),
      );
      final List<String> nameWords;
      if (prefixIdx >= 0) {
        nameWords = beforeComma.sublist(prefixIdx);
      } else {
        nameWords = beforeComma.length >= 4
            ? beforeComma.sublist(beforeComma.length - 2)
            : beforeComma;
      }
      return '${nameWords.join(' ')}, $degrees';
    }
    return '';
  }
}

/// Parser teks offline untuk jadwal kuliah mingguan dari screenshot atau PDF.
class CourseParser {
  CourseParser._();

  static List<ParsedCourse> parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final results = <ParsedCourse>[];
    final usedLineIndices = <int>{};
    int? activeDay;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.contains('|')) {
        final piped = _tryParsePipeRow(line);
        if (piped != null) {
          usedLineIndices.add(i);
          activeDay = piped.weekday;
          results.add(piped);
          continue;
        }
      }

      final day = ExamParser.extractWeekday(line);
      final parsedTime = ExamParser._extractTimeRange(line);

      if (day != null && parsedTime == null) {
        activeDay = day;
        continue;
      }

      if (parsedTime == null) continue;
      final effectiveDay = day ?? activeDay;
      if (effectiveDay == null) continue;
      if (day != null) activeDay = day;

      var room = ExamParser._extractRoom(line);
      var mode = ExamParser.detectCourseMode(line);
      var lecturer = ExamParser._extractLecturer(line);
      var name = ExamParser._extractCourseCandidate(line, lecturer: lecturer);

      if (name.isEmpty && i > 0 && !usedLineIndices.contains(i - 1)) {
        final prev = lines[i - 1];
        if (ExamParser._extractTimeRange(prev) == null &&
            !ExamParser._isNoiseLine(prev)) {
          if (lecturer.isEmpty) lecturer = ExamParser._extractLecturer(prev);
          name = ExamParser._extractCourseCandidate(prev, lecturer: lecturer);
          if (name.isNotEmpty) usedLineIndices.add(i - 1);
        }
      }
      if (name.isEmpty && i + 1 < lines.length) {
        final next = lines[i + 1];
        if (ExamParser._extractTimeRange(next) == null &&
            ExamParser.extractWeekday(next) == null &&
            !ExamParser._isNoiseLine(next)) {
          if (lecturer.isEmpty) lecturer = ExamParser._extractLecturer(next);
          name = ExamParser._extractCourseCandidate(next, lecturer: lecturer);
          if (name.isNotEmpty) usedLineIndices.add(i + 1);
          if (room.isEmpty) room = ExamParser._extractRoom(next);
          if (mode == 'Offline') mode = ExamParser.detectCourseMode(next);
        }
      }
      if (room.isEmpty && i + 1 < lines.length && !usedLineIndices.contains(i + 1)) {
        final next = lines[i + 1];
        if (ExamParser._extractTimeRange(next) == null) {
          final nextRoom = ExamParser._extractRoom(next);
          if (nextRoom.isNotEmpty) room = nextRoom;
          if (mode == 'Offline') mode = ExamParser.detectCourseMode(next);
        }
      }

      if (name.isEmpty) continue;
      usedLineIndices.add(i);

      final startMin = parsedTime.startHour * 60 + parsedTime.startMinute;
      if (room.isEmpty && mode == 'Online') {
        room = 'Online';
      }

      results.add(ParsedCourse(
        name: name,
        lecturer: lecturer,
        weekday: effectiveDay,
        startMin: startMin,
        endMin: parsedTime.endMin,
        room: room,
        mode: mode,
      ));
    }

    return results;
  }

  static ParsedCourse? _tryParsePipeRow(String line) {
    if (ExamParser._isNoiseLine(line)) return null;
    final cells = line
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (cells.length < 4) return null;

    var timeIdx = -1;
    ({int startHour, int startMinute, int endMin})? parsedTime;
    for (var i = cells.length - 1; i >= 0; i--) {
      final t = ExamParser._extractTimeRange(cells[i]);
      if (t != null) {
        timeIdx = i;
        parsedTime = t;
        break;
      }
    }
    if (timeIdx < 0 || parsedTime == null) return null;

    var dayIdx = -1;
    int? weekday;
    for (var i = timeIdx - 1; i >= 0; i--) {
      final d = ExamParser.extractWeekday(cells[i]);
      if (d != null) {
        dayIdx = i;
        weekday = d;
        break;
      }
    }
    if (dayIdx < 0 || weekday == null) return null;

    // Abaikan kolom Kelas, Semester, dan Tahun Ajaran di sebelah kiri.
    var startIdx = 0;
    for (var i = 0; i < dayIdx; i++) {
      if (ExamParser._academicYearRe.hasMatch(cells[i]) ||
          ExamParser._semesterWordRe.hasMatch(cells[i])) {
        startIdx = i + 1;
      }
    }
    while (startIdx < dayIdx &&
        (ExamParser._classCodeRe.hasMatch(cells[startIdx]) ||
            ExamParser._semesterWordRe.hasMatch(cells[startIdx]))) {
      startIdx++;
    }
    if (startIdx >= dayIdx) return null;

    final body = cells.sublist(startIdx, dayIdx);
    if (body.isEmpty) return null;

    var room = '';
    var mode = 'Offline';
    var contentEnd = body.length;

    // Kolom tepat sebelum Hari biasanya adalah Ruangan / Online.
    if (body.length >= 2) {
      final candidate = body.last.replaceAll(RegExp(r'[\.]+$'), '').trim();
      final looksLikeLecturer =
          candidate.contains(',') || ExamParser._lecturerDegreeRe.hasMatch(candidate);
      if (!looksLikeLecturer && candidate.length <= 24) {
        contentEnd = body.length - 1;
        if (ExamParser.detectCourseMode(candidate) == 'Online') {
          mode = 'Online';
          room = 'Online';
        } else {
          room = candidate;
        }
      }
    }

    final nameAndLecturer = body.sublist(0, contentEnd);
    if (nameAndLecturer.isEmpty) return null;

    var lecturerIdx = -1;
    for (var i = 0; i < nameAndLecturer.length; i++) {
      final cell = nameAndLecturer[i];
      if (cell.contains(',') || ExamParser._lecturerDegreeRe.hasMatch(cell)) {
        lecturerIdx = i;
        break;
      }
    }

    String name;
    String lecturer = '';
    if (lecturerIdx > 0) {
      name = nameAndLecturer.sublist(0, lecturerIdx).join(' ').trim();
      lecturer = nameAndLecturer.sublist(lecturerIdx).join(' ').trim();
    } else if (nameAndLecturer.length >= 2 && lecturerIdx < 0) {
      name = nameAndLecturer.first;
      lecturer = nameAndLecturer.sublist(1).join(' ').trim();
    } else {
      name = nameAndLecturer.join(' ').trim();
      if (lecturerIdx == 0) {
        lecturer = ExamParser._extractLecturer(name);
        name = ExamParser._extractCourseCandidate(name, lecturer: lecturer);
      }
    }

    name = name.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    if (name.length < 3 || ExamParser._isNoiseLine(name)) return null;

    final startMin = parsedTime.startHour * 60 + parsedTime.startMinute;
    return ParsedCourse(
      name: name,
      lecturer: lecturer,
      weekday: weekday,
      startMin: startMin,
      endMin: parsedTime.endMin,
      room: room,
      mode: mode,
    );
  }
}
