import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../utils/logic.dart';
import 'home_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nim = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _nim, _email, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AppProvider>().register(
        name: _name.text, nim: _nim.text, email: _email.text, password: _pass.text);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const HomeShell()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Akun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (v) => Logic.validateRequired(v, 'Nama'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nim,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'NIM'),
                validator: (v) {
                  final r = Logic.validateRequired(v, 'NIM');
                  if (r != null) return r;
                  return RegExp(r'^\d+$').hasMatch(v!.trim()) ? null : 'NIM harus berupa angka';
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: Logic.validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: Logic.validatePassword,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass2,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Ulangi password'),
                validator: (v) => v == _pass.text ? null : 'Password tidak sama',
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _submit, child: const Text('Daftar')),
            ],
          ),
        ),
      ),
    );
  }
}
