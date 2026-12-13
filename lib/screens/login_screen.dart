import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animacoes.dart';
import '../widgets/app_icons.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/logo.dart';
import 'home_shell.dart';
import 'register_screen.dart';

/// 01 Login — topo verde com a marca e formulário simples por baixo.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _aEntrar = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    FocusScope.of(context).unfocus();
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      showToast(context, 'Preenche o email e a palavra-passe.');
      return;
    }

    setState(() => _aEntrar = true);
    try {
      await Api.login(_email.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } on ApiException catch (erro) {
      if (mounted) showToast(context, erro.message);
    } catch (erro) {
      if (mounted) showToast(context, 'Não foi possível entrar: $erro');
    } finally {
      if (mounted) setState(() => _aEntrar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion(
      value: AppTheme.lightStatusIcons,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Topo verde com a marca.
              Container(
                color: AppColors.forest,
                padding: EdgeInsets.fromLTRB(24, topo + 56, 24, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const LogoMark(size: 44),
                            const SizedBox(width: 12),
                            Text(
                              'WhoPlay',
                              style: AppText.display(28, color: AppColors.white).copyWith(fontSize: 36),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Encontra pessoas. Marca o jogo. Vai jogar.',
                          style: AppText.body(16, color: AppColors.white, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 468),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24, 32, 24, 24 + MediaQuery.paddingOf(context).bottom),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Entrar', style: AppText.display(26)),
                          const SizedBox(height: 6),
                          Text('Encontra pessoas para jogar perto de ti.',
                              style: AppText.body(15, color: AppColors.muted)),
                          const SizedBox(height: 28),
                          const FieldLabel('Email'),
                          const SizedBox(height: 6),
                          IconTextField(
                            controller: _email,
                            hint: 'nome@exemplo.com',
                            icon: AppIcon.mail,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                          ),
                          const SizedBox(height: 16),
                          const FieldLabel('Palavra-passe'),
                          const SizedBox(height: 6),
                          IconTextField(
                            controller: _password,
                            hint: 'A tua palavra-passe',
                            icon: AppIcon.lock,
                            password: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _entrar(),
                            autofillHints: const [AutofillHints.password],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => showToast(context, 'Recuperação de palavra-passe em breve.'),
                              child: const Text('Esqueceste-te da palavra-passe?'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          CtaButton(
                            label: 'Entrar',
                            aCarregar: _aEntrar,
                            onPressed: _entrar,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Ainda não tens conta?', style: AppText.body(14, color: AppColors.muted)),
                              TextButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                                ),
                                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                                child: const Text('Criar conta'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
