import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/animacoes.dart';
import '../widgets/app_icons.dart';
import '../widgets/common.dart';
import '../widgets/convidar.dart';
import '../widgets/ilustracoes.dart';
import '../widgets/jogo_foto_card.dart';
import '../widgets/match_card.dart';
import 'checkin_screen.dart';
import 'game_detail_screen.dart';
import 'player_profile_screen.dart';
import 'scan_checkin_screen.dart';

/// Início: o próximo jogo, jogadores sugeridos e jogos abertos perto de ti.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onVerJogadores,
    required this.onVerJogos,
    required this.onVerConvites,
    required this.onVerPerfil,
    required this.onCriar,
    this.convitesPorVer = 0,
  });

  final VoidCallback onVerJogadores;
  final VoidCallback onVerJogos;
  final VoidCallback onVerConvites;
  final VoidCallback onVerPerfil;
  final VoidCallback onCriar;
  final int convitesPorVer;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Perfil? _perfil;
  List<Jogador>? _jogadores;
  List<Jogo>? _jogos;
  String? _erro;
  int _modalidadeId = 1;
  int _filtro = 0;

  static const _filtros = ['Todos', 'Hoje', 'Esta semana'];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _erro = null);
    try {
      final perfil = await Api.perfil();
      final modalidadeId = perfil.modalidades.isNotEmpty ? perfil.modalidades.first.id : 1;
      final resultados = await Future.wait([
        Api.jogadores(modalidadeId: modalidadeId, raioKm: perfil.raioKm > 0 ? perfil.raioKm : null)
            .catchError((_) => <Jogador>[]),
        Api.jogos(),
      ]);
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _modalidadeId = modalidadeId;
        _jogadores = resultados[0] as List<Jogador>;
        _jogos = resultados[1] as List<Jogo>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar o início.');
    }
  }

  void _abrirJogo(int id) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => GameDetailScreen(jogoId: id)))
        .then((_) {
      if (mounted) _carregar();
    });
  }

  Future<void> _abrirQr(Jogo jogo) async {
    // O organizador não tem QR Code: abre o leitor para validar os outros.
    if (jogo.organizadoPor(Api.utilizadorId)) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ScanCheckInScreen(jogoId: jogo.id)))
          .then((_) {
        if (mounted) _carregar();
      });
      return;
    }
    try {
      final dados = await Api.codigoCheckin(jogo.id);
      final codigo = dados['codigo_checkin']?.toString();
      if (!mounted) return;
      if (codigo == null || codigo.isEmpty) {
        _abrirJogo(jogo.id);
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CheckInScreen(jogo: jogo, codigo: codigo)),
      );
    } catch (_) {
      if (mounted) _abrirJogo(jogo.id);
    }
  }

  void _verJogador(Jogador j) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PlayerProfileScreen(jogador: j, modalidadeId: _modalidadeId)),
    );
  }

  bool _passaFiltro(Jogo j) {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final dia = DateTime(j.dataHora.year, j.dataHora.month, j.dataHora.day);
    return switch (_filtro) {
      1 => dia == hoje,
      2 => dia.difference(hoje).inDays < 7,
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final jogos = _jogos;
    final meus = jogos?.where((j) => j.euParticipo && j.dataHora.isAfter(agora)).toList()
      ?..sort((a, b) => a.dataHora.compareTo(b.dataHora));
    final proximo = (meus == null || meus.isEmpty) ? null : meus.first;
    final abertos = jogos
        ?.where((j) => !j.euParticipo && j.vagas > 0 && j.dataHora.isAfter(agora))
        .where(_passaFiltro)
        .toList()
      ?..sort((a, b) => a.dataHora.compareTo(b.dataHora));
    // Jogos próximos: os mais perto de ti, sejam teus ou não.
    final proximos = jogos?.where((j) => j.dataHora.isAfter(agora)).toList()
      ?..sort((a, b) => (a.distanciaKm ?? double.infinity).compareTo(b.distanciaKm ?? double.infinity));
    final aCarregar = _perfil == null && _erro == null;

    return RefreshIndicator(
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 12, 0, 32),
        children: [
          _cabecalho(),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1672 / 941,
                child: Image.asset('assets/images/banner_whoplay.webp', fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 28),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _ErroCard(mensagem: _erro!, onRetry: _carregar),
            )
          else ...[
            _Seccao(
              titulo: 'O teu próximo jogo',
              child: aCarregar
                  ? const Shimmer(width: double.infinity, height: 150, radius: 14)
                  : proximo == null
                      ? _SemJogo(onCriar: widget.onCriar, onVerJogos: widget.onVerJogos)
                      : _ProximoJogoCard(
                          jogo: proximo,
                          onTap: () => _abrirJogo(proximo.id),
                          souOrganizador: proximo.organizadoPor(Api.utilizadorId),
                          onQr: () => _abrirQr(proximo),
                        ),
            ),
            const SizedBox(height: 28),
            _Seccao(
              titulo: 'Jogadores sugeridos',
              acao: 'Ver todos',
              onAcao: widget.onVerJogadores,
              semPadding: true,
              child: _carrossel(),
            ),
            const SizedBox(height: 28),
            _Seccao(
              titulo: 'Jogos abertos',
              acao: 'Ver todos',
              onAcao: widget.onVerJogos,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var k = 0; k < _filtros.length; k++)
                        PillChip(
                          label: _filtros[k],
                          selected: _filtro == k,
                          onTap: () => setState(() => _filtro = k),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (abertos == null)
                    for (var k = 0; k < 2; k++) ...[
                      const Shimmer(width: double.infinity, height: 128, radius: 14),
                      const SizedBox(height: 10),
                    ]
                  else if (abertos.isEmpty)
                    _Vazio(
                      texto: _filtro == 0
                          ? 'Ainda não há jogos abertos perto de ti.'
                          : 'Nenhum jogo aberto ${_filtros[_filtro].toLowerCase()}.',
                      acao: 'Criar um jogo',
                      onTap: widget.onCriar,
                    )
                  else
                    for (final jogo in abertos.take(5)) ...[
                      MatchCard(jogo: jogo, onTap: () => _abrirJogo(jogo.id)),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            _Seccao(
              titulo: 'Jogos próximos',
              acao: 'Ver todos',
              onAcao: widget.onVerJogos,
              semPadding: true,
              child: _jogosProximos(proximos),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cabecalho() {
    final p = _perfil;
    final nome = p?.nome ?? '';
    final primeiro = nome.split(' ').first;
    final detalhes = [
      if (p?.localidade != null && p!.localidade!.isNotEmpty) p.localidade!,
      if (p != null && p.raioKm > 0) 'até ${p.raioKm} km',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                nome.isEmpty
                    ? const Shimmer(width: 160, height: 26)
                    : Text.rich(
                        TextSpan(children: [
                          const TextSpan(text: 'Olá, '),
                          TextSpan(text: primeiro, style: const TextStyle(color: AppColors.primary)),
                        ]),
                        style: AppText.display(26),
                      ),
                if (detalhes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(detalhes, style: AppText.body(14, color: AppColors.muted)),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Convites e avisos',
            onPressed: widget.onVerConvites,
            icon: Badge(
              isLabelVisible: widget.convitesPorVer > 0,
              backgroundColor: AppColors.danger,
              label: Text(widget.convitesPorVer > 9 ? '9+' : '${widget.convitesPorVer}'),
              child: const SvgIcon(AppIcon.bell, size: 24),
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: 'O meu perfil',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onVerPerfil,
              child: nome.isEmpty
                  ? const Shimmer(width: 40, height: 40, radius: 20)
                  : FaceAvatar(nome, size: 40, fotoUrl: Api.minhaFoto),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jogosProximos(List<Jogo>? lista) {
    if (lista != null && lista.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _Vazio(
          texto: 'Não há jogos marcados perto de ti.',
          acao: 'Criar um jogo',
          onTap: widget.onCriar,
        ),
      );
    }
    return SizedBox(
      height: 222,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: lista == null ? 2 : lista.length.clamp(0, 10),
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, k) => lista == null
            ? const Shimmer(width: 248, height: 222, radius: 14)
            : JogoFotoCard(jogo: lista[k], onTap: () => _abrirJogo(lista[k].id)),
      ),
    );
  }

  Widget _carrossel() {
    final lista = _jogadores;
    if (lista != null && lista.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _Vazio(
          texto: 'Ainda não há jogadores compatíveis por perto. Alarga o raio no teu perfil.',
          acao: 'Descobrir jogadores',
          onTap: widget.onVerJogadores,
        ),
      );
    }
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: lista == null ? 3 : lista.length.clamp(0, 10),
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, k) => lista == null
            ? const Shimmer(width: 150, height: 196, radius: 14)
            : _JogadorCard(
                jogador: lista[k],
                modalidadeId: _modalidadeId,
                onTap: () => _verJogador(lista[k]),
              ),
      ),
    );
  }
}

/// Título de secção com ação opcional à direita.
class _Seccao extends StatelessWidget {
  const _Seccao({required this.titulo, required this.child, this.acao, this.onAcao, this.semPadding = false});

  final String titulo;
  final Widget child;
  final String? acao;
  final VoidCallback? onAcao;
  final bool semPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 8),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(child: Text(titulo, style: AppText.display(19, weight: FontWeight.w600))),
                if (acao != null) TextButton(onPressed: onAcao, child: Text(acao!)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        semPadding ? child : Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child),
      ],
    );
  }
}

/// O próximo jogo: o único bloco de cor forte do ecrã.
class _ProximoJogoCard extends StatelessWidget {
  const _ProximoJogoCard({required this.jogo, required this.onTap, required this.onQr, this.souOrganizador = false});

  final bool souOrganizador;

  final Jogo jogo;
  final VoidCallback onTap;
  final VoidCallback onQr;

  String get _quando {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final dia = DateTime(jogo.dataHora.year, jogo.dataHora.month, jogo.dataHora.day);
    final n = dia.difference(hoje).inDays;
    return switch (n) {
      0 => 'Hoje',
      1 => 'Amanhã',
      _ => 'Daqui a $n dias',
    };
  }

  @override
  Widget build(BuildContext context) {
    final nomes = [for (final p in jogo.participantes) p.nome];
    return Material(
      color: AppColors.forest,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(iconeModalidade(jogo.modalidade), size: 18, color: AppColors.lime),
                  const SizedBox(width: 8),
                  Text(_quando, style: AppText.body(13, weight: FontWeight.w600, color: AppColors.lime)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${dataCampo(jogo.dataHora)} · ${hora(jogo.dataHora)}',
                style: AppText.display(20, weight: FontWeight.w600, color: AppColors.white),
              ),
              const SizedBox(height: 2),
              Text(
                [jogo.modalidade, jogo.localNome].where((t) => t.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(14, color: AppColors.softText),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (nomes.isNotEmpty) ...[
                    FaceStack(nomes: nomes.take(4).toList(), size: 28, borderColor: AppColors.forest),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text('${jogo.ocupados} de ${jogo.capacidade} confirmados',
                        style: AppText.body(13, color: AppColors.softText)),
                  ),
                  FilledButton.icon(
                    onPressed: onQr,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: SvgIcon(souOrganizador ? AppIcon.scan : AppIcon.qr, size: 18),
                    label: Text(souOrganizador ? 'Validar' : 'QR Code', style: AppText.body(14, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sem jogos marcados: convida a criar ou procurar um.
class _SemJogo extends StatelessWidget {
  const _SemJogo({required this.onCriar, required this.onVerJogos});

  final VoidCallback onCriar;
  final VoidCallback onVerJogos;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ainda não tens jogos marcados', style: AppText.body(15, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Entra num jogo aberto ou cria o teu.', style: AppText.body(14, color: AppColors.muted)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: onVerJogos, child: const Text('Ver jogos'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: onCriar, child: const Text('Criar jogo'))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cartão de um jogador sugerido.
class _JogadorCard extends StatelessWidget {
  const _JogadorCard({required this.jogador, required this.modalidadeId, required this.onTap});

  final Jogador jogador;
  final int modalidadeId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final j = jogador;
    return SizedBox(
      width: 150,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              children: [
                FaceAvatar(j.nome, size: 56, fotoUrl: Api.fotoUrl(j.id, j.fotoVersao)),
                const SizedBox(height: 10),
                Text(j.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(15, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${j.nivel} · ${km(j.distanciaKm)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(12, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text('${j.compatibilidade}% compatível',
                    style: AppText.body(12, weight: FontWeight.w600, color: AppColors.primary)),
                const Spacer(),
                InviteButton(jogador: j, modalidadeId: modalidadeId),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.texto, required this.acao, required this.onTap});

  final String texto;
  final String acao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto, style: AppText.body(14, color: AppColors.muted)),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: onTap,
            child: Text(acao),
          ),
        ],
      ),
    );
  }
}

class _ErroCard extends StatelessWidget {
  const _ErroCard({required this.mensagem, required this.onRetry});

  final String mensagem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SvgIcon(AppIcon.alert, size: 28, color: AppColors.muted),
          const SizedBox(height: 10),
          Text(mensagem, textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.muted)),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Tentar novamente')),
        ],
      ),
    );
  }
}
