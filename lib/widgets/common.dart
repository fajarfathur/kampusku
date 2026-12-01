import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/logic.dart';

/// Kartu dengan sudut membulat (radius 16).
class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(16);
    return Material(
      color: color ?? Theme.of(context).cardColor,
      borderRadius: r,
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Badge status berbentuk pil.
class StatusBadge extends StatelessWidget {
  final String label;
  final Tone tone;
  const StatusBadge({super.key, required this.label, required this.tone});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      Tone.success => (const Color(0xFFE3F4EA), AppColors.success),
      Tone.warning => (const Color(0xFFFEF1DC), AppColors.warning),
      Tone.danger => (const Color(0xFFFDE8E6), AppColors.danger),
      Tone.info => (const Color(0xFFE1ECF7), AppColors.navy),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label,
          style:
              TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: sec),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(message,
                textAlign: TextAlign.center, style: TextStyle(color: sec)),
          ],
        ),
      ),
    );
  }
}

class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 36});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Text.rich(TextSpan(children: [
      TextSpan(
          text: 'Kampus',
          style: TextStyle(color: dark ? Colors.white : AppColors.navy)),
      TextSpan(
          text: 'Ku',
          style: TextStyle(color: dark ? AppColors.teal : AppColors.tealDark)),
    ]),
        style: TextStyle(
            fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -1));
  }
}

Future<bool> confirmDialog(BuildContext context, String title, String msg,
    {String ok = 'Hapus'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Modal pemilih mata kuliah dari jadwal yang tersedia (mengembalikan nama terpilih).
Future<String?> pickCourseNameSheet(
  BuildContext context,
  List<String> courseNames,
) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'Pilih dari jadwal kuliah',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: courseNames.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(
                  courseNames[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.pop(c, courseNames[i]),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void showMsg(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

/// Pil status progres 3 tahap (To Do 0%, Doing 50%, Done 100%).
class StatusProgressMenu extends StatelessWidget {
  final int status;
  final String tooltip;
  final ValueChanged<int> onSelected;

  const StatusProgressMenu({
    super.key,
    required this.status,
    required this.tooltip,
    required this.onSelected,
  });

  static const _labels = ['To Do', 'Doing', 'Done'];

  @override
  Widget build(BuildContext context) {
    final s = status.clamp(0, 2);
    final (bg, fg) = switch (s) {
      2 => (const Color(0xFFE3F4EA), AppColors.success),
      1 => (const Color(0xFFFEF1DC), AppColors.warning),
      _ => (const Color(0xFFE1ECF7), AppColors.navy),
    };
    return PopupMenuButton<int>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (var i = 0; i < _labels.length; i++)
          PopupMenuItem(value: i, child: Text('${_labels[i]} (${i * 50}%)')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(
            _labels[s],
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 2),
          Icon(Icons.arrow_drop_down, size: 14, color: fg),
        ]),
      ),
    );
  }
}

/// Kartu ringkasan + editor teks hasil OCR/PDF yang bisa di-parse ulang.
class OcrRawTextCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onReparse;
  const OcrRawTextCard({
    super.key,
    required this.controller,
    required this.onReparse,
  });

  @override
  Widget build(BuildContext context) {
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        title: const Text(
          'Teks hasil ekstraksi OCR / PDF',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Bisa diedit atau ditempel lalu ketuk Parse ulang',
          style: TextStyle(fontSize: 12, color: sec),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            controller: controller,
            maxLines: 6,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              hintText: 'Teks hasil OCR/PDF…',
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 40),
              ),
              onPressed: onReparse,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Parse ulang'),
            ),
          ),
        ],
      ),
    );
  }
}
