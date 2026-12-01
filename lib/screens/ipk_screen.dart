import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../utils/logic.dart';
import '../widgets/common.dart';

/// Kalkulator IP, IPK, dan simulasi target IPK.
class IpkScreen extends StatefulWidget {
  const IpkScreen({super.key});
  @override
  State<IpkScreen> createState() => _IpkScreenState();
}

class _IpkScreenState extends State<IpkScreen> {
  final List<GradeEntry> _entries = [GradeEntry()];
  final _prevIpk = TextEditingController();
  final _prevSks = TextEditingController();
  final _target = TextEditingController();
  final _nextSks = TextEditingController();

  @override
  void dispose() {
    for (final c in [_prevIpk, _prevSks, _target, _nextSks]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kalkulator Akademik'),
          bottom: const TabBar(tabs: [
            Tab(text: 'IP'),
            Tab(text: 'IPK'),
            Tab(text: 'Target'),
          ]),
        ),
        body: TabBarView(children: [_ipTab(), _ipkTab(), _targetTab()]),
      ),
    );
  }

  Widget _result(String label, String value, {Color? color}) => AppCard(
        color: color ?? AppColors.navy,
        child: Column(children: [
          Text(label, style: const TextStyle(color: Color(0xFFBFE9E5), fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _ipTab() {
    final ip = Logic.calcIp(_entries);
    final sks = Logic.totalSks(_entries);
    return ListView(padding: const EdgeInsets.all(16), children: [
      _result('IP SEMESTER ($sks SKS)', ip.toStringAsFixed(2)),
      const SizedBox(height: 16),
      for (final e in _entries)
        Padding(
          key: ObjectKey(e),
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  initialValue: e.name,
                  onChanged: (v) => e.name = v,
                  decoration: const InputDecoration(labelText: 'Mata kuliah'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 64,
                child: DropdownButtonFormField<int>(
                  initialValue: e.sks,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'SKS', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 14)),
                  items: [for (var i = 1; i <= 6; i++) DropdownMenuItem(value: i, child: Text('$i'))],
                  onChanged: (v) => setState(() => e.sks = v ?? e.sks),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 80,
                child: DropdownButtonFormField<String>(
                  initialValue: e.grade,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Nilai', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 14)),
                  items: [for (final g in Logic.gradeScale.keys) DropdownMenuItem(value: g, child: Text(g))],
                  onChanged: (v) => setState(() => e.grade = v ?? e.grade),
                ),
              ),
              IconButton(
                tooltip: 'Hapus baris',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close),
                onPressed: _entries.length == 1 ? null : () => setState(() => _entries.remove(e)),
              ),
            ]),
          ),
        ),
      OutlinedButton.icon(
        onPressed: () => setState(() => _entries.add(GradeEntry())),
        icon: const Icon(Icons.add),
        label: const Text('Tambah mata kuliah'),
      ),
    ]);
  }

  Widget _numField(TextEditingController c, String label, {bool decimal = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: label),
        ),
      );

  Widget _ipkTab() {
    final pi = Logic.parseNum(_prevIpk.text);
    final ps = int.tryParse(_prevSks.text.trim());
    final ip = Logic.calcIp(_entries);
    final sks = Logic.totalSks(_entries);
    String? error;
    if (_prevIpk.text.isNotEmpty && (pi == null || pi < 0 || pi > 4)) {
      error = 'IPK sebelumnya harus 0–4';
    } else if (_prevSks.text.isNotEmpty && (ps == null || ps < 0)) {
      error = 'SKS sebelumnya harus berupa angka';
    }
    final ready = pi != null && ps != null && error == null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _numField(_prevIpk, 'IPK sebelumnya (mis. 3,45)', decimal: true),
      _numField(_prevSks, 'Total SKS sebelumnya'),
      if (error != null)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(error, style: const TextStyle(color: AppColors.danger))),
      Text('IP semester ini diambil dari tab IP: ${ip.toStringAsFixed(2)} ($sks SKS).'),
      const SizedBox(height: 12),
      ready
          ? _result('IPK BARU', Logic.calcIpk(prevIpk: pi, prevSks: ps, ip: ip, sks: sks).toStringAsFixed(2))
          : const EmptyState(icon: Icons.calculate_outlined, title: 'Lengkapi data', message: 'Isi IPK dan SKS sebelumnya untuk menghitung IPK baru.'),
    ]);
  }

  Widget _targetTab() {
    final cur = Logic.parseNum(_prevIpk.text);
    final done = int.tryParse(_prevSks.text.trim());
    final tgt = Logic.parseNum(_target.text);
    final next = int.tryParse(_nextSks.text.trim());
    Widget result = const EmptyState(
        icon: Icons.flag_outlined,
        title: 'Simulasi target',
        message: 'Isi IPK & SKS sebelumnya di tab IPK, lalu target dan SKS semester depan.');
    if (cur != null && done != null && tgt != null && next != null && next > 0) {
      final need = Logic.requiredIp(targetIpk: tgt, currentIpk: cur, doneSks: done, nextSks: next);
      if (need != null) {
        if (need > 4) {
          result = _result('HASIL', 'Tidak tercapai', color: AppColors.danger);
        } else if (need <= 0) {
          result = _result('HASIL', 'Sudah aman', color: AppColors.success);
        } else {
          result = _result('IP MINIMAL SEMESTER DEPAN', need.toStringAsFixed(2));
        }
      }
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Menggunakan IPK ${_prevIpk.text.isEmpty ? '-' : _prevIpk.text} dan ${_prevSks.text.isEmpty ? '-' : _prevSks.text} SKS dari tab IPK.'),
      const SizedBox(height: 12),
      _numField(_target, 'Target IPK (mis. 3,5)', decimal: true),
      _numField(_nextSks, 'SKS semester depan'),
      result,
    ]);
  }
}
