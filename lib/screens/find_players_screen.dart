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
import 'player_profile_screen.dart';

/// 04 Descobrir jogadores — lista de jogadores compatíveis, por modalidade.
class FindPlayersScreen extends StatefulWidget {
  const FindPlayersScreen({super.key, this.onInviteSent});

  final VoidCallback? onInviteSent;

  @override
  State<FindPlayersScreen> createState() => _FindPlayersScreenState();
}

class _FindPlayersScreenState extends State<FindPlayersScreen> {
  List<Modalidade> _modalidades = const [];
  int _modalidadeId = 1;
  List<Jogador>? _jogadores;
  String? _erro;
  bool _soLivresHoje = false;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      final perfil = await Api.perfil();
      if (perfil.modalidades.isNotEmpty) _modalidadeId = perfil.modalidades.first.id;
    } catch (_) {}
    try {
      final todas = await Api.modalidades();
      if (mounted) setState(() => _modalidades = todas);
    } catch (_) {}
    await _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _jogadores = null;
      _erro = null;
    });
    try {
      final lista = await Api.jogadores(modalidadeId: _modalidadeId);
      if (mounted) setState(() => _jogadores = lista);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar os jogadores.');
    }
  }

  Future<void> _verPerfil(Jogador j) async {
    final enviado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PlayerProfileScreen(jogador: j, modalidadeId: _modalidadeId)),
    );
    if (enviado == true && mounted) widget.onInviteSent?.call();
  }

  @override
  Widget build(BuildContext context) {
    final todos = _jogadores;
    final lista = todos?.where((j) => !_soLivresHoje || j.disponivelHoje != null).toList();
    final modalidades = _modalidades.isEmpty
        ? const [Modalidade(id: 1, nome: 'Padel', descricao: '')]
        : _modalidades;

    return RefreshIndicator(
      onRefresh: _carregar,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lista == null ? 'A procurar perto de ti…' : '${lista.length} jogadores perto de ti',
                    style: AppText.body(14, color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final m in modalidades) ...[
                          PillChip(
                            label: m.nome,
                            selected: m.id == _modalidadeId,
                            onTap: () {
                              if (m.id == _modalidadeId) return;
                              setState(() => _modalidadeId = m.id);
                              _carregar();
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(width: 1, height: 24, color: AppColors.border),
                        const SizedBox(width: 8),
                        PillChip(
                          label: 'Livres hoje',
                          selected: _soLivresHoje,
                          onTap: () => setState(() => _soLivresHoje = !_soLivresHoje),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          if (_erro != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Mensagem(titulo: 'Algo correu mal', texto: _erro!, acao: 'Tentar novamente', onTap: _carregar),
            )
          else if (lista == null)
            SliverList.separated(
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, __) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Shimmer(width: double.infinity, height: 92, radius: 14),
              ),
            )
          else if (lista.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Mensagem(
                titulo: 'Ninguém por perto',
                texto: _soLivresHoje
                    ? 'Ninguém está livre hoje nesta modalidade. Tira o filtro para veres todos.'
                    : 'Não encontrámos jogadores compatíveis. Experimenta outra modalidade ou alarga o raio no perfil.',
                acao: _soLivresHoje ? 'Ver todos' : 'Atualizar',
                onTap: _soLivresHoje ? () => setState(() => _soLivresHoje = false) : _carregar,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.separated(
                itemCount: lista.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, k) => _JogadorLinha(
                  jogador: lista[k],
                  modalidadeId: _modalidadeId,
                  onTap: () => _verPerfil(lista[k]),
                  onEnviado: widget.onInviteSent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _JogadorLinha extends StatelessWidget {
  const _JogadorLinha({required this.jogador, required this.modalidadeId, required this.onTap, this.onEnviado});

  final Jogador jogador;
  final int modalidadeId;
  final VoidCallback onTap;
  final VoidCallback? onEnviado;

  @override
  Widget build(BuildContext context) {
    final j = jogador;
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              FaceAvatar(j.nome, size: 52, fotoUrl: Api.fotoUrl(j.id, j.fotoVersao)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(j.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(16, weight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 8),
                        Text('${j.compatibilidade}%',
                            style: AppText.body(13, weight: FontWeight.w600, color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${j.nivel} · ${km(j.distanciaKm)}', style: AppText.body(13, color: AppColors.muted)),
                    if (j.disponivelHoje != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const SvgIcon(AppIcon.clock, size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text('Livre hoje ${j.disponivelHoje}',
                              style: AppText.body(12, weight: FontWeight.w500, color: AppColors.primary)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 96,
                child: InviteButton(jogador: j, modalidadeId: modalidadeId, onEnviado: onEnviado),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Mensagem extends StatelessWidget {
  const _Mensagem({required this.titulo, required this.texto, required this.acao, required this.onTap});

  final String titulo;
  final String texto;
  final String acao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SvgIcon(AppIcon.users, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(titulo, textAlign: TextAlign.center, style: AppText.body(17, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(texto, textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.muted)),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onTap, child: Text(acao)),
        ],
      ),
    );
  }
}
