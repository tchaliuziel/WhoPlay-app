/// Pequenas animações reutilizáveis: entradas em cascata, botões que
/// encolhem ao toque, esqueletos de carregamento, pontos a pulsar e
/// avisos que deslizam do topo.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'ilustracoes.dart';

/// Faz o filho aparecer a subir e a ganhar opacidade, com atraso opcional
/// (usar `atraso: Duration(milliseconds: 90 * i)` para cascata).
class Entrada extends StatefulWidget {
  const Entrada({
    super.key,
    required this.child,
    this.atraso = Duration.zero,
    this.deslocamento = 6,
    this.duracao = const Duration(milliseconds: 240),
  });

  final Widget child;
  final Duration atraso;
  final double deslocamento;
  final Duration duracao;

  @override
  State<Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<Entrada> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duracao);
  late final _curva = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Atraso curto: a cascata deve ser quase impercetível.
    final atraso = widget.atraso > const Duration(milliseconds: 120)
        ? const Duration(milliseconds: 120)
        : widget.atraso;
    if (atraso == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(atraso, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curva,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curva.value,
        child: Transform.translate(
          offset: Offset(0, widget.deslocamento.clamp(0, 8) * (1 - _curva.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Encolhe para 96% enquanto está a ser carregado — dá "peso" aos toques.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.escala = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final double escala;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _premido = false;

  void _set(bool v) {
    if (widget.onTap != null && _premido != v) setState(() => _premido = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _premido ? widget.escala.clamp(0.98, 1.0) : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Bloco cinzento com brilho a passar (carregamento).
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 3 - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(t - 1, 0),
              end: Alignment(t + 1, 0),
              colors: const [AppColors.chip, Color(0xFFF4F7F2), AppColors.chip],
            ),
          ),
        );
      },
    );
  }
}

/// Ponto que pulsa (estado "ao vivo").
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, this.color = AppColors.lime, this.size = 8});

  final Color color;
  final double size;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.6,
      height: s * 2.6,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: s + s * 1.6 * _c.value,
              height: s + s * 1.6 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.5 * (1 - _c.value)),
              ),
            ),
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Oscila suavemente para cima e para baixo (avatares a flutuar).
class Flutuar extends StatefulWidget {
  const Flutuar({super.key, required this.child, this.fase = 0, this.amplitude = 6});

  final Widget child;
  final double fase;
  final double amplitude;

  @override
  State<Flutuar> createState() => _FlutuarState();
}

class _FlutuarState extends State<Flutuar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, math.sin((_c.value + widget.fase) * 2 * math.pi) * widget.amplitude),
        child: child,
      ),
    );
  }
}

/// Anel de progresso animado (percentagem de compatibilidade) com um filho ao centro.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.valor,
    required this.child,
    this.size = 132,
    this.espessura = 8,
    this.cor = AppColors.primary,
    this.fundo = AppColors.track,
  });

  final double valor;
  final Widget child;
  final double size;
  final double espessura;
  final Color cor;
  final Color fundo;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.clamp(0, 1)),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => CustomPaint(
        painter: _AnelPainter(v, espessura, cor, fundo),
        child: child,
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Padding(padding: EdgeInsets.all(espessura + 6), child: child),
      ),
    );
  }
}

class _AnelPainter extends CustomPainter {
  _AnelPainter(this.valor, this.espessura, this.cor, this.fundo);

  final double valor;
  final double espessura;
  final Color cor;
  final Color fundo;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(espessura / 2, espessura / 2, size.width - espessura, size.height - espessura);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, p..color = fundo);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * valor, false, p..color = cor);
  }

  @override
  bool shouldRepaint(_AnelPainter old) => old.valor != valor || old.cor != cor;
}

/// Barra fina que cresce da esquerda ao aparecer.
class BarraAnimada extends StatelessWidget {
  const BarraAnimada({
    super.key,
    required this.valor,
    this.cor = AppColors.primary,
    this.fundo = AppColors.track,
    this.altura = 6,
    this.atraso = 0,
  });

  final double valor;
  final Color cor;
  final Color fundo;
  final double altura;

  /// 0..1 — fração da animação que fica parada antes de começar.
  final double atraso;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: (900 * (1 + atraso)).round()),
      builder: (context, t, _) {
        final v = Curves.easeOutCubic.transform(((t - atraso / (1 + atraso)) * (1 + atraso)).clamp(0, 1));
        return Container(
          height: altura,
          decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(altura)),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: (valor.clamp(0, 1) * v).toDouble(),
            child: Container(
              decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(altura)),
            ),
          ),
        );
      },
    );
  }
}

/// Aviso que desliza do topo, com a cara de quem o originou (opcional).
void showToast(BuildContext context, String mensagem, {String? nome}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (context) => _Toast(
      mensagem: mensagem,
      nome: nome,
      aoTerminar: () => entrada.remove(),
    ),
  );
  overlay.insert(entrada);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.mensagem, required this.nome, required this.aoTerminar});

  final String mensagem;
  final String? nome;
  final VoidCallback aoTerminar;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 260),
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
    Future.delayed(const Duration(milliseconds: 2600), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.aoTerminar();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curva = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 10,
      left: 16,
      right: 16,
      child: AnimatedBuilder(
        animation: curva,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -90 * (1 - curva.value)),
          child: Opacity(opacity: _c.value, child: child),
        ),
        child: Material(
          color: AppColors.ink,
          elevation: 4,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
            child: Row(
              children: [
                if (widget.nome != null)
                  FaceAvatar(widget.nome!, size: 32)
                else
                  const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.info_outline_rounded, color: AppColors.primarySoft, size: 22),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.mensagem,
                    style: AppText.body(14, weight: FontWeight.w500, color: AppColors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
