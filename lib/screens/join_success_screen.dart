import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/app_icons.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';

/// 07 Sucesso — depois de entrar num jogo: confirmação, resumo e QR de check-in.
class JoinSuccessScreen extends StatefulWidget {
  const JoinSuccessScreen({super.key, required this.jogo, required this.codigo});

  final Jogo jogo;
  final String codigo;

  @override
  State<JoinSuccessScreen> createState() => _JoinSuccessScreenState();
}

class _JoinSuccessScreenState extends State<JoinSuccessScreen> {
  bool _lembrete = true;

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo;
    final organizador = jogo.participantes.where((p) => p.organizador).firstOrNull?.nome.split(' ').first ??
        (jogo.organizador.isNotEmpty ? jogo.organizador.split(' ').first : 'O organizador');

    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.85, end: 1),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (_, s, child) => Transform.scale(scale: s, child: child),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, size: 34, color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Estás inscrito', textAlign: TextAlign.center, style: AppText.display(24)),
                      const SizedBox(height: 6),
                      Text(
                        '$organizador já foi avisado. Até ${diaHora(jogo.dataHora)}.',
                        textAlign: TextAlign.center,
                        style: AppText.body(15, color: AppColors.muted),
                      ),
                      const SizedBox(height: 28),
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${jogo.modalidade} · ${jogo.formato}',
                                      style: AppText.body(13, color: AppColors.muted)),
                                  const SizedBox(height: 4),
                                  Text('${dataCampo(jogo.dataHora)} · ${hora(jogo.dataHora)}',
                                      style: AppText.body(17, weight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(jogo.localNome, style: AppText.body(14, color: AppColors.muted)),
                                ],
                              ),
                            ),
                            const Divider(),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  QrImageView(data: widget.codigo, size: 96, padding: EdgeInsets.zero),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      'Mostra este código ao organizador quando chegares para fazer o check-in.',
                                      style: AppText.body(14, height: 1.4, color: AppColors.muted),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SurfaceCard(
                        child: SwitchListTile(
                          value: _lembrete,
                          onChanged: (v) => setState(() => _lembrete = v),
                          secondary: const SvgIcon(AppIcon.bell, color: AppColors.muted),
                          title: Text('Lembrete 1 hora antes', style: AppText.body(15, weight: FontWeight.w500)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  children: [
                    CtaButton(label: 'Ver o jogo', onPressed: () => Navigator.of(context).pop()),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        child: const Text('Voltar ao início'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
