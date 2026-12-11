import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'app_icons.dart';
import 'foto_campo.dart';

/// Etiqueta verde/vermelha com o estado do campo ("Aberto · fecha às 23:00").
class EstadoCampo extends StatelessWidget {
  const EstadoCampo({super.key, required this.aberto, required this.texto, this.sobreFoto = false});

  final bool aberto;
  final String texto;

  /// Sobre uma foto usa fundo branco para se ler bem.
  final bool sobreFoto;

  @override
  Widget build(BuildContext context) {
    final cor = aberto ? AppColors.primary : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: sobreFoto ? AppColors.white : cor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: cor, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(texto, style: AppText.body(12, weight: FontWeight.w600, color: cor)),
        ],
      ),
    );
  }
}

/// Cartão de um campo na lista: foto, estado, nome, morada, desportos e preço.
class CampoCard extends StatelessWidget {
  const CampoCard({super.key, required this.campo, required this.onTap, this.onMarcar});

  final Campo campo;
  final VoidCallback onTap;
  final VoidCallback? onMarcar;

  @override
  Widget build(BuildContext context) {
    final c = campo;
    final distancia = c.distanciaKm;
    return Material(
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
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FotoCampo(modalidade: c.modalidadePrincipal, semente: c.id),
                  Positioned(left: 10, top: 10, child: EstadoCampo(aberto: c.abertoAgora, texto: c.estado, sobreFoto: true)),
                  if (c.recomendado)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(6)),
                        child: Text('Recomendado', style: AppText.body(12, weight: FontWeight.w600, color: AppColors.forest)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.nome,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(16, weight: FontWeight.w600)),
                      ),
                      if (c.avaliacao != null) ...[
                        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFE0A100)),
                        const SizedBox(width: 2),
                        Text(c.avaliacao!.toStringAsFixed(1).replaceAll('.', ','),
                            style: AppText.body(13, weight: FontWeight.w600)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [c.localidade, if (distancia != null) km(distancia), c.tipo].where((t) => t.isNotEmpty).join(' · '),
                    style: AppText.body(13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final m in c.modalidades)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(6)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(iconeModalidade(m.nome), size: 14, color: AppColors.ink),
                                    const SizedBox(width: 4),
                                    Text(m.nome, style: AppText.body(12, weight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        c.precoHora > 0 ? '${euros(c.precoHora)}/h' : 'Grátis',
                        style: AppText.body(14, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                  if (onMarcar != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (c.jogosMarcados > 0)
                          Expanded(
                            child: Text(
                              c.jogosMarcados == 1 ? '1 jogo marcado' : '${c.jogosMarcados} jogos marcados',
                              style: AppText.body(13, weight: FontWeight.w500, color: AppColors.primary),
                            ),
                          )
                        else
                          const Spacer(),
                        FilledButton.icon(
                          onPressed: onMarcar,
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14)),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Marcar jogo'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
