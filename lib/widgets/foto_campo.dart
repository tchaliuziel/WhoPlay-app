import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icons.dart';

/// Foto ilustrativa de um campo da modalidade:
///   1. `assets/images/campo_<modalidade>.jpg`, se existir (ex.: campo_padel.jpg);
///   2. senão, uma foto de campo (Unsplash) escolhida pela [semente];
///   3. sem internet, um bloco verde com o ícone da modalidade.
class FotoCampo extends StatelessWidget {
  const FotoCampo({super.key, required this.modalidade, this.semente = 0, this.tamanhoIcone = 40});

  final String modalidade;
  final int semente;
  final double tamanhoIcone;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/campo_${_slug(modalidade)}.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _semFoto(),
    );
  }

  Widget _semFoto() {
    final fotos = _fotosCampo[_slug(modalidade)] ?? _fotosCampo['geral']!;
    final id = fotos[semente.abs() % fotos.length];
    return Image.network(
      'https://images.unsplash.com/photo-$id?w=800&q=70&auto=format&fit=crop',
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progresso) => progresso == null ? child : _bloco(),
      errorBuilder: (_, __, ___) => _bloco(),
    );
  }

  Widget _bloco() => Container(
        color: AppColors.primarySoft,
        alignment: Alignment.center,
        child: Icon(iconeModalidade(modalidade), size: tamanhoIcone, color: AppColors.primary),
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
    final buffer = StringBuffer();
    for (final c in nome.toLowerCase().trim().split('')) {
      buffer.write(acentos[c] ?? (RegExp(r'[a-z0-9]').hasMatch(c) ? c : '_'));
    }
    return buffer.toString();
  }
}
