import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'animacoes.dart';
import 'ilustracoes.dart';

/// Formatos de equipa de cada desporto: (nome, nº total de jogadores).
List<(String, int)> formatosEquipa(String modalidade) {
  final m = modalidade.toLowerCase();
  if (m.contains('fut')) return const [('5 x 5', 10), ('7 x 7', 14), ('11 x 11', 22)];
  if (m.contains('tén') || m.contains('ten')) return const [('Singulares', 2), ('Pares', 4)];
  if (m.contains('padel')) return const [('Pares', 4)];
  if (m.contains('basq')) return const [('3 x 3', 6), ('5 x 5', 10)];
  if (m.contains('vol')) return const [('4 x 4', 8), ('6 x 6', 12)];
  return const [('Grupo de 4', 4), ('Grupo de 8', 8)];
}

/// "5 x 5" para um jogo de futebol de 10, etc.
String nomeFormato(String modalidade, int capacidade) {
  for (final (nome, total) in formatosEquipa(modalidade)) {
    if (total == capacidade) return nome;
  }
  final porEquipa = (capacidade / 2).ceil();
  return '$porEquipa x $porEquipa';
}

enum _Desporto { futebol, padel, tenis, basquetebol, voleibol, outro }

_Desporto _desporto(String modalidade) {
  final m = modalidade.toLowerCase();
  if (m.contains('fut')) return _Desporto.futebol;
  if (m.contains('padel')) return _Desporto.padel;
  if (m.contains('tén') || m.contains('ten')) return _Desporto.tenis;
  if (m.contains('basq')) return _Desporto.basquetebol;
  if (m.contains('vol')) return _Desporto.voleibol;
  return _Desporto.outro;
}

/// Posições (0–1) de uma equipa na metade de baixo do campo, da baliza
/// para o meio. A equipa de cima é o espelho.
List<Offset> _formacao(int n, _Desporto d) {
  switch (n) {
    case 1:
      return const [Offset(0.5, 0.82)];
    case 2:
      return d == _Desporto.padel || d == _Desporto.tenis
          ? const [Offset(0.28, 0.8), Offset(0.72, 0.68)]
          : const [Offset(0.3, 0.78), Offset(0.7, 0.66)];
    case 3:
      return const [Offset(0.5, 0.88), Offset(0.24, 0.68), Offset(0.76, 0.68)];
    case 4:
      return const [Offset(0.28, 0.86), Offset(0.72, 0.86), Offset(0.28, 0.66), Offset(0.72, 0.66)];
    case 5:
      return d == _Desporto.basquetebol
          ? const [Offset(0.5, 0.9), Offset(0.2, 0.8), Offset(0.8, 0.8), Offset(0.3, 0.64), Offset(0.7, 0.64)]
          : const [Offset(0.5, 0.9), Offset(0.27, 0.77), Offset(0.73, 0.77), Offset(0.27, 0.61), Offset(0.73, 0.61)];
    case 6:
      return const [
        Offset(0.2, 0.87), Offset(0.5, 0.87), Offset(0.8, 0.87), //
        Offset(0.2, 0.66), Offset(0.5, 0.66), Offset(0.8, 0.66),
      ];
    case 7:
      return const [
        Offset(0.5, 0.92), //
        Offset(0.18, 0.84), Offset(0.5, 0.85), Offset(0.82, 0.84),
        Offset(0.32, 0.71), Offset(0.68, 0.71),
        Offset(0.5, 0.59),
      ];
    case 11:
      return const [
        Offset(0.5, 0.93), // 4-3-3
        Offset(0.13, 0.865), Offset(0.37, 0.88), Offset(0.63, 0.88), Offset(0.87, 0.865),
        Offset(0.25, 0.76), Offset(0.5, 0.775), Offset(0.75, 0.76),
        Offset(0.17, 0.635), Offset(0.5, 0.61), Offset(0.83, 0.635),
      ];
  }
  // Genérico: filas de 3 a partir do fundo.
  final pos = <Offset>[];
  final filas = (n / 3).ceil();
  for (var i = 0; i < n; i++) {
    final fila = i ~/ 3;
    final naFila = math.min(3, n - fila * 3);
    final col = i % 3;
    pos.add(Offset((col + 1) / (naFila + 1), 0.9 - (filas == 1 ? 0 : fila * 0.32 / (filas - 1))));
  }
  return pos;
}

enum _TipoLugar { pessoa, convidado, livre }

class _Lugar {
  const _Lugar(this.tipo, this.posicao, [this.pessoa]);
  final _TipoLugar tipo;
  final Offset posicao;
  final Participante? pessoa;
}

/// O jogo visto "de cima": o campo do desporto com os jogadores nas
/// posições, duas equipas, os convidados e os lugares livres.
class Alinhacao extends StatelessWidget {
  const Alinhacao({super.key, required this.jogo, this.onLivre});

  final Jogo jogo;

  /// Toque num lugar livre (entrar no jogo). Null = só mostra.
  final VoidCallback? onLivre;

  @override
  Widget build(BuildContext context) {
    final d = _desporto(jogo.modalidade);
    final porEquipa = (jogo.capacidade / 2).ceil();
    final formacao = _formacao(porEquipa, d);

    // Organizador primeiro, depois os outros; equipas alternadas (A, B, A…).
    final pessoas = [...jogo.participantes]..sort((a, b) => (b.organizador ? 1 : 0) - (a.organizador ? 1 : 0));
    final externos = math.max(0, jogo.ocupados - jogo.participantes.length);
    final ordem = <(_TipoLugar, Participante?)>[
      for (final p in pessoas) (_TipoLugar.pessoa, p),
      for (var k = 0; k < externos; k++) (_TipoLugar.convidado, null),
    ];
    // Ordem de preenchimento: do meio-campo para a baliza (o organizador fica avançado).
    final ordemSlots = List.generate(porEquipa, (i) => i)..sort((a, b) => formacao[a].dy.compareTo(formacao[b].dy));

    final lugares = <_Lugar>[];
    for (var i = 0; i < jogo.capacidade; i++) {
      final equipaB = i.isOdd;
      final slot = ordemSlots[(i ~/ 2) % porEquipa];
      final base = formacao[slot];
      final pos = equipaB ? Offset(1 - base.dx, 1 - base.dy) : base;
      final (tipo, pessoa) = i < ordem.length ? ordem[i] : (_TipoLugar.livre, null);
      lugares.add(_Lugar(tipo, pos, pessoa));
    }

    final proporcao = switch (d) {
      _Desporto.futebol => porEquipa >= 11 ? 0.66 : 0.72,
      _Desporto.tenis => 0.62,
      _Desporto.padel => 0.64,
      _ => 0.68,
    };
    final marcador = porEquipa >= 11 ? 30.0 : (porEquipa >= 7 ? 34.0 : 42.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: proporcao,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _CampoPainter(d))),
                const Positioned(left: 12, top: 10, child: _EtiquetaEquipa('Equipa B')),
                const Positioned(left: 12, bottom: 10, child: _EtiquetaEquipa('Equipa A')),
                for (var i = 0; i < lugares.length; i++)
                  Positioned(
                    left: lugares[i].posicao.dx * w - 40,
                    top: lugares[i].posicao.dy * h - marcador / 2,
                    width: 80,
                    child: Entrada(
                      atraso: Duration(milliseconds: 60 + 35 * i),
                      deslocamento: 10,
                      duracao: const Duration(milliseconds: 320),
                      child: _Marcador(
                        lugar: lugares[i],
                        tamanho: marcador,
                        onTap: lugares[i].tipo == _TipoLugar.livre ? onLivre : null,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EtiquetaEquipa extends StatelessWidget {
  const _EtiquetaEquipa(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: AppText.body(11, weight: FontWeight.w600, color: AppColors.white)),
    );
  }
}

class _Marcador extends StatelessWidget {
  const _Marcador({required this.lugar, required this.tamanho, this.onTap});

  final _Lugar lugar;
  final double tamanho;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = lugar.pessoa;
    final souEu = p != null && p.id == Api.utilizadorId;
    Widget circulo;
    final String nome;
    switch (lugar.tipo) {
      case _TipoLugar.pessoa:
        circulo = Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: souEu ? AppColors.lime : AppColors.white, width: souEu ? 3 : 2),
            boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: FaceAvatar(p!.nome, size: tamanho - 4, fotoUrl: souEu ? Api.minhaFoto : null),
        );
        if (p.validado && !p.organizador) {
          // Visto verde: presença confirmada pelo QR Code.
          circulo = Stack(
            clipBehavior: Clip.none,
            children: [
              circulo,
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                  child: Icon(Icons.check_circle_rounded, size: tamanho * 0.4, color: AppColors.primary),
                ),
              ),
            ],
          );
        }
        nome = souEu ? 'Tu' : p.nome.split(' ').first;
      case _TipoLugar.convidado:
        circulo = Container(
          width: tamanho,
          height: tamanho,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.chip,
            border: Border.all(color: AppColors.white, width: 2),
          ),
          child: Icon(Icons.person_rounded, size: tamanho * 0.55, color: AppColors.muted),
        );
        nome = 'Convidado';
      case _TipoLugar.livre:
        circulo = Container(
          width: tamanho,
          height: tamanho,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x33FFFFFF),
            border: Border.all(color: const Color(0xCCFFFFFF), width: 1.5),
          ),
          child: Icon(Icons.add_rounded, size: tamanho * 0.55, color: AppColors.white),
        );
        nome = 'Livre';
    }

    final conteudo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        circulo,
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
          decoration: BoxDecoration(
            color: souEu ? AppColors.lime : (lugar.tipo == _TipoLugar.livre ? const Color(0x55000000) : const Color(0xCC0E1A14)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            nome,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(10.5, weight: FontWeight.w600, color: souEu ? AppColors.night : AppColors.white),
          ),
        ),
      ],
    );

    return Semantics(
      button: onTap != null,
      label: lugar.tipo == _TipoLugar.livre ? 'Lugar livre' : nome,
      child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: conteudo),
    );
  }
}

/// Desenha o campo de cada desporto, visto de cima, na vertical.
class _CampoPainter extends CustomPainter {
  const _CampoPainter(this.d);
  final _Desporto d;

  @override
  void paint(Canvas canvas, Size s) {
    switch (d) {
      case _Desporto.futebol:
        _futebol(canvas, s);
      case _Desporto.padel:
        _padel(canvas, s);
      case _Desporto.tenis:
        _tenis(canvas, s);
      case _Desporto.basquetebol:
        _basquetebol(canvas, s);
      case _Desporto.voleibol:
        _voleibol(canvas, s);
      case _Desporto.outro:
        _relva(canvas, s);
        _linhas(canvas, Rect.fromLTRB(16, 16, s.width - 16, s.height - 16), meio: true);
    }
  }

  Paint _linha([double largura = 2, Color cor = const Color(0xE6FFFFFF)]) => Paint()
    ..color = cor
    ..style = PaintingStyle.stroke
    ..strokeWidth = largura;

  void _relva(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF2E8B4E));
    final faixa = Paint()..color = const Color(0xFF34985A);
    const n = 12;
    for (var i = 0; i < n; i += 2) {
      c.drawRect(Rect.fromLTWH(0, s.height * i / n, s.width, s.height / n), faixa);
    }
  }

  void _linhas(Canvas c, Rect r, {bool meio = false}) {
    c.drawRect(r, _linha());
    if (meio) c.drawLine(Offset(r.left, r.center.dy), Offset(r.right, r.center.dy), _linha());
  }

  void _futebol(Canvas c, Size s) {
    _relva(c, s);
    final r = Rect.fromLTRB(14, 14, s.width - 14, s.height - 14);
    _linhas(c, r, meio: true);
    final w = r.width;
    c.drawCircle(r.center, w * 0.16, _linha());
    c.drawCircle(r.center, 3, Paint()..color = AppColors.white);
    for (final cima in [true, false]) {
      final y = cima ? r.top : r.bottom;
      final dir = cima ? 1.0 : -1.0;
      // Grande área, pequena área, marca e meia-lua.
      final ga = Rect.fromPoints(Offset(r.center.dx - w * 0.3, y), Offset(r.center.dx + w * 0.3, y + dir * r.height * 0.15));
      final pa = Rect.fromPoints(Offset(r.center.dx - w * 0.13, y), Offset(r.center.dx + w * 0.13, y + dir * r.height * 0.055));
      c.drawRect(ga, _linha());
      c.drawRect(pa, _linha());
      final marca = Offset(r.center.dx, y + dir * r.height * 0.105);
      c.drawCircle(marca, 2.5, Paint()..color = AppColors.white);
      final arco = Rect.fromCircle(center: marca, radius: w * 0.13);
      c.save();
      c.clipRect(cima ? Rect.fromLTRB(0, ga.bottom, s.width, s.height) : Rect.fromLTRB(0, 0, s.width, ga.top));
      c.drawArc(arco, 0, math.pi * 2, false, _linha());
      c.restore();
      // Baliza.
      final baliza = Rect.fromPoints(Offset(r.center.dx - w * 0.08, y), Offset(r.center.dx + w * 0.08, y - dir * 8));
      c.drawRect(baliza, Paint()..color = const Color(0x55FFFFFF));
      c.drawRect(baliza, _linha(2));
    }
  }

  void _padel(Canvas c, Size s) {
    // Fundo escuro (paredes de vidro) e o campo azul.
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF16324F));
    final r = Rect.fromLTRB(18, 18, s.width - 18, s.height - 18);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = const Color(0xFF2D6FB3));
    // Vidros nos fundos e laterais junto ao fundo.
    final vidro = Paint()
      ..color = const Color(0x99BFE3FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    for (final cima in [true, false]) {
      final y = cima ? r.top - 4 : r.bottom + 4;
      final y2 = cima ? r.top + r.height * 0.2 : r.bottom - r.height * 0.2;
      c.drawPath(
        Path()
          ..moveTo(r.left - 4, y2)
          ..lineTo(r.left - 4, y)
          ..lineTo(r.right + 4, y)
          ..lineTo(r.right + 4, y2),
        vidro,
      );
    }
    // Rede lateral (metal) no meio.
    final rede = _linha(1.5, const Color(0x88FFFFFF));
    c.drawLine(Offset(r.left - 4, r.top + r.height * 0.2), Offset(r.left - 4, r.bottom - r.height * 0.2), rede);
    c.drawLine(Offset(r.right + 4, r.top + r.height * 0.2), Offset(r.right + 4, r.bottom - r.height * 0.2), rede);
    // Linhas de serviço a 6,95 m da rede (campo de 20 m).
    final servico = r.height * 0.3475;
    final l = _linha(2);
    c.drawLine(Offset(r.left, r.center.dy - servico), Offset(r.right, r.center.dy - servico), l);
    c.drawLine(Offset(r.left, r.center.dy + servico), Offset(r.right, r.center.dy + servico), l);
    c.drawLine(Offset(r.center.dx, r.center.dy - servico), Offset(r.center.dx, r.center.dy + servico), l);
    _rede(c, r);
  }

  void _tenis(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF3E8E5E));
    final r = Rect.fromLTRB(s.width * 0.1, s.height * 0.07, s.width * 0.9, s.height * 0.93);
    c.drawRect(r, Paint()..color = const Color(0xFF2F68A8));
    final l = _linha(2);
    c.drawRect(r, l);
    // Corredores de pares (1,37 m em 10,97 m).
    final corredor = r.width * 0.125;
    c.drawLine(Offset(r.left + corredor, r.top), Offset(r.left + corredor, r.bottom), l);
    c.drawLine(Offset(r.right - corredor, r.top), Offset(r.right - corredor, r.bottom), l);
    // Linhas de serviço a 6,40 m da rede (meio campo de 11,885 m).
    final servico = r.height / 2 * 0.5385;
    c.drawLine(Offset(r.left + corredor, r.center.dy - servico), Offset(r.right - corredor, r.center.dy - servico), l);
    c.drawLine(Offset(r.left + corredor, r.center.dy + servico), Offset(r.right - corredor, r.center.dy + servico), l);
    c.drawLine(Offset(r.center.dx, r.center.dy - servico), Offset(r.center.dx, r.center.dy + servico), l);
    // Marcas centrais nas linhas de fundo.
    c.drawLine(Offset(r.center.dx, r.top), Offset(r.center.dx, r.top + 6), l);
    c.drawLine(Offset(r.center.dx, r.bottom), Offset(r.center.dx, r.bottom - 6), l);
    _rede(c, Rect.fromLTRB(r.left - 8, r.top, r.right + 8, r.bottom));
  }

  void _basquetebol(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFC98A4B));
    final tabuas = Paint()..color = const Color(0xFFD29457);
    for (var x = 0.0; x < s.width; x += 22) {
      c.drawRect(Rect.fromLTWH(x, 0, 11, s.height), tabuas);
    }
    final r = Rect.fromLTRB(14, 14, s.width - 14, s.height - 14);
    _linhas(c, r, meio: true);
    c.drawCircle(r.center, r.width * 0.15, _linha());
    for (final cima in [true, false]) {
      final y = cima ? r.top : r.bottom;
      final dir = cima ? 1.0 : -1.0;
      final garrafao = Rect.fromPoints(Offset(r.center.dx - r.width * 0.16, y), Offset(r.center.dx + r.width * 0.16, y + dir * r.height * 0.2));
      c.drawRect(garrafao, Paint()..color = const Color(0x55B23A2E));
      c.drawRect(garrafao, _linha());
      final lance = Offset(r.center.dx, y + dir * r.height * 0.2);
      c.drawArc(Rect.fromCircle(center: lance, radius: r.width * 0.16), cima ? 0 : math.pi, math.pi, false, _linha());
      final cesto = Offset(r.center.dx, y + dir * r.height * 0.05);
      c.drawArc(Rect.fromCircle(center: cesto, radius: r.width * 0.42), cima ? 0 : math.pi, math.pi, false, _linha());
      c.drawCircle(cesto, 5, _linha(2, const Color(0xFFFF7A1A)));
    }
  }

  void _voleibol(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF2A7BB8));
    final r = Rect.fromLTRB(s.width * 0.1, s.height * 0.08, s.width * 0.9, s.height * 0.92);
    c.drawRect(r, Paint()..color = const Color(0xFFE08A3C));
    c.drawRect(r, _linha());
    // Linhas de ataque a 3 m da rede (meio campo de 9 m).
    final ataque = r.height / 2 / 3;
    c.drawLine(Offset(r.left, r.center.dy - ataque), Offset(r.right, r.center.dy - ataque), _linha());
    c.drawLine(Offset(r.left, r.center.dy + ataque), Offset(r.right, r.center.dy + ataque), _linha());
    _rede(c, Rect.fromLTRB(r.left - 8, r.top, r.right + 8, r.bottom));
  }

  /// Rede ao meio, com sombra.
  void _rede(Canvas c, Rect r) {
    final y = r.center.dy;
    c.drawLine(Offset(r.left, y + 3), Offset(r.right, y + 3), _linha(4, const Color(0x33000000)));
    c.drawLine(Offset(r.left, y), Offset(r.right, y), _linha(3.5, const Color(0xFFF5F5F5)));
    for (var x = r.left; x <= r.right; x += 6) {
      c.drawLine(Offset(x, y - 1.5), Offset(x, y + 1.5), _linha(1, const Color(0x88333333)));
    }
    c.drawCircle(Offset(r.left, y), 3.5, Paint()..color = const Color(0xFF222222));
    c.drawCircle(Offset(r.right, y), 3.5, Paint()..color = const Color(0xFF222222));
  }

  @override
  bool shouldRepaint(_CampoPainter old) => old.d != d;
}
