import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/animacoes.dart';
import '../widgets/app_icons.dart';
import '../widgets/convidar.dart';
import '../widgets/common.dart';
import '../widgets/ilustracoes.dart';

/// 05 Perfil do jogador. Devolve `true` ao fazer pop se o convite foi enviado.
class PlayerProfileScreen extends StatelessWidget {
  const PlayerProfileScreen({super.key, required this.jogador, required this.modalidadeId});

  final Jogador jogador;
  final int modalidadeId;

  @override
  Widget build(BuildContext context) {
    final j = jogador;
    final avaliacao = j.avaliacao;
    final linha = [
      if (avaliacao != null) avaliacao.toStringAsFixed(1).replaceAll('.', ','),
      '${j.modalidade} ${j.nivel.toLowerCase()}',
    ].join(' · ');

    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        appBar: AppBar(),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Center(child: FaceAvatar(j.nome, size: 88, fotoUrl: Api.fotoUrl(j.id, j.fotoVersao))),
                  const SizedBox(height: 12),
                  Text(j.nome, textAlign: TextAlign.center, style: AppText.display(24)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (avaliacao != null) ...[
                        const SvgIcon(AppIcon.star, size: 16, color: Color(0xFFE0A400)),
                        const SizedBox(width: 4),
                      ],
                      Flexible(child: Text(linha, style: AppText.body(14, color: AppColors.muted))),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SurfaceCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          _Stat(valor: '${j.compatibilidade}%', rotulo: 'compatível', destaque: true),
                          const VerticalDivider(width: 1),
                          _Stat(valor: j.nivel, rotulo: 'nível'),
                          const VerticalDivider(width: 1),
                          _Stat(valor: km(j.distanciaKm), rotulo: 'de distância'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Bloco(
                    titulo: 'Porque combinam',
                    child: Column(
                      children: [
                        for (final (k, c) in j.criterios.indexed) ...[
                          if (k > 0) const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(child: Text(c.nome, style: AppText.body(14))),
                              Text('${c.pontos}/${c.maximo}', style: AppText.body(13, color: AppColors.muted)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          BarraAnimada(valor: c.maximo == 0 ? 0 : c.pontos / c.maximo),
                        ],
                        if (j.criterios.isEmpty)
                          Text('Sem detalhes de compatibilidade.', style: AppText.body(14, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Bloco(
                    titulo: 'Disponibilidade',
                    child: Row(
                      children: [
                        SvgIcon(AppIcon.clock, size: 20, color: j.disponivelHoje != null ? AppColors.primary : AppColors.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            j.disponivelHoje != null
                                ? 'Livre hoje, ${j.disponivelHoje}'
                                : 'Hoje não está livre. Envia um convite e combinem outro dia.',
                            style: AppText.body(14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (j.objetivo.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Bloco(
                      titulo: 'Objetivo',
                      child: Text(j.objetivo, style: AppText.body(14, height: 1.4)),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: InviteButton(
                jogador: j,
                modalidadeId: modalidadeId,
                grande: true,
                rotulo: 'Convidar para ${j.modalidade.toLowerCase()}',
                onEnviado: () => Future.delayed(const Duration(milliseconds: 900), () {
                  if (context.mounted) Navigator.of(context).pop(true);
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.valor, required this.rotulo, this.destaque = false});

  final String valor;
  final String rotulo;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(valor,
                  maxLines: 1,
                  style: AppText.body(17, weight: FontWeight.w600, color: destaque ? AppColors.primary : AppColors.ink)),
            ),
          ),
          const SizedBox(height: 2),
          Text(rotulo, style: AppText.body(12, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _Bloco extends StatelessWidget {
  const _Bloco({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: AppText.body(15, weight: FontWeight.w600)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
