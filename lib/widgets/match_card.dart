import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'app_icons.dart';
import 'ilustracoes.dart';

/// Cartão de jogo para listas: ícone da modalidade, data e hora, local,
/// nível/formato, quem já vai e quantas vagas sobram.
class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.jogo, required this.onTap, this.escuro = false, this.rotulo});

  final Jogo jogo;
  final VoidCallback onTap;

  /// Mantido por compatibilidade; o cartão tem sempre o mesmo aspeto.
  final bool escuro;

  /// Pequena etiqueta por cima (ex.: "Sugerido para ti").
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    final distancia = jogo.distanciaKm;
    final local = [jogo.localNome, if (distancia != null) km(distancia)].join(' · ');
    final detalhes = [jogo.modalidade, jogo.nivel, jogo.formato].where((t) => t.isNotEmpty).join(' · ');
    final nomes = [for (final p in jogo.participantes) p.nome];

    final String estado;
    final Color corEstado;
    if (jogo.euParticipo) {
      estado = 'Vais jogar';
      corEstado = AppColors.primary;
    } else if (jogo.vagas == 0) {
      estado = 'Completo';
      corEstado = AppColors.muted;
    } else {
      estado = jogo.vagas == 1 ? '1 vaga' : '${jogo.vagas} vagas';
      corEstado = AppColors.primary;
    }

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (rotulo != null) ...[
                Text(rotulo!, style: AppText.body(12, weight: FontWeight.w600, color: AppColors.primary)),
                const SizedBox(height: 8),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(iconeModalidade(jogo.modalidade), size: 22, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${dataCampo(jogo.dataHora)} · ${hora(jogo.dataHora)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(16, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(local,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(14, color: AppColors.muted)),
                        const SizedBox(height: 2),
                        Text(detalhes,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(13, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (nomes.isNotEmpty) ...[
                    FaceStack(nomes: nomes.take(4).toList(), size: 26),
                    const SizedBox(width: 8),
                  ],
                  Text('${jogo.ocupados}/${jogo.capacidade}', style: AppText.body(13, color: AppColors.muted)),
                  const Spacer(),
                  if (jogo.preco > 0 && !jogo.euParticipo) ...[
                    Text(euros(jogo.preco), style: AppText.body(13, color: AppColors.muted)),
                    const SizedBox(width: 10),
                  ],
                  Text(estado, style: AppText.body(13, weight: FontWeight.w600, color: corEstado)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
