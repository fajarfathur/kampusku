import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusku/models/models.dart';
import 'package:kampusku/providers/app_provider.dart';
import 'package:kampusku/screens/group_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('GroupScreen progres per anggota per tugas (To Do 0%, Doing 50%, Done 100%)',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final provider = AppProvider();
    await provider.init();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: GroupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Tambah tugas 1: Bahasa (Fajar, Aril)
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Bahasa');
    await tester.enterText(find.byType(TextFormField).at(1), 'Fajar');
    await tester.tap(find.text('Tambah nama'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'Aril');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Tambah tugas 2: Judul (Saya, Dia)
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Judul');
    await tester.enterText(find.byType(TextFormField).at(1), 'Saya');
    await tester.tap(find.text('Tambah nama'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'Dia');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(provider.cards.length, 2);
    expect(find.text('To Do (2)'), findsOneWidget);
    expect(find.text('Kontribusi anggota'), findsNothing);

    // Ubah status Fajar saja menjadi Doing (50%)
    await tester.tap(find.byTooltip('Ubah status Fajar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doing (50%)'));
    await tester.pumpAndSettle();

    expect(find.text('To Do (1)'), findsOneWidget);
    expect(find.text('Doing (1)'), findsOneWidget);

    // Pindah ke tab Doing dan cek progres masing-masing
    await tester.tap(find.text('Doing (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    // Ubah Fajar ke Done (100%) dan Aril ke Done (100%)
    await tester.tap(find.byTooltip('Ubah status Fajar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done (100%)'));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.byTooltip('Ubah status Aril'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done (100%)'));
    await tester.pumpAndSettle();

    expect(find.text('Doing (0)'), findsOneWidget);
    expect(find.text('Done (1)'), findsOneWidget);
  });

  test('KanbanCard.fromJson mendukung format lama assignee tunggal', () {
    final card = KanbanCard.fromJson({
      'id': '1',
      'title': 'Makalah',
      'assignee': 'Citra',
      'status': 1,
    });
    expect(card.assignees, ['Citra']);
    expect(card.statusOf('Citra'), 1);
    expect(card.percentOf('Citra'), 50);
    expect(card.overallPercent, 50);
  });
}
