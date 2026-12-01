import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../widgets/common.dart';
import 'ipk_screen.dart';
import 'login_screen.dart';
import 'pomodoro_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final p = context.read<AppProvider>();
    final name = TextEditingController(text: p.user?.name);
    final nim = TextEditingController(text: p.user?.nim);
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Edit profil'),
        content: Form(
          key: key,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nama'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: nim,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'NIM'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'NIM wajib diisi' : null,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(c, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (ok == true) await p.updateProfile(name.text, nim.text);
    name.dispose();
    nim.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final u = p.user;
    final sec = Theme.of(context).colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
          child: Row(children: [
            CircleAvatar(
              radius: 28,
              child: Text((u?.name.isNotEmpty ?? false) ? u!.name[0].toUpperCase() : '?',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u?.name ?? '-', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text('NIM ${u?.nim ?? '-'}', style: TextStyle(color: sec)),
                Text(u?.email ?? '-', style: TextStyle(color: sec, fontSize: 13)),
              ]),
            ),
            IconButton(tooltip: 'Edit profil', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context)),
          ]),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            SwitchListTile(
              title: const Text('Mode gelap'),
              secondary: const Icon(Icons.dark_mode_outlined),
              value: p.darkMode,
              onChanged: p.setDarkMode,
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Fokus Belajar (Pomodoro)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PomodoroScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('Kalkulator IP / IPK'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IpkScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Tentang KampusKu'),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'KampusKu',
                applicationVersion: '1.0.0',
                children: const [
                  Text('Satu aplikasi untuk semua deadline, tugas, dan kelompokmu. Data disimpan di perangkat (offline-first).'),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            if (await confirmDialog(context, 'Keluar?', 'Anda perlu login lagi untuk masuk.', ok: 'Keluar')) {
              await p.logout();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                  context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ]),
    );
  }
}
