/// Avatares e cabeçalhos de modalidade, sem desenhos nem fotografias de
/// banco de imagens: iniciais sobre uma cor suave (ou a fotografia que a
/// pessoa carregou) e um bloco de cor com o ícone da modalidade.
library;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Tons suaves e próximos da paleta (fundo, texto).
const _tons = <(Color, Color)>[
  (Color(0xFFE1EFE6), Color(0xFF1F7A4D)),
  (Color(0xFFE6ECE3), Color(0xFF2C5A43)),
  (Color(0xFFEFF6D6), Color(0xFF4E6B12)),
  (Color(0xFFE4ECF4), Color(0xFF2E5B85)),
  (Color(0xFFF4E9E1), Color(0xFF8A4B2A)),
  (Color(0xFFEDE7F3), Color(0xFF5B4682)),
];

int _semente(String texto) {
  var h = 7;
  for (final c in texto.toLowerCase().codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

(Color, Color) _tom(String nome) => _tons[_semente(nome) % _tons.length];

/// Cor de fundo do avatar de uma pessoa.
Color corDaCara(String nome) => _tom(nome).$1;

String iniciais(String nome) {
  final partes = nome.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return (partes.first.substring(0, 1) + partes.last.substring(0, 1)).toUpperCase();
}

/// Avatar redondo: fotografia da pessoa, se houver, senão as iniciais.
class FaceAvatar extends StatelessWidget {
  const FaceAvatar(
    this.nome, {
    super.key,
    this.size = 48,
    this.borderWidth = 0,
    this.borderColor = AppColors.white,
    this.square = false,
    this.fotos = true,
    this.raio,
    this.fotoUrl,
  });

  final String nome;
  final String? fotoUrl;
  final double size;
  final double? raio;

  /// Mantido por compatibilidade (já não há fotografias de exemplo).
  final bool fotos;
  final double borderWidth;
  final Color borderColor;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final (fundo, tinta) = _tom(nome);
    final raio = this.raio != null
        ? BorderRadius.circular(this.raio!)
        : square
            ? BorderRadius.circular(size * 0.25)
            : BorderRadius.circular(size);
    final letras = Center(
      child: Text(
        iniciais(nome),
        style: AppText.body(size * 0.38, weight: FontWeight.w600, color: tinta, height: 1),
      ),
    );
    return Semantics(
      label: nome,
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: raio,
          border: borderWidth > 0 ? Border.all(color: borderColor, width: borderWidth) : null,
        ),
        child: ClipRRect(
          borderRadius: raio,
          child: fotoUrl == null
              ? letras
              : Image.network(
                  fotoUrl!,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => letras,
                ),
        ),
      ),
    );
  }
}

/// Fila de avatares sobrepostos ("quem vai").
class FaceStack extends StatelessWidget {
  const FaceStack({super.key, required this.nomes, this.size = 32, this.borderColor = AppColors.white});

  final List<String> nomes;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final passo = size * 0.7;
    return SizedBox(
      width: nomes.isEmpty ? 0 : size + passo * (nomes.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < nomes.length; i++)
            Positioned(
              left: i * passo,
              child: FaceAvatar(nomes[i], size: size, borderWidth: 2, borderColor: borderColor),
            ),
        ],
      ),
    );
  }
}

/// Bloco de cor com o ícone da modalidade (substitui as ilustrações de campo).
class CourtIllustration extends StatelessWidget {
  const CourtIllustration(this.modalidade, {super.key, this.opacity = 1, this.variante = 0, this.fotos = true});

  final String modalidade;
  final double opacity;
  final int variante;
  final bool fotos;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ColoredBox(
        color: AppColors.primarySoft,
        child: LayoutBuilder(
          builder: (context, c) => Center(
            child: Icon(
              iconeModalidade(modalidade),
              size: (c.biggest.shortestSide * 0.4).clamp(18, 56).toDouble(),
              color: AppColors.primary.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
    );
  }
}
