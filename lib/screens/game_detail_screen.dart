import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/alinhacao.dart';
import '../widgets/app_icons.dart';
import '../widgets/async_view.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';
import '../widgets/ilustracoes.dart';
import '../widgets/painel_partida.dart';
import 'checkin_screen.dart';
import 'join_success_screen.dart';
import 'scan_checkin_screen.dart';

/// 09 Detalhe do jogo
class GameDetailScreen extends StatefulWidget {
  const GameDetailScreen({super.key, required this.jogoId});

  final int jogoId;

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  late Future<Jogo> _jogo = _carregar();
  Jogo? _ultimo; // última resposta: evita o "a carregar" nas atualizações
  bool _aEntrar = false;
  Timer? _atualizar;

  @override
  void initState() {
    super.initState();
    // Mantém validações e o estado da partida em dia sem tocar em nada.
    _atualizar = Timer.periodic(const Duration(seconds: 8), (_) => _recarregar());
  }

  @override
  void dispose() {
    _atualizar?.cancel();
    super.dispose();
  }

  Future<Jogo> _carregar() async {
    try {
      final jogo = await Api.jogo(widget.jogoId);
      if (mounted) setState(() => _ultimo = jogo);
      return jogo;
    } catch (_) {
      // Numa atualização automática sem rede, fica o que já estava no ecrã.
      if (_ultimo != null) return _ultimo!;
      rethrow;
    }
  }

  void _recarregar() =>  setState(() => _jogo = _carregar());

  Future<void> _acaoPartida(String acao, {int? duracaoMin, String? motivo}) async {
    try {
      await Api.partida(widget.jogoId, acao, duracaoMin: duracaoMin, motivo: motivo);
      _recarregar();
    } on ApiException catch (erro) {
      if (mounted) showInfo(context, erro.message);
    }
  }

  Future<void> _entrar(Jogo jogo) async {
    setState(() => _aEntrar = true);
    try {
      final codigo = await Api.entrarNoJogo(jogo.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        jogo.euParticipo
            ? MaterialPageRoute(builder: (_) => CheckInScreen(jogo: jogo, codigo: codigo))
            : PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 450),
                pageBuilder: (_, __, ___) => JoinSuccessScreen(jogo: jogo, codigo: codigo),
                transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
              ),
      );
      _recarregar();
    } on ApiException catch (erro) {
      if (mounted) showInfo(context, erro.message);
    } finally {
      if (mounted) setState(() => _aEntrar = false);
    }
  }

  void _abrirLeitor(Jogo jogo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ScanCheckInScreen(jogoId: jogo.id),
      ),
    ).then((_) => _recarregar());
  }

  Widget _corpo(Jogo jogo) {
    final souOrganizador = jogo.organizadoPor(Api.utilizadorId);
    return _GameDetailBody(
      jogo: jogo,
      aEntrar: _aEntrar,
      souOrganizador: souOrganizador,
      onEnter: () => _entrar(jogo),
      onScanCheckIn: () => _abrirLeitor(jogo),
      onAcaoPartida: _acaoPartida,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        appBar: AppBar(title: const Text('Jogo')),
        body: _ultimo != null
            ? _corpo(_ultimo!)
            : AsyncView<Jogo>(future: _jogo, onRetry: _recarregar, builder: (context, jogo) => _corpo(jogo)),
      ),
    );
  }
}

class _GameDetailBody extends StatelessWidget {
  const _GameDetailBody({
    required this.jogo,
    required this.aEntrar,
    required this.souOrganizador,
    required this.onEnter,
    required this.onScanCheckIn,
    required this.onAcaoPartida,
  });

  final AcaoPartida onAcaoPartida;
  final Jogo jogo;
  final bool aEntrar;
  final bool souOrganizador;
  final VoidCallback onEnter;
  final VoidCallback onScanCheckIn;

  @override
  Widget build(BuildContext context) {
    final distancia = jogo.distanciaKm;
    // Lugares ocupados por pessoas que vão ao jogo mas não usam a app.
    final externos = math.max(0, jogo.ocupados - jogo.participantes.length);

    final String botao;
    if (jogo.euParticipo) {
      botao = 'Ver o meu QR Code';
    } else if (jogo.vagas > 0) {
      botao = 'Entrar no jogo';
    } else {
      botao = 'Jogo cheio';
    }
    final terminada = jogo.partida.terminada;
    final podeCarregar = !terminada && !aEntrar && (jogo.euParticipo || jogo.vagas > 0);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconeModalidade(jogo.modalidade), color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(tituloJogo(jogo.modalidade, jogo.localNome), style: AppText.display(22)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (jogo.nivel.isNotEmpty) Tag(jogo.nivel),
                  if (jogo.formato.isNotEmpty) Tag(jogo.formato),
                  if (jogo.vagas > 0)
                    Tag(
                      jogo.vagas == 1 ? 'Falta 1' : '${jogo.vagas} vagas',
                      background: AppColors.primarySoft,
                      foreground: AppColors.primary,
                    )
                  else
                    const Tag('Completo'),
                ],
              ),
              const SizedBox(height: 16),
              PainelPartida(jogo: jogo, souOrganizador: souOrganizador, onAcao: onAcaoPartida),
              if (souOrganizador || !jogo.partida.porIniciar) const SizedBox(height: 16),
              ListCard(
                children: [
                  _Info(AppIcon.calendar, dataLonga(jogo.dataHora)),
                  _Info(AppIcon.pin, jogo.localNome, distancia == null ? null : 'a ${km(distancia)}'),
                  _Info(AppIcon.euro, jogo.preco > 0 ? '${euros(jogo.preco)} por pessoa' : 'Grátis'),
                  _Info(AppIcon.users, '${jogo.ocupados} de ${jogo.capacidade} jogadores'),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: Text('Alinhamento', style: AppText.display(19, weight: FontWeight.w600))),
                  Text(
                    '${nomeFormato(jogo.modalidade, jogo.capacidade)} · ${jogo.ocupados}/${jogo.capacidade}',
                    style: AppText.body(14, weight: FontWeight.w600, color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Alinhacao(jogo: jogo, onLivre: !jogo.euParticipo && jogo.vagas > 0 && !aEntrar ? onEnter : null),
              const SizedBox(height: 24),
              Text('Quem vai', style: AppText.display(19, weight: FontWeight.w600)),
              const SizedBox(height: 10),
              ListCard(
                children: [
                  for (final p in jogo.participantes)
                    _Pessoa(
                      avatar: FaceAvatar(p.nome, size: 40, fotoUrl: p.id == Api.utilizadorId ? Api.minhaFoto : null),
                      nome: p.id == Api.utilizadorId ? '${p.nome} (tu)' : p.nome,
                      detalhe: [if (p.organizador) 'Organizador', if (p.nivel != null) p.nivel!].join(' · '),
                      validado: p.validado && !p.organizador,
                    ),
                  for (var k = 0; k < externos; k++)
                    const _Pessoa(
                      avatar: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.chip,
                        child: SvgIcon(AppIcon.user, size: 20, color: AppColors.muted),
                      ),
                      nome: 'Jogador convidado',
                      detalhe: 'Não usa a app',
                    ),
                  if (jogo.vagas > 0)
                    _Pessoa(
                      avatar: const CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primarySoft,
                        child: SvgIcon(AppIcon.plus, size: 20, color: AppColors.primary),
                      ),
                      nome: jogo.vagas == 1 ? '1 lugar livre' : '${jogo.vagas} lugares livres',
                      detalhe: jogo.euParticipo ? 'Convida alguém' : 'Pode ser o teu',
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: SvgIcon(AppIcon.info, size: 18, color: AppColors.muted),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      souOrganizador
                          ? 'És o organizador: não precisas de QR Code. Valida o QR Code de cada participante quando chegar.'
                          : jogo.euParticipo
                          ? 'Já estás neste jogo. Mostra o teu QR Code ao organizador quando chegares.'
                          : 'O organizador é avisado quando entrares. Chega 10 minutos antes para aquecer.',
                      style: AppText.body(13, color: AppColors.muted, height: 1.4),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottomInset(context)),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              // O organizador não tem QR Code: o botão principal é o leitor.
              if (souOrganizador && !terminada)
                CtaButton(label: 'Validar QR Code dos participantes', onPressed: onScanCheckIn)
              else
                CtaButton(
                  label: terminada ? 'Partida terminada' : botao,
                  aCarregar: aEntrar,
                  onPressed: podeCarregar ? onEnter : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icone, this.texto, [this.detalhe]);

  final AppIcon icone;
  final String texto;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          SvgIcon(icone, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: AppText.body(15))),
          if (detalhe != null) Text(detalhe!, style: AppText.body(13, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _Pessoa extends StatelessWidget {
  const _Pessoa({required this.avatar, required this.nome, required this.detalhe, this.validado = false});

  final Widget avatar;
  final String nome;
  final String detalhe;
  final bool validado;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          avatar,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.body(15, weight: FontWeight.w500)),
                if (detalhe.isNotEmpty) Text(detalhe, style: AppText.body(13, color: AppColors.muted)),
              ],
            ),
          ),
          if (validado)
            Container(
              padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
              decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text('Validado', style: AppText.body(12, weight: FontWeight.w600, color: AppColors.primary)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
