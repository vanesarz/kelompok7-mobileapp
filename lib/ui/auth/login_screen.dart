import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:campus_report/app/theme.dart';
import 'package:campus_report/data/services/campus_api.dart';
import 'package:campus_report/state/auth_store.dart';
import 'package:campus_report/ui/widgets/brand.dart';
import 'package:campus_report/ui/widgets/campus_art.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 820) {
              return const Row(
                children: [
                  Expanded(flex: 11, child: _CampusCover(wide: true)),
                  Expanded(
                    flex: 10,
                    child: SingleChildScrollView(
                      child: SafeArea(child: _LoginPanel()),
                    ),
                  ),
                ],
              );
            }
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  SizedBox(
                    height: (constraints.maxHeight * .31)
                        .clamp(162.0, 310.0)
                        .roundToDouble(),
                    child: const _CampusCover(wide: false),
                  ),
                  const SafeArea(top: false, child: _LoginPanel()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CampusCover extends StatelessWidget {
  const _CampusCover({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const CampusArt(alignment: Alignment(.78, .52)),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xF20D2E6B), Color(0x8018387C), Color(0x00174296)],
              stops: [0, .36, .75],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: EdgeInsets.all(wide ? 40 : 22),
            child: const Align(
              alignment: Alignment.topLeft,
              child: Brand(light: true),
            ),
          ),
        ),
        if (!wide)
          const Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 22,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LoginPanel extends StatefulWidget {
  const _LoginPanel();
  @override
  State<_LoginPanel> createState() => _LoginPanelState();
}

class _LoginPanelState extends State<_LoginPanel> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _fill(String role) {
    _email.text = '${role.toLowerCase()}@demo.campus';
    _password.text = 'campus123';
    _form.currentState?.validate();
    setState(() => _error = null);
  }

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthStore>().signIn(_email.text, _password.text);
    } on CampusException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = _error ?? context.watch<AuthStore>().notice;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Selamat datang',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.9,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Masuk untuk melaporkan dan memantau perbaikan fasilitas kampus.',
                  style: TextStyle(color: muted, fontSize: 15, height: 1.45),
                ),
                const SizedBox(height: 26),
                TextFormField(
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email kampus',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (value) =>
                      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Masukkan alamat email yang valid.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _hidden,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _signIn(),
                  decoration: InputDecoration(
                    labelText: 'Kata sandi',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _hidden
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Isi kata sandi.' : null,
                ),
                if (notice != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      notice,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Masuk Sekarang'),
                ),
                if (CampusApi.showDemoAccounts) ...[
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(child: Divider()),
                      Flexible(
                        flex: 4,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            'Isi dengan akun demo',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final (role, icon) in [
                        ('Mahasiswa', Icons.school_outlined),
                        ('Petugas', Icons.badge_outlined),
                      ])
                        OutlinedButton.icon(
                          onPressed: _busy ? null : () => _fill(role),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: Icon(icon, size: 19),
                          label: Text(role),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
