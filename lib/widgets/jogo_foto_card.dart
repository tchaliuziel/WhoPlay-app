import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'foto_campo.dart';

/// Card de jogo com imagem do local em cima.
///
/// A imagem é uma foto ilustrativa de um campo da modalidade:
///   1. `assets/images/campo_<modalidade>.jpg`, se existir (ex.: campo_padel.jpg);
///   2. senão, uma foto de campo (Unsplash) escolhida pelo id do jogo;
///   3. sem internet, um bloco verde com o ícone da modalidade.
class JogoFotoCard extends StatelessWidget {
  const JogoFotoCard({super.key, required this.jogo, required this.onTap, this.largura = 248});

  final Jogo jogo;
  final VoidCallback onTap;
  final double largura;

  @override
  Widget build(BuildContext context) {
    final j = jogo;
    final distancia = j.distanciaKm;
    final estado = j.euParticipo
        ? 'Vais jogar'
        : j.vagas <= 0
            ? 'Completo'
            : j.vagas == 1
                ? '1 vaga'
                : '${j.vagas} vagas';

    return SizedBox(
      width: largura,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 128,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FotoCampo(modalidade: j.modalidade, semente: j.id),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _Etiqueta('${diaCurto(j.dataHora)} · ${hora(j.dataHora)}'),
                    ),
                    if (distancia != null)
                      Positioned(right: 10, top: 10, child: _Etiqueta(km(distancia))),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      j.localNome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(15, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${j.modalidade} · ${j.nivel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          j.preco > 0 ? euros(j.preco) : 'Grátis',
                          style: AppText.body(13, weight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text(
                          estado,
                          style: AppText.body(
                            13,
                            weight: FontWeight.w600,
                            color: j.vagas <= 0 && !j.euParticipo ? AppColors.muted : AppColors.primary,
                          ),
                        ),
                      ],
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

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(texto, style: AppText.body(12, weight: FontWeight.w600)),
      );
}
