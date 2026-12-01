import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kampusku/models/models.dart';
import 'package:kampusku/providers/app_provider.dart';
import 'package:kampusku/screens/course_import_screen.dart';
import 'package:kampusku/screens/exam_import_screen.dart';
import 'package:kampusku/screens/schedule_screen.dart';
import 'package:kampusku/screens/task_form_screen.dart';
import 'package:kampusku/utils/exam_parser.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('ExamParser mem-parsing format tabel, tanggal numerik, dan header hari', () {
    const sample = '''
JADWAL UJIAN AKHIR SEMESTER (UAS)
No   Hari/Tanggal          Waktu           Mata Kuliah                Ruang
1    Senin, 15 Des 2026    08:00 - 10:00   Pemrograman Mobile         R.302
2    18/12/2026            13.00-14.30     Algoritma 2 Pemrograman    Lab Komputer 1
Kamis, 19 Desember 2026
09:30 - 11:00   Basis Data Lanjut   Gd. A 201
''';

    final list = ExamParser.parse(sample, now: DateTime(2026, 12, 1));
    expect(list.length, 3);

    expect(list[0].courseName, 'Pemrograman Mobile');
    expect(list[0].type, 'UAS');
    expect(list[0].date, DateTime(2026, 12, 15, 8, 0));
    expect(list[0].endMin, 10 * 60);
    expect(list[0].room, 'R.302');

    expect(list[1].courseName, 'Algoritma 2 Pemrograman');
    expect(list[1].date, DateTime(2026, 12, 18, 13, 0));
    expect(list[1].endMin, 14 * 60 + 30);
    expect(list[1].room, 'Lab Komputer 1');

    expect(list[2].courseName, 'Basis Data Lanjut');
    expect(list[2].date, DateTime(2026, 12, 19, 9, 30));
    expect(list[2].endMin, 11 * 60);
    expect(list[2].room, 'Gd. A 201');
  });

  test('ExamParser.groupLinesIntoRows menyusun ulang kolom OCR menjadi baris tabel', () {
    final items = [
      const PositionedText('08:00 - 10:00', Rect.fromLTWH(120, 40, 80, 16)),
      const PositionedText('15 Des 2026', Rect.fromLTWH(10, 41, 90, 16)),
      const PositionedText('R.204', Rect.fromLTWH(340, 40, 50, 16)),
      const PositionedText('Jaringan Komputer', Rect.fromLTWH(210, 42, 110, 16)),
    ];
    final rows = ExamParser.groupLinesIntoRows(items);
    final parsed = ExamParser.parse(rows, now: DateTime(2026, 12, 1));
    expect(parsed.length, 1);
    expect(parsed.first.courseName, 'Jaringan Komputer');
    expect(parsed.first.room, 'R.204');
  });

  testWidgets('ExamImportScreen meninjau, parse ulang, dan menyimpan jadwal ujian',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();

    const raw = 'Senin, 15 Des 2026  08:00 - 10:00  Pemrograman Mobile  R.302';
    final drafts = ExamParser.parse(raw);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: ExamImportScreen(
            sourceLabel: 'Screenshot',
            rawText: raw,
            drafts: drafts,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ditemukan 1 jadwal ujian'), findsOneWidget);
    expect(find.text('Pemrograman Mobile'), findsOneWidget);

    await tester.tap(find.text('Simpan 1 Jadwal Ujian'));
    await tester.pumpAndSettle();

    expect(provider.exams.length, 1);
    expect(provider.exams.first.courseName, 'Pemrograman Mobile');
    expect(provider.exams.first.room, 'R.302');
  });

  testWidgets('ScheduleScreen tab Ujian menampilkan tombol import OCR offline',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: ScheduleScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ujian (0)'));
    await tester.pumpAndSettle();

    expect(find.text('Screenshot'), findsOneWidget);
    expect(find.text('File PDF'), findsOneWidget);
  });

  test('ExamParser mendeteksi mode Offline, Online, dan Take Home', () {
    const sample = '''
15 Des 2026  08:00 - 10:00  Pemrograman Mobile  R.302  Offline
16 Des 2026  10:00 - 12:00  Etika Profesi  Zoom  Online
17 Des 2026  13:00 - 15:00  Metodologi Penelitian  Take Home
''';
    final list = ExamParser.parse(sample, now: DateTime(2026, 12, 1));
    expect(list.length, 3);
    expect(list[0].mode, 'Offline');
    expect(list[1].mode, 'Online');
    expect(list[2].mode, 'Take Home');
  });

  test('CourseParser mem-parsing jadwal kuliah dengan mode Offline dan Online', () {
    const sample = '''
Senin
08:00 - 10:00  Pemrograman Mobile  R.302  Offline
10:30 - 12:10  Basis Data Lanjut  Online (Zoom)
Selasa  13:00 - 14:40  Jaringan Komputer  Lab 1
''';
    final list = CourseParser.parse(sample);
    expect(list.length, 3);

    expect(list[0].name, 'Pemrograman Mobile');
    expect(list[0].weekday, 1);
    expect(list[0].mode, 'Offline');
    expect(list[0].room, 'R.302');

    expect(list[1].name, 'Basis Data Lanjut');
    expect(list[1].weekday, 1);
    expect(list[1].mode, 'Online');
    expect(list[1].room, 'Online');

    expect(list[2].name, 'Jaringan Komputer');
    expect(list[2].weekday, 2);
    expect(list[2].mode, 'Offline');
    expect(list[2].room, 'Lab 1');
  });

  testWidgets('CourseImportScreen menyimpan jadwal kuliah hasil parsing',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();

    const raw = 'Senin  08:00 - 10:00  Pemrograman Mobile  Online';
    final drafts = CourseParser.parse(raw);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: CourseImportScreen(
            sourceLabel: 'Screenshot',
            rawText: raw,
            drafts: drafts,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ditemukan 1 jadwal kuliah'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);

    await tester.tap(find.text('Simpan 1 Jadwal Kuliah'));
    await tester.pumpAndSettle();

    expect(provider.courses.length, 1);
    expect(provider.courses.first.mode, 'Online');
    expect(provider.courses.first.room, 'Online');
  });

  test('CourseParser mem-parsing tabel jadwal SIAKAD dengan dosen, ruangan, dan detik', () {
    const sample = '''
Jadwal Perkuliahan Semester ini
Kelas | Semester | Tahun Ajaran | Matkul | Dosen | Ruangan | Hari | Jam
TIF RP 24D CNS | Ganjil | 2026/2027 | Keamanan Informasi | Eka Hidayat, M.Kom. | B 204 | Selasa | 13:00:00 - 15:00:00
TIF RM 23B | Ganjil | 2026/2027 | Pengembangan Diri | Brian Damastu, M.Kom. | Online | Rabu | 19:00:00 - 20:20:00
TIF PK 23 | Ganjil | 2026/2027 | Intelegensi Buatan | Muhammad Shalahuddin, ST., MT. | Online | Kamis | 17:00:00 - 18:30:00
TIF RP 24D CNS | Ganjil | 2026/2027 | Sistem Informasi Enterprise | Erick Andika, S.Kom., M.Kom. | Online | Jumat | 08:00:00 - 10:00:00
TIF RP 24D CNS | Ganjil | 2026/2027 | Pemograman Web I | Ipan Saepul Milal, S.Kom. | B 101 | Selasa | 08:00:00 - 10:00:00
TIF RP 24D CNS | Ganjil | 2026/2027 | Pemrograman Mobile II | Dedi Rosadi, S.Kom. | B 202 | Kamis | 08:00:00 - 10:00:00
TIF RP 24D CNS | Ganjil | 2026/2027 | Sistem Mikroprosessor | Ari Hadhiwibowo, S.T., M.Kom. | B 201 | Jumat | 15:00:00 - 17:00:00
TIF RP 24D CNS | Ganjil | 2026/2027 | Keamanan Jaringan | Yasti Aisyah Primianjani, S.Kom., M.S.F. | B 203 | Rabu | 10:00:00 - 12:00:00
''';
    final list = CourseParser.parse(sample);
    expect(list.length, 8);

    expect(list[0].name, 'Keamanan Informasi');
    expect(list[0].lecturer, 'Eka Hidayat, M.Kom.');
    expect(list[0].room, 'B 204');
    expect(list[0].mode, 'Offline');
    expect(list[0].weekday, 2);
    expect(list[0].startMin, 13 * 60);
    expect(list[0].endMin, 15 * 60);

    expect(list[1].name, 'Pengembangan Diri');
    expect(list[1].lecturer, 'Brian Damastu, M.Kom.');
    expect(list[1].mode, 'Online');
    expect(list[1].room, 'Online');

    expect(list[4].name, 'Pemograman Web I');
    expect(list[4].room, 'B 101');
    expect(list[5].name, 'Pemrograman Mobile II');
    expect(list[5].room, 'B 202');
    expect(list[7].name, 'Keamanan Jaringan');
    expect(list[7].lecturer, 'Yasti Aisyah Primianjani, S.Kom., M.S.F.');
    expect(list[7].room, 'B 203');
  });

  testWidgets('ScheduleScreen menyembunyikan banner saat sudah ada jadwal & mendukung hapus',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();
    provider.saveCourse(Course(
      id: 'c1',
      name: 'Keamanan Informasi',
      room: 'B 204',
      weekday: DateTime.now().weekday,
      startMin: 13 * 60,
      endMin: 15 * 60,
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: ScheduleScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Import jadwal kuliah otomatis (OCR / PDF)'), findsNothing);
    expect(find.text('Keamanan Informasi'), findsOneWidget);

    // Tap FAB menampilkan pilihan manual + upload
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    expect(find.text('Input Manual Jadwal Kuliah'), findsOneWidget);
    expect(find.text('Import dari File PDF'), findsOneWidget);

    // Tutup sheet lalu hapus item via tombol delete
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(provider.courses, isEmpty);
    expect(find.text('Import jadwal kuliah otomatis (OCR / PDF)'), findsOneWidget);
  });

  testWidgets('TaskFormScreen memilih mata kuliah dari jadwal lewat ikon tanpa chip panjang',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();
    provider.saveCourse(const Course(
      id: 'c1',
      name: 'Keamanan Informasi',
      room: 'B 204',
      weekday: 2,
      startMin: 780,
      endMin: 900,
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TaskFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ActionChip), findsNothing);
    await tester.tap(find.byTooltip('Pilih dari jadwal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keamanan Informasi'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Keamanan Informasi'), findsOneWidget);
  });

  test('CourseParser mem-parsing output mentah Tesseract TSV dari screenshot user (8 matkul)', () {
    const rawOcr = '''
Jadwal Perkuliahan Semester ini
Kelas | Semester | Tahun Ajaran | Matkul | Dosen | Ruangan | Hari | Jam
TFRP24DCNS | Ganji | 2026/2027 | Keamanan Informasi | Eka Hidayat, MXom. | 8204 | Selasa | 1300.00 - 15:00:00
TIFRM 238 | Ganjil | 2026/2027 | Pengembangan Diri | Brian Damastu, MKom. | Online. | Rabu | 19:00:00 - 20:20:00
TIF PK 23 | Ganjil | 2026/2027 | Intelegensi Buatan | Muhammad Shalahuddin, ST, MT. | Online | Kamis | 17:00:00 - 18:30:00
TFRP24DCNS | Ganji | 2025/2027 | Sistem Informasi Enterprise | Erick Andika, | SKom, MKom. | Online | Jumat | 08:00:00 - 10:00:00
TIFRP24DCNS | Ganjil | 2026/2027 | Pemograman Web | | Ipan Saepul Milal, | S.Kom. | B10 | Selasa | 08:00:00 - 10:00:00
TIFRP24D CNS | Ganjil 2026/2027 | Pemrograman Mobile Il | Dedi Rosadi, SKom. | 8202 | Kamis | 08:00:00 - 10:00:00
TIFRP24DCNS | Ganjil | 2026/2027 | Sistem Mikroprosessor | Ari Hadhiwibowo, S.T., MKom. | B20! | Jumat | 15:00:00 - 17:00:00
TFRP24DCNS | Ganji | 2026/2027 | Keamanan Jaringan | Yasti Aisyah Primianjani, SKom, MSF. | 8203 | Rabu | 10:00:00 - 1200:00
''';
    final list = CourseParser.parse(rawOcr);
    expect(list.length, 8);

    expect(list[0].name, 'Keamanan Informasi');
    expect(list[0].weekday, 2);
    expect(list[0].startMin, 13 * 60);
    expect(list[0].endMin, 15 * 60);

    expect(list[1].name, 'Pengembangan Diri');
    expect(list[1].mode, 'Online');
    expect(list[1].room, 'Online');
    expect(list[1].startMin, 19 * 60);
    expect(list[1].endMin, 20 * 60 + 20);

    expect(list[2].name, 'Intelegensi Buatan');
    expect(list[2].mode, 'Online');
    expect(list[2].startMin, 17 * 60);
    expect(list[2].endMin, 18 * 60 + 30);

    expect(list[3].name, 'Sistem Informasi Enterprise');
    expect(list[3].lecturer, 'Erick Andika, SKom, MKom.');
    expect(list[3].mode, 'Online');

    expect(list[4].name, 'Pemograman Web');
    expect(list[4].lecturer, 'Ipan Saepul Milal, S.Kom.');

    expect(list[5].name, 'Pemrograman Mobile Il');
    expect(list[5].weekday, 4);

    expect(list[6].name, 'Sistem Mikroprosessor');
    expect(list[6].startMin, 15 * 60);
    expect(list[6].endMin, 17 * 60);

    expect(list[7].name, 'Keamanan Jaringan');
    expect(list[7].startMin, 10 * 60);
    expect(list[7].endMin, 12 * 60);
  });

  test('ExamParser mem-parsing jadwal ujian UTS tabel merged Rabu/Kamis tanpa memasukkan nama dosen', () {
    const rawExamOcr = '''
Jadwal Ujian (TIF RP 24D CNS)
UTS Ganjil 2026/2027 · Universitas Teknologi Bandung
Hari, Tanggal | Jam | Mata Kuliah | Dosen | Ruangan
16:00-18:00 | Network Security | Yasti Aisyah Primianjani, S.Kom., M.S.F. | Take Home
Rabu, 25 Nov 2026
18:30-19:50 | Pengembangan Diri (Personal Development) | Brian Damastu, S.T., M.Kom. | Online
16:00-18:00 | Information Security | Eka Hidayat, M.Kom. | Take Home
Kamis, 26 Nov 2026
18:30-20:45 | Intelegensi Buatan (Artificial Intelegence) | Dr. Muhammad Shalahuddin, S.T., M.T. | Online
Jumat, 27 Nov 2026 | 16:00-18:00 | Sistem Mikroprosesor | Ari Hadhiwibowo, S.T., M.Kom. | B 301
Senin, 30 Nov 2026 | 14:00-16:00 | Pemrograman Web I | Ipan Saepul Milal, S.Kom | A 101
Selasa, 1 Des 2026 | 16:00-18:00 | Pemrograman Mobile II | Dedi Rosadi, S.Kom. | Take Home
Rabu, 2 Des 2026 | 16:00-18:00 | Sistem Informasi Enterprise | Erick Andika, S.Kom., M.Kom. | Online
''';
    final list = ExamParser.parse(rawExamOcr, now: DateTime(2026, 12, 1));
    expect(list.length, 8);

    expect(list[0].type, 'UTS');
    expect(list[0].courseName, 'Network Security');
    expect(list[0].date, DateTime(2026, 11, 25, 16, 0));
    expect(list[0].endMin, 18 * 60);
    expect(list[0].mode, 'Take Home');
    expect(list[0].room, '');

    expect(list[1].courseName, 'Pengembangan Diri (Personal Development)');
    expect(list[1].date, DateTime(2026, 11, 25, 18, 30));
    expect(list[1].mode, 'Online');

    expect(list[2].courseName, 'Information Security');
    expect(list[2].date, DateTime(2026, 11, 26, 16, 0));
    expect(list[2].mode, 'Take Home');

    expect(list[3].courseName, 'Intelegensi Buatan (Artificial Intelegence)');
    expect(list[3].date, DateTime(2026, 11, 26, 18, 30));
    expect(list[3].endMin, 20 * 60 + 45);
    expect(list[3].mode, 'Online');
    expect(list[3].courseName.contains('Shalahuddin'), isFalse);

    expect(list[4].courseName, 'Sistem Mikroprosesor');
    expect(list[4].date, DateTime(2026, 11, 27, 16, 0));
    expect(list[4].mode, 'Offline');
    expect(list[4].room, 'B 301');

    expect(list[5].courseName, 'Pemrograman Web I');
    expect(list[5].date, DateTime(2026, 11, 30, 14, 0));
    expect(list[5].room, 'A 101');

    expect(list[6].courseName, 'Pemrograman Mobile II');
    expect(list[6].date, DateTime(2026, 12, 1, 16, 0));
    expect(list[6].mode, 'Take Home');

    expect(list[7].courseName, 'Sistem Informasi Enterprise');
    expect(list[7].date, DateTime(2026, 12, 2, 16, 0));
    expect(list[7].mode, 'Online');

    // Uji juga fallback teks berspasi tunggal tanpa pemisah '|'
    final singleSpaced = ExamParser.parse(
      'Kamis, 26 Nov 2026 18:30-20:45 Intelegensi Buatan (Artificial Intelegence) Dr. Muhammad Shalahuddin, S.T., M.T. Online',
      now: DateTime(2026, 12, 1),
    );
    expect(singleSpaced.length, 1);
    expect(singleSpaced.first.courseName, 'Intelegensi Buatan Artificial Intelegence');
    expect(singleSpaced.first.courseName.contains('Shalahuddin'), isFalse);
    expect(singleSpaced.first.mode, 'Online');
  });
}
