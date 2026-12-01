import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';

/// Papan Kanban kelompok (To Do, Doing, Done) + laporan kontribusi.
class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key});

  static const _titles = ['To Do', 'Doing', 'Done'];

  Future<void> _add(BuildContext context) async {
    final result = await showDialog<({String title, List<String> assignees})>(
      context: context,
      builder: (_) => const _AddGroupTaskDialog(),
    );
    if (result != null && context.mounted) {
      context.read<AppProvider>().addCard(result.title, result.assignees);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelompok'),
          bottom: TabBar(tabs: [
            for (var i = 0; i < 3; i++)
              Tab(text: '${_titles[i]} (${p.cards.where((c) => c.status == i).length})'),
          ]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _add(context),
          icon: const Icon(Icons.add),
          label: const Text('Tambah'),
        ),
        body: TabBarView(children: [
          for (var i = 0; i < 3; i++) _column(context, p, i),
        ]),
      ),
    );
  }

  Widget _column(BuildContext context, AppProvider p, int status) {
    final list = p.cards.where((c) => c.status == status).toList();
    if (list.isEmpty) {
      return EmptyState(
          icon: Icons.view_kanban_outlined,
          title: 'Kolom ${_titles[status]} kosong',
          message: status == 0 ? 'Ketuk Tambah untuk membuat tugas kelompok.' : 'Pindahkan kartu dari kolom lain.');
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final c = list[i];
        final overall = c.overallPercent;
        return AppCard(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    c.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                  label: '$overall%',
                  tone: overall == 100
                      ? Tone.success
                      : overall > 0
                          ? Tone.warning
                          : Tone.info,
                ),
                PopupMenuButton<int>(
                  tooltip: 'Aksi',
                  onSelected: (v) {
                    if (v == -1) {
                      p.deleteCard(c.id);
                    } else {
                      p.moveCard(c.id, v);
                    }
                  },
                  itemBuilder: (_) => [
                    for (var s = 0; s < 3; s++)
                      if (s != c.status)
                        PopupMenuItem(
                          value: s,
                          child: Text('Semua ke ${_titles[s]}'),
                        ),
                    const PopupMenuItem(value: -1, child: Text('Hapus')),
                  ],
                ),
              ]),
              if (c.assignees.isNotEmpty) const SizedBox(height: 8),
              for (final member in c.assignees)
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 8),
                  child: Builder(builder: (_) {
                    final ms = c.statusOf(member);
                    final pct = c.percentOf(member);
                    return Row(children: [
                      SizedBox(
                        width: 72,
                        child: Text(
                          member,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: pct / 100,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          color: ms == 2 ? AppColors.success : AppColors.teal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '$pct%',
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      StatusProgressMenu(
                        status: ms,
                        tooltip: 'Ubah status $member',
                        onSelected: (s) => p.updateMemberStatus(c.id, member, s),
                      ),
                    ]);
                  }),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AddGroupTaskDialog extends StatefulWidget {
  const _AddGroupTaskDialog();

  @override
  State<_AddGroupTaskDialog> createState() => _AddGroupTaskDialogState();
}

class _AddGroupTaskDialogState extends State<_AddGroupTaskDialog> {
  final _key = GlobalKey<FormState>();
  final _title = TextEditingController();
  final List<TextEditingController> _members = [TextEditingController()];

  @override
  void dispose() {
    _title.dispose();
    for (final c in _members) {
      c.dispose();
    }
    super.dispose();
  }

  void _addMember() {
    setState(() => _members.add(TextEditingController()));
  }

  void _removeMember(int index) {
    if (_members.length <= 1) return;
    final removed = _members.removeAt(index);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.pop(
      context,
      (
        title: _title.text,
        assignees: _members.map((c) => c.text).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah tugas kelompok'),
      content: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Judul tugas'),
                validator: (v) => Logic.validateRequired(v, 'Judul'),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _members.length; i++)
                Padding(
                  key: ObjectKey(_members[i]),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _members[i],
                          decoration: InputDecoration(
                            labelText: _members.length == 1
                                ? 'Ditugaskan ke'
                                : 'Nama anggota ${i + 1}',
                          ),
                          validator: (v) =>
                              Logic.validateRequired(v, 'Nama anggota'),
                        ),
                      ),
                      if (_members.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 4, top: 4),
                          child: IconButton(
                            tooltip: 'Hapus nama',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close),
                            onPressed: () => _removeMember(i),
                          ),
                        ),
                    ],
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addMember,
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                  label: const Text('Tambah nama'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
