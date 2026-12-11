import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Ação pedida pelo organizador: iniciar / pausar / retomar / terminar.
typedef AcaoPartida = Future<void> Function(String acao, {int? duracaoMin, String? motivo});

/// Cartão da partida no detalhe do jogo: botão para iniciar, cronómetro a
/// correr, pausa (com motivo) e fim. Só o organizador vê os botões.
class PainelPartida extends StatelessWidget {
  const PainelPartida({super.key, required this.jogo, required this.souOrganizador, required this.onAcao});

  final Jogo jogo;
  final bool souOrganizador;
  final AcaoPartida onAcao;

  @override
  Widget build(BuildContext context) {
    final p = jogo.partida;
    if (p.porIniciar) return souOrganizador ? _PorIniciar(jogo: jogo, onAcao: onAcao) : const SizedBox.shrink();
    if (p.terminada) return _Terminada(partida: p);
    return _EmJogo(partida: p, souOrganizador: souOrganizador, onAcao: onAcao);
  }
}

int _duracaoSugerida(String modalidade) {
  final m = modalidade.toLowerCase();
  if (m.contains('padel')) return 90;
  if (m.contains('basq')) return 40;
  return 60;
}

String _relogio(int seg) {
  final h = seg ~/ 3600, m = (seg % 3600) ~/ 60, s = seg % 60;
  final mm = m.toString().padLeft(2, '0'), ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

class _PorIniciar extends StatelessWidget {
  const _PorIniciar({required this.jogo, required this.onAcao});

  final Jogo jogo;
  final AcaoPartida onAcao;

  Future<void> _iniciar(BuildContext context) async {
    final duracao = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EscolherDuracao(inicial: _duracaoSugerida(jogo.modalidade)),
    );
    if (duracao != null) await onAcao('iniciar', duracaoMin: duracao);
  }

  @override
  Widget build(BuildContext context) {
    final validados = jogo.participantes.where((p) => p.validado).length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.sports_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Partida por iniciar', style: AppText.body(16, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('$validados de ${jogo.participantes.length} jogadores validados',
                        style: AppText.body(13, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => _iniciar(context),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Iniciar partida'),
          ),
        ],
      ),
    );
  }
}

class _EscolherDuracao extends StatefulWidget {
  const _EscolherDuracao({required this.inicial});

  final int inicial;

  @override
  State<_EscolherDuracao> createState() => _EscolherDuracaoState();
}

class _EscolherDuracaoState extends State<_EscolherDuracao> {
  late int _min = widget.inicial;
  static const _opcoes = [30, 45, 60, 90, 120];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Quanto tempo de jogo?', style: AppText.display(20, weight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Podes pausar ou terminar antes, se for preciso.', style: AppText.body(14, color: AppColors.muted)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: _min > 5 ? () => setState(() => _min -= 5) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 140,
                  child: Text('$_min min', textAlign: TextAlign.center, style: AppText.display(32)),
                ),
                IconButton.filledTonal(
                  onPressed: _min < 240 ? () => setState(() => _min += 5) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in _opcoes)
                  ChoiceChip(
                    label: Text('$o min'),
                    selected: _min == o,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.white,
                    side: BorderSide(color: _min == o ? AppColors.primary : AppColors.border),
                    labelStyle: AppText.body(14,
                        weight: FontWeight.w600, color: _min == o ? AppColors.white : AppColors.ink),
                    onSelected: (_) => setState(() => _min = o),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(_min),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Começar já'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A decorrer ou em pausa.
class _EmJogo extends StatelessWidget {
  const _EmJogo({required this.partida, required this.souOrganizador, required this.onAcao});

  final Partida partida;
  final bool souOrganizador;
  final AcaoPartida onAcao;

  Future<void> _pausar(BuildContext context) async {
    final motivo = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _EscolherMotivo(),
    );
    if (motivo != null) await onAcao('pausar', motivo: motivo);
  }

  Future<void> _terminar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        title: Text('Terminar a partida?', style: AppText.display(20)),
        content: Text('O cronómetro para e o jogo fica dado como terminado.',
            style: AppText.body(15, color: AppColors.muted, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Continuar a jogar')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Terminar')),
        ],
      ),
    );
    if (ok == true) await onAcao('terminar');
  }

  @override
  Widget build(BuildContext context) {
    final pausada = partida.pausada;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pausada
              ? const [AppColors.nightLight, AppColors.night]
              : const [AppColors.primary, AppColors.forest],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (pausada)
                const Icon(Icons.pause_circle_filled_rounded, color: Color(0xFFFFC857), size: 18)
              else
                const _PontoVivo(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pausada ? 'Em pausa${partida.motivo == null ? '' : ' · ${partida.motivo}'}' : 'A decorrer',
                  style: AppText.body(14,
                      weight: FontWeight.w600, color: pausada ? const Color(0xFFFFC857) : AppColors.lime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _Cronometro(partida: partida),
          if (souOrganizador) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.white,
                      side: const BorderSide(color: Color(0x88FFFFFF)),
                    ),
                    onPressed: pausada ? () => onAcao('retomar') : () => _pausar(context),
                    icon: Icon(pausada ? Icons.play_arrow_rounded : Icons.pause_rounded),
                    label: Text(pausada ? 'Retomar' : 'Pausar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: AppColors.night),
                    onPressed: () => _terminar(context),
                    icon: const Icon(Icons.flag_rounded),
                    label: const Text('Terminar'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EscolherMotivo extends StatelessWidget {
  const _EscolherMotivo();

  static const _motivos = ['Mudar de campo', 'Intervalo', 'Lesão', 'Chuva', 'Outro motivo'];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Pausar a partida', style: AppText.display(20, weight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('O cronómetro para até retomares. Porquê?', style: AppText.body(14, color: AppColors.muted)),
            const SizedBox(height: 10),
            for (final m in _motivos)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.pause_circle_outline_rounded, color: AppColors.primary),
                title: Text(m, style: AppText.body(15, weight: FontWeight.w500)),
                onTap: () => Navigator.of(context).pop(m == 'Outro motivo' ? '' : m),
              ),
          ],
        ),
      ),
    );
  }
}

class _Terminada extends StatelessWidget {
  const _Terminada({required this.partida});

  final Partida partida;

  @override
  Widget build(BuildContext context) {
    final min = (partida.decorridoSeg / 60).round();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Partida terminada', style: AppText.body(16, weight: FontWeight.w600, color: AppColors.forest)),
                const SizedBox(height: 2),
                Text(min < 1 ? 'Jogaram menos de 1 min.' : 'Jogaram $min min. Bom jogo a todos!', style: AppText.body(13, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tempo de jogo a contar (parado quando está em pausa) e barra da duração.
class _Cronometro extends StatefulWidget {
  const _Cronometro({required this.partida});

  final Partida partida;

  @override
  State<_Cronometro> createState() => _CronometroState();
}

class _CronometroState extends State<_Cronometro> {
  final _relogioLocal = Stopwatch();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _arrancar();
  }

  @override
  void didUpdateWidget(_Cronometro old) {
    super.didUpdateWidget(old);
    if (old.partida.decorridoSeg != widget.partida.decorridoSeg || old.partida.estado != widget.partida.estado) {
      _arrancar();
    }
  }

  void _arrancar() {
    _relogioLocal
      ..reset()
      ..start();
    _tick?.cancel();
    if (widget.partida.aDecorrer) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.partida;
    final seg = p.decorridoSeg + (p.aDecorrer ? _relogioLocal.elapsed.inSeconds : 0);
    final total = (p.duracaoMin ?? 60) * 60;
    final extra = seg - total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_relogio(seg),
                style: AppText.display(28, color: AppColors.white)
                    .copyWith(fontSize: 46, fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Text(
                extra > 0 ? '+${_relogio(extra)} extra' : 'de ${p.duracaoMin ?? 60} min',
                style: AppText.body(14, weight: FontWeight.w600, color: extra > 0 ? AppColors.lime : AppColors.softText),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (seg / total).clamp(0, 1).toDouble(),
            minHeight: 6,
            backgroundColor: const Color(0x33FFFFFF),
            color: AppColors.lime,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          extra > 0 ? 'O tempo previsto acabou' : 'Faltam ${((total - seg) / 60).ceil()} min',
          style: AppText.body(13, color: AppColors.softText),
        ),
      ],
    );
  }
}

/// Bolinha lima a pulsar ("ao vivo").
class _PontoVivo extends StatefulWidget {
  const _PontoVivo();

  @override
  State<_PontoVivo> createState() => _PontoVivoState();
}

class _PontoVivoState extends State<_PontoVivo> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(_c),
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
      ),
    );
  }
}
