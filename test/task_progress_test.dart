import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kampusku/models/models.dart';
import 'package:kampusku/providers/app_provider.dart';
import 'package:kampusku/screens/task_detail_screen.dart';
import 'package:kampusku/screens/task_form_screen.dart';
import 'package:kampusku/screens/task_list_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('TaskItem mendukung progres 3 tahap dan format JSON lama', () {
    final legacyDone = TaskItem.fromJson({
      'id': '1',
      'title': 'Laporan',
      'courseName': 'Mobile',
      'deadline': DateTime(2026, 12, 10).toIso8601String(),
      'priority': 1,
      'done': true,
    });
    expect(legacyDone.status, 2);
    expect(legacyDone.percent, 100);
    expect(legacyDone.done, isTrue);

    final doing = legacyDone.copyWith(status: 1);
    expect(doing.status, 1);
    expect(doing.percent, 50);
    expect(doing.done, isFalse);
  });

  testWidgets('TaskListScreen menampilkan dan mengubah progres tugas pribadi',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();
    provider.saveTask(TaskItem(
      id: 't1',
      title: 'Tugas Flutter',
      courseName: 'Pemrograman Mobile',
      deadline: DateTime.now().add(const Duration(days: 2)),
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TaskListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
    await tester.tap(find.byTooltip('Ubah progres Tugas Flutter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doing (50%)'));
    await tester.pumpAndSettle();

    expect(provider.tasks.first.status, 1);
    expect(find.text('50%'), findsOneWidget);

    // Filter ke Doing lalu ke Done
    await tester.tap(find.widgetWithText(ChoiceChip, 'Doing'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Flutter'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Done'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Flutter'), findsNothing);

    // Kembali ke Semua dan uji filter prioritas
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filter prioritas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prioritas Tinggi'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Flutter'), findsNothing);

    await tester.tap(find.byTooltip('Filter prioritas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semua prioritas'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas Flutter'), findsOneWidget);
  });

  testWidgets('TaskDetailScreen mengubah progres lewat SegmentedButton',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();
    provider.saveTask(TaskItem(
      id: 't1',
      title: 'Kuis',
      courseName: 'Basis Data',
      deadline: DateTime.now().add(const Duration(days: 1)),
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TaskDetailScreen(taskId: 't1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
    await tester.tap(find.text('Doing'));
    await tester.pumpAndSettle();
    expect(provider.tasks.first.status, 1);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(provider.tasks.first.status, 2);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('TaskFormScreen tidak mengizinkan tanggal sebelum hari ini',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TaskFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih tenggat'));
    await tester.pumpAndSettle();

    final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    expect(picker.firstDate, today);
  });
}
