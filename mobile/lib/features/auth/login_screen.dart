import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/labels.dart';
import '../../core/session.dart';
import '../../design_system/brand.dart';
import '../../design_system/tokens.dart';
import '../../design_system/widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).login(_username.text, _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = ref.watch(sessionProvider).expired;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!wide) const Center(child: Padding(padding: EdgeInsets.only(bottom: AppSpace.s6), child: _BrandBadge())),
                  Text('Entrar', style: Theme.of(context).textTheme.headlineSmall),
                  const Text('Use suas credenciais para acessar o painel.', style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: AppSpace.s4),
                  if (_error != null || expired)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s4),
                      child: Notice(
                        tone: _error != null ? Tone.danger : Tone.info,
                        child: Text(_error ?? 'Sua sessão expirou. Entre novamente.'),
                      ),
                    ),
                  AppTextField(
                    label: 'Usuário',
                    required: true,
                    controller: _username,
                    autofocus: true,
                    autofillHints: const [AutofillHints.username],
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Informe o usuário' : null,
                  ),
                  const SizedBox(height: AppSpace.s4),
                  AppTextField(
                    label: 'Senha',
                    required: true,
                    controller: _password,
                    obscure: true,
                    autofillHints: const [AutofillHints.password],
                    validator: (v) => (v ?? '').isEmpty ? 'Informe a senha' : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpace.s5),
                  BusyButton(label: 'Entrar', icon: Icons.login, busy: _busy, onPressed: _submit),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: wide ? Row(children: [const Expanded(child: _BrandPanel()), Expanded(child: form)]) : SafeArea(child: form),
    );
  }
}

class _BrandBadge extends StatelessWidget {
  const _BrandBadge();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s3),
        decoration: BoxDecoration(color: AppColors.nav, borderRadius: BorderRadius.circular(AppRadius.lg)),
        child: const PrologLogo(size: 32),
      );
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.blue700, AppColors.blue900]),
        ),
        padding: const EdgeInsets.all(AppSpace.s8),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PrologLogo(size: 32),
            Spacer(),
            Align(alignment: Alignment.centerRight, child: ChevronPattern(size: 220)),
            Spacer(),
            Text('GESTÃO DE FROTA', style: TextStyle(color: AppColors.cyan500, letterSpacing: 1.2, fontSize: 12)),
            SizedBox(height: AppSpace.s2),
            Text(
              'Veículos, pneus e\nordens de serviço em\num só lugar.',
              style: TextStyle(fontFamily: headingFont, fontSize: 32, color: AppColors.white, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
}
