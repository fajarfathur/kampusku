import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/exam_ocr_service.dart';
import '../utils/exam_parser.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';
import 'course_form_screen.dart';
import 'course_import_screen.dart';
import 'exam_form_screen.dart';
import 'exam_import_screen.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _day = DateTime.now().weekday;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _pickAndImportImage({
    required bool forExam,
    ImageSource? source,
  }) async {
    if (_busy) return;
    Uint8List? bytes;
    try {
      if (kIsWeb || source == null) {
        final picked = await FilePicker.pickFile(type: FileType.image);
        if (picked != null) {
          bytes = await picked.readAsBytes();
        }
      } else {
        final picked = await ImagePicker().pickImage(source: source);
        if (picked != null) {
          bytes = await picked.readAsBytes();
        }
      }
    } catch (e) {
      if (mounted) {
        showMsg(
          context,
          'Gagal membuka pemilih foto. Coba hentikan lalu jalankan ulang flutter run ($e)',
        );
      }
      return;
    }
    if (bytes == null || !mounted) return;
    final imgBytes = bytes;
    await _runImport(
      forExam: forExam,
      sourceLabel: 'Screenshot',
      extract: () => ExamOcrService.extractTextFromImageBytes(imgBytes),
    );
  }

  Future<void> _importPdf({required bool forExam}) async {
    if (_busy) return;
    Uint8List? pdfBytes;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked != null) {
        pdfBytes = await picked.readAsBytes();
      }
    } catch (e) {
      if (mounted) {
        showMsg(
          context,
          'Gagal membuka pemilih PDF. Coba hentikan lalu jalankan ulang flutter run ($e)',
        );
      }
      return;
    }
    if (pdfBytes == null || !mounted) return;
    final bytes = pdfBytes;
    await _runImport(
      forExam: forExam,
      sourceLabel: 'PDF',
      extract: () => ExamOcrService.extractTextFromPdfBytes(bytes),
    );
  }

  Future<void> _runImport({
    required bool forExam,
    required String sourceLabel,
    required Future<String> Function() extract,
  }) async {
    setState(() => _busy = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Membaca jadwal ${forExam ? 'ujian' : 'kuliah'} dari $sourceLabel…',
              ),
            ),
          ]),
        ),
      ),
    );

    String? rawText;
    Object? err;
    try {
      rawText = await extract();
    } catch (e) {
      err = e;
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() => _busy = false);
      }
    }

    if (!mounted) return;
    if (err != null) {
      showMsg(context, 'Gagal membaca $sourceLabel: $err');
      return;
    }

    final text = rawText ?? '';
    if (forExam) {
      final drafts = ExamParser.parse(text);
      final savedCount = await Navigator.push<int>(
        context,
        MaterialPageRoute(
          builder: (_) => ExamImportScreen(
            sourceLabel: sourceLabel,
            rawText: text,
            drafts: drafts,
          ),
        ),
      );
      if (savedCount != null && savedCount > 0 && mounted) {
        showMsg(context, '$savedCount jadwal ujian ditambahkan');
      }
      return;
    }

    final drafts = CourseParser.parse(text);
    final res = await Navigator.push<({int saved, List<String> conflicts})>(
      context,
      MaterialPageRoute(
        builder: (_) => CourseImportScreen(
          sourceLabel: sourceLabel,
          rawText: text,
          drafts: drafts,
        ),
      ),
    );
    if (res != null && mounted) {
      if (res.conflicts.isNotEmpty) {
        showMsg(
          context,
          '${res.saved} jadwal disimpan; ${res.conflicts.length} bentrok dilewati',
        );
      } else if (res.saved > 0) {
        showMsg(context, '${res.saved} jadwal kuliah ditambahkan');
      }
    }
  }

  void _onTapScreenshot({required bool forExam}) {
    if (kIsWeb) {
      _pickAndImportImage(forExam: forExam);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih Screenshot / Gambar dari Galeri'),
              onTap: () {
                Navigator.pop(c);
                _pickAndImportImage(
                    forExam: forExam, source: ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Foto Jadwal dengan Kamera'),
              onTap: () {
                Navigator.pop(c);
                _pickAndImportImage(
                    forExam: forExam, source: ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _importBanner({
    required bool forExam,
    required String title,
    required String subtitle,
  }) {
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.document_scanner_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ]),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 12, color: sec)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: _busy ? null : () => _onTapScreenshot(forExam: forExam),
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text(kIsWeb ? 'Upload Foto' : 'Screenshot'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: _busy ? null : () => _importPdf(forExam: forExam),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('File PDF'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _showAddOptions({required bool forExam}) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_note_outlined),
              title: Text(forExam ? 'Input Manual Jadwal Ujian' : 'Input Manual Jadwal Kuliah'),
              onTap: () {
                Navigator.pop(c);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => forExam
                        ? const ExamFormScreen()
                        : CourseFormScreen(initialDay: _day),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text(kIsWeb ? 'Upload Foto / Screenshot (OCR)' : 'Import dari Screenshot / Kamera'),
              onTap: () {
                Navigator.pop(c);
                _onTapScreenshot(forExam: forExam);
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Import dari File PDF'),
              onTap: () {
                Navigator.pop(c);
                _importPdf(forExam: forExam);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClearAll(AppProvider p, bool onExams) async {
    final label = onExams ? 'semua jadwal ujian' : 'semua jadwal kuliah';
    if (await confirmDialog(context, 'Hapus $label?', 'Semua data $label akan dihapus.')) {
      onExams ? p.clearExams() : p.clearCourses();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final onExams = _tabs.index == 1;
    final canClear = onExams ? p.exams.isNotEmpty : p.courses.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal'),
        actions: [
          if (canClear)
            IconButton(
              tooltip: onExams ? 'Hapus semua ujian' : 'Hapus semua kuliah',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClearAll(p, onExams),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Kuliah'),
            Tab(text: 'Ujian (${p.exams.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(forExam: onExams),
        icon: const Icon(Icons.add),
        label: Text(onExams ? 'Tambah Ujian' : 'Tambah'),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _coursesTab(context, p),
          _examsTab(context, p),
        ],
      ),
    );
  }

  Widget _coursesTab(BuildContext context, AppProvider p) {
    final list = p.courses.where((c) => c.weekday == _day).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    return Column(children: [
      if (p.courses.isEmpty)
        _importBanner(
          forExam: false,
          title: 'Import jadwal kuliah otomatis (OCR / PDF)',
          subtitle: kIsWeb
              ? 'Upload foto/screenshot jadwal atau file PDF langsung dari browser.'
              : 'Pindai dari screenshot atau file PDF secara offline.',
        ),
      SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          itemCount: 7,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => ChoiceChip(
            label: Text(Logic.dayNames[i]),
            selected: _day == i + 1,
            onSelected: (_) => setState(() => _day = i + 1),
          ),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ? EmptyState(
                icon: Icons.event_available,
                title: 'Tidak ada kuliah',
                message: p.courses.isEmpty
                    ? 'Import dari foto/PDF di atas atau ketuk Tambah untuk membuat jadwal.'
                    : 'Belum ada jadwal pada hari ini. Ketuk Tambah untuk menambah.')
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _courseItem(context, list[i]),
              ),
      ),
    ]);
  }

  Widget _examsTab(BuildContext context, AppProvider p) {
    final now = DateTime.now();
    final list = [...p.exams]..sort((a, b) => a.date.compareTo(b.date));

    return Column(children: [
      if (p.exams.isEmpty)
        _importBanner(
          forExam: true,
          title: 'Import jadwal ujian otomatis (OCR / PDF)',
          subtitle: kIsWeb
              ? 'Upload foto/screenshot jadwal ujian atau file PDF langsung dari browser.'
              : 'Pindai dari screenshot atau file PDF secara offline.',
        ),
      Expanded(
        child: list.isEmpty
            ? const EmptyState(
                icon: Icons.fact_check_outlined,
                title: 'Belum ada jadwal ujian',
                message:
                    'Import dari foto/PDF di atas atau ketuk Tambah Ujian.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _examItem(context, list[i], now),
              ),
      ),
    ]);
  }

  Widget _courseItem(BuildContext context, Course c) {
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    return Dismissible(
      key: ValueKey(c.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDialog(
          context, 'Hapus jadwal?', '${c.name} akan dihapus dari jadwal.'),
      onDismissed: (_) => context.read<AppProvider>().deleteCourse(c.id),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
            color: AppColors.danger, borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => CourseFormScreen(course: c))),
        child: Row(children: [
          Column(children: [
            Text(Logic.fmtMin(c.startMin),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(Logic.fmtMin(c.endMin), style: TextStyle(fontSize: 12, color: sec)),
          ]),
          Container(
              width: 3,
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                  color: AppColors.teal, borderRadius: BorderRadius.circular(2))),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                StatusBadge(label: c.mode, tone: Logic.modeTone(c.mode)),
              ]),
              const SizedBox(height: 2),
              Text(
                '${c.room}${c.building.isEmpty ? '' : ', ${c.building}'}'
                '${c.lecturer.isEmpty ? '' : ' · ${c.lecturer}'}',
                style: TextStyle(fontSize: 13, color: sec),
              ),
            ]),
          ),
          IconButton(
            tooltip: 'Hapus jadwal',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () async {
              final p = context.read<AppProvider>();
              if (await confirmDialog(
                context,
                'Hapus jadwal?',
                '${c.name} akan dihapus dari jadwal.',
              )) {
                p.deleteCourse(c.id);
              }
            },
          ),
        ]),
      ),
    );
  }

  Widget _examItem(BuildContext context, ExamItem e, DateTime now) {
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    final passed = e.date.isBefore(now);
    final label = passed ? 'Selesai' : Logic.deadlineLabel(e.date, now);
    final tone = passed ? Tone.info : Logic.deadlineTone(e.date, now);

    return Dismissible(
      key: ValueKey('exam_${e.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDialog(
          context, 'Hapus jadwal ujian?', '${e.courseName} akan dihapus.'),
      onDismissed: (_) => context.read<AppProvider>().deleteExam(e.id),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
            color: AppColors.danger, borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ExamFormScreen(exam: e))),
        child: Row(children: [
          Column(children: [
            Text(Logic.fmtMin(e.startMin),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(Logic.fmtMin(e.endMin), style: TextStyle(fontSize: 12, color: sec)),
          ]),
          Container(
            width: 3,
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
                color: AppColors.navy, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(label: e.type, tone: Tone.info),
                  StatusBadge(label: e.mode, tone: Logic.modeTone(e.mode)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                e.courseName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '${DateFormat('EEE, d MMM y', 'id_ID').format(e.date)}'
                '${e.room.isEmpty ? '' : ' · ${e.room}'}'
                '${e.note.isEmpty ? '' : ' · ${e.note}'}',
                style: TextStyle(fontSize: 12, color: sec),
              ),
            ]),
          ),
          const SizedBox(width: 6),
          StatusBadge(label: label, tone: tone),
          IconButton(
            tooltip: 'Hapus ujian',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () async {
              final p = context.read<AppProvider>();
              if (await confirmDialog(
                context,
                'Hapus jadwal ujian?',
                '${e.courseName} akan dihapus.',
              )) {
                p.deleteExam(e.id);
              }
            },
          ),
        ]),
      ),
    );
  }
}
