import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'app_icons.dart';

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
                    _ImagemLocal(jogo: j),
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

class _ImagemLocal extends StatelessWidget {
  const _ImagemLocal({required this.jogo});

  final Jogo jogo;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/campo_${_slug(jogo.modalidade)}.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _semFoto(),
    );
  }

  Widget _semFoto() {
    final fotos = _fotosCampo[_slug(jogo.modalidade)] ?? _fotosCampo['geral']!;
    final id = fotos[jogo.id.abs() % fotos.length];
    return Image.network(
      'https://images.unsplash.com/photo-$id?w=600&q=70&auto=format&fit=crop',
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progresso) => progresso == null ? child : _bloco(),
      errorBuilder: (_, __, ___) => _bloco(),
    );
  }

  Widget _bloco() => Container(
        color: AppColors.primarySoft,
        alignment: Alignment.center,
        child: Icon(iconeModalidade(jogo.modalidade), size: 40, color: AppColors.primary),
      );

  /// Fotos de campos por modalidade (ids de images.unsplash.com).
  static const _fotosCampo = {
    'padel': ['1770230901556-4e1c0bacfb09', '1767128890609-227bdfdb7f5c', '1657704358775-ed705c7388d2'],
    'tenis': ['1761404984667-16d6c9158c59', '1499510318569-1a3d67dc3976', '1620742820748-87c09249a72a'],
    'futebol': ['1556056504-5c7696c4c28d', '1522778119026-d647f0596c20', '1517747614396-d21a78b850e8'],
    'basquetebol': ['1763893296686-208b12fed9b8'],
    'geral': ['1499510318569-1a3d67dc3976', '1556056504-5c7696c4c28d', '1761404984667-16d6c9158c59'],
  };

  static String _slug(String nome) {
    const acentos = {'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c'};
    final minusculas = nome.toLowerCase().trim();
    final buffer = StringBuffer();
    for (final c in minusculas.split('')) {
      buffer.write(acentos[c] ?? (RegExp(r'[a-z0-9]').hasMatch(c) ? c : '_'));
    }
    return buffer.toString();
  }
}
