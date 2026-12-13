import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/app_icons.dart';
import '../widgets/common.dart';
import '../widgets/match_card.dart';
import 'game_detail_screen.dart';

enum _Grupo { aDecorrer, proximos, historico }

/// Aba Jogos: partidas a decorrer, jogos por começar e o meu histórico.
class JogosScreen extends StatefulWidget {
  const JogosScreen({super.key});

  @override
  State<JogosScreen> createState() => _JogosScreenState();
}

class _JogosScreenState extends State<JogosScreen> {
  _Grupo? _grupo;
  ({List<Jogo> aDecorrer, List<Jogo> proximos, List<Jogo> historico})? _dados;
  String? _erro;

  /// Relógio dos cartões "a decorrer" (conta a partir do último carregamento).
  final _desde = Stopwatch();
  Timer? _tique;
  Timer? _atualizar;

  @override
  void initState() {
    super.initState();
    _carregar();
    _tique = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (_dados?.aDecorrer.isNotEmpty ?? false)) setState(() {});
    });
    _atualizar = Timer.periodic(const Duration(seconds: 20), (_) => _carregar());
  }

  @override
  void dispose() {
    _tique?.cancel();
    _atualizar?.cancel();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final dados = await Api.painelJogos();
      if (!mounted) return;
      setState(() {
        _dados = dados;
        _erro = null;
        // Abre em "A decorrer" só quando há alguma partida em jogo.
        _grupo ??= dados.aDecorrer.isNotEmpty ? _Grupo.aDecorrer : _Grupo.proximos;
        _desde
          ..reset()
          ..start();
      });
    } on ApiException catch (e) {
      if (mounted && _dados == null) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted && _dados == null) setState(() => _erro = 'Não foi possível carregar os jogos.');
    }
  }

  void _abrir(Jogo jogo) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GameDetailScreen(jogoId: jogo.id)))
        .then((_) => _carregar());
  }

  @override
  Widget build(BuildContext context) {
    final dados = _dados;
    final grupo = _grupo ?? _Grupo.proximos;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 32),
        children: [
          Text('Jogos', style: AppText.display(28, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Partidas a decorrer, próximos jogos e o teu histórico.',
              style: AppText.body(14, color: AppColors.muted)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _Separador(
                  label: 'A decorrer',
                  total: dados?.aDecorrer.length,
                  ativo: grupo == _Grupo.aDecorrer,
                  aoVivo: dados?.aDecorrer.isNotEmpty ?? false,
                  onTap: () => setState(() => _grupo = _Grupo.aDecorrer),
                ),
                _Separador(
                  label: 'Próximos',
                  total: dados?.proximos.length,
                  ativo: grupo == _Grupo.proximos,
                  onTap: () => setState(() => _grupo = _Grupo.proximos),
                ),
                _Separador(
                  label: 'Histórico',
                  total: dados?.historico.length,
                  ativo: grupo == _Grupo.historico,
                  onTap: () => setState(() => _grupo = _Grupo.historico),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_erro != null)
            _Vazio(
              icone: Icons.wifi_off_rounded,
              titulo: 'Sem ligação',
              texto: _erro!,
              acao: TextButton(onPressed: _carregar, child: const Text('Tentar de novo')),
            )
          else if (dados == null)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else
            ...switch (grupo) {
              _Grupo.aDecorrer => _aDecorrer(dados.aDecorrer),
              _Grupo.proximos => _proximos(dados.proximos),
              _Grupo.historico => _historico(dados.historico),
            },
        ],
      ),
    );
  }

  // ------------------------------------------------------------ A decorrer

  List<Widget> _aDecorrer(List<Jogo> jogos) {
    if (jogos.isEmpty) {
      return const [
        _Vazio(
          icone: Icons.sports_outlined,
          titulo: 'Nenhuma partida a decorrer',
          texto: 'Quando um organizador iniciar a partida, ela aparece aqui com o cronómetro.',
        ),
      ];
    }
    final extra = _desde.elapsed.inSeconds;
    return [
      for (final j in jogos) ...[
        _CartaoAoVivo(
          jogo: j,
          segundos: j.partida.decorridoSeg + (j.partida.aDecorrer ? extra : 0),
          onTap: () => _abrir(j),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  // ------------------------------------------------------------ Próximos

  List<Widget> _proximos(List<Jogo> jogos) {
    if (jogos.isEmpty) {
      return const [
        _Vazio(
          icone: Icons.event_available_outlined,
          titulo: 'Sem jogos marcados',
          texto: 'Cria um jogo ou espera que alguém abra um perto de ti.',
        ),
      ];
    }
    final meus = jogos.where((j) => j.euParticipo).toList();
    final outros = jogos.where((j) => !j.euParticipo).toList();
    return [
      if (meus.isNotEmpty) ...[
        _Titulo('Os teus jogos', meus.length),
        for (final j in meus) ...[
          MatchCard(
            jogo: j,
            rotulo: j.organizadoPor(Api.utilizadorId) ? 'Organizas este jogo' : null,
            onTap: () => _abrir(j),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 10),
      ],
      if (outros.isNotEmpty) ...[
        _Titulo('Abertos', outros.length),
        for (final j in outros) ...[
          MatchCard(jogo: j, onTap: () => _abrir(j)),
          const SizedBox(height: 12),
        ],
      ],
    ];
  }

  // ------------------------------------------------------------ Histórico

  List<Widget> _historico(List<Jogo> jogos) {
    if (jogos.isEmpty) {
      return const [
        _Vazio(
          icone: Icons.history_rounded,
          titulo: 'Ainda sem histórico',
          texto: 'Os jogos em que participas aparecem aqui depois de terminarem.',
        ),
      ];
    }
    final jogados = jogos.where((j) => j.partida.terminada).toList();
    final minutos = jogados.fold<int>(0, (t, j) => t + j.partida.decorridoSeg ~/ 60);
    final organizados = jogos.where((j) => j.organizadoPor(Api.utilizadorId)).length;

    // Agrupa por mês, do mais recente para o mais antigo.
    final porMes = <String, List<Jogo>>{};
    for (final j in jogos) {
      porMes.putIfAbsent(_mes(j.dataHora), () => []).add(j);
    }

    return [
      Row(
        children: [
          Expanded(child: _Resumo(valor: '${jogados.length}', titulo: 'Partidas')),
          const SizedBox(width: 10),
          Expanded(child: _Resumo(valor: _horas(minutos), titulo: 'Em campo')),
          const SizedBox(width: 10),
          Expanded(child: _Resumo(valor: '$organizados', titulo: 'Organizados')),
        ],
      ),
      const SizedBox(height: 20),
      for (final MapEntry(key: mes, value: lista) in porMes.entries) ...[
        _Titulo(mes, null),
        ListCard(
          radius: 16,
          children: [for (final j in lista) _LinhaHistorico(jogo: j, onTap: () => _abrir(j))],
        ),
        const SizedBox(height: 18),
      ],
    ];
  }

  static const _meses = [
    'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
    'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
  ];

  static String _mes(DateTime d) {
    final agora = DateTime.now();
    final nome = _meses[d.month - 1];
    return d.year == agora.year ? nome : '$nome ${d.year}';
  }

  static String _horas(int minutos) {
    if (minutos < 60) return '$minutos min';
    final h = minutos ~/ 60;
    final m = minutos % 60;
    return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  }
}

// ==================================================================== Peças

/// Um terço da barra de separadores, com o número de jogos.
class _Separador extends StatelessWidget {
  const _Separador({required this.label, required this.total, required this.ativo, required this.onTap, this.aoVivo = false});

  final String label;
  final int? total;
  final bool ativo;
  final bool aoVivo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = ativo ? AppColors.white : AppColors.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: ativo,
        child: Material(
          color: ativo ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 40,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (aoVivo) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: ativo ? AppColors.lime : AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(label,
                          style: AppText.body(14, weight: ativo ? FontWeight.w700 : FontWeight.w600, color: cor)),
                      if (total != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: ativo ? AppColors.white.withValues(alpha: 0.22) : AppColors.chip,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('$total',
                              textAlign: TextAlign.center,
                              style: AppText.body(12, weight: FontWeight.w700, color: ativo ? AppColors.white : AppColors.ink)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto, this.total);

  final String texto;
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        total == null ? texto : '$texto · $total',
        style: AppText.display(17, weight: FontWeight.w600),
      ),
    );
  }
}

/// Partida em jogo: cartão verde com o cronómetro.
class _CartaoAoVivo extends StatelessWidget {
  const _CartaoAoVivo({required this.jogo, required this.segundos, required this.onTap});

  final Jogo jogo;
  final int segundos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = jogo.partida;
    final pausada = p.pausada;
    final duracao = (p.duracaoMin ?? 0) * 60;
    final progresso = duracao > 0 ? (segundos / duracao).clamp(0.0, 1.0) : 0.0;
    final mm = (segundos ~/ 60).toString().padLeft(2, '0');
    final ss = (segundos % 60).toString().padLeft(2, '0');
    final motivo = p.motivo;

    return Semantics(
      button: true,
      child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (pausada)
                    const Icon(Icons.pause_circle_filled_rounded, size: 16, color: Color(0xFFFFC857))
                  else
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                    ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      pausada
                          ? (motivo == null || motivo.isEmpty ? 'Em pausa' : 'Em pausa · $motivo')
                          : 'A decorrer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13,
                          weight: FontWeight.w600, color: pausada ? const Color(0xFFFFC857) : AppColors.lime),
                    ),
                  ),
                  if (jogo.euParticipo)
                    Tag(
                      jogo.organizadoPor(Api.utilizadorId) ? 'Organizas' : 'Estás a jogar',
                      background: AppColors.white.withValues(alpha: 0.16),
                      foreground: AppColors.white,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(iconeModalidade(jogo.modalidade), size: 18, color: AppColors.white),
                            const SizedBox(width: 6),
                            Text(jogo.modalidade,
                                style: AppText.display(18, weight: FontWeight.w600, color: AppColors.white)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(jogo.localNome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(13, color: AppColors.softText)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$mm:$ss',
                    style: AppText.display(30, weight: FontWeight.w700, color: AppColors.white)
                        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
              if (duracao > 0) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: ExcludeSemantics(child: LinearProgressIndicator(
                    value: progresso,
                    minHeight: 5,
                    color: AppColors.lime,
                    backgroundColor: AppColors.white.withValues(alpha: 0.18)),
                  ),
                ),
                const SizedBox(height: 6),
                Text('${jogo.ocupados} jogadores · ${p.duracaoMin} min previstos',
                    style: AppText.body(12, color: AppColors.softText)),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Números do histórico.
class _Resumo extends StatelessWidget {
  const _Resumo({required this.valor, required this.titulo});

  final String valor;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(valor, style: AppText.display(20, weight: FontWeight.w700, color: AppColors.forest)),
          const SizedBox(height: 2),
          Text(titulo, style: AppText.body(12, weight: FontWeight.w500, color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Uma linha do histórico: modalidade, local, data e como acabou.
class _LinhaHistorico extends StatelessWidget {
  const _LinhaHistorico({required this.jogo, required this.onTap});

  final Jogo jogo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = jogo.partida;
    final organizei = jogo.organizadoPor(Api.utilizadorId);

    final (String estado, Color fundo, Color texto) = switch (jogo.estado) {
      'cancelado' => ('Cancelado', const Color(0xFFFBE4E4), AppColors.danger),
      _ when p.terminada => (
          p.decorridoSeg < 60 ? 'Terminado' : 'Terminado · ${p.decorridoSeg ~/ 60} min',
          AppColors.primarySoft,
          AppColors.forest,
        ),
      _ => ('Não iniciado', AppColors.chip, AppColors.muted),
    };

    final papel = organizei
        ? 'Organizaste'
        : jogo.euPresente
            ? 'Jogaste'
            : 'Sem check-in';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.terminada ? AppColors.primarySoft : AppColors.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconeModalidade(jogo.modalidade),
                  size: 22, color: p.terminada ? AppColors.primary : AppColors.muted),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [jogo.modalidade, jogo.localNome].where((t) => t.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(15, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text('${dataCurta(jogo.dataHora)} · $papel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, color: AppColors.muted)),
                  const SizedBox(height: 6),
                  Tag(estado, background: fundo, foreground: texto, fontSize: 12),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.icone, required this.titulo, required this.texto, this.acao});

  final IconData icone;
  final String titulo;
  final String texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icone, size: 34, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(titulo, textAlign: TextAlign.center, style: AppText.body(17, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(texto, textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.muted)),
          if (acao != null) ...[const SizedBox(height: 8), acao!],
        ],
      ),
    );
  }
}
