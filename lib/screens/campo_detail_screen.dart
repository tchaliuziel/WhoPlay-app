import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/async_view.dart';
import '../widgets/buttons.dart';
import '../widgets/campo_card.dart';
import '../widgets/common.dart';
import '../widgets/foto_campo.dart';
import '../widgets/match_card.dart';
import 'create_game_screen.dart';
import 'game_detail_screen.dart';

/// Detalhe de um campo: foto, estado, informação, horário da semana e
/// próximos jogos lá marcados.
class CampoDetailScreen extends StatefulWidget {
  const CampoDetailScreen({super.key, required this.campoId});

  final int campoId;

  @override
  State<CampoDetailScreen> createState() => _CampoDetailScreenState();
}

class _CampoDetailScreenState extends State<CampoDetailScreen> {
  late Future<Campo> _campo = Api.campo(widget.campoId);

  void _recarregar() => setState(() => _campo = Api.campo(widget.campoId));

  void _marcar(Campo c) => Navigator.of(context)
      .push(MaterialPageRoute(
        builder: (_) => CreateGameScreen(campo: c, modalidadeId: c.modalidades.isEmpty ? null : c.modalidades.first.id),
      ))
      .then((_) => _recarregar());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AsyncView<Campo>(
        future: _campo,
        onRetry: _recarregar,
        builder: (context, c) => Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: 230,
                    backgroundColor: AppColors.forest,
                    foregroundColor: AppColors.white,
                    systemOverlayStyle: AppTheme.lightStatusIcons,
                    title: Text(c.nome, style: AppText.body(17, weight: FontWeight.w600, color: AppColors.white)),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          FotoCampo(modalidade: c.modalidadePrincipal, semente: c.id),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x99000000), Color(0x00000000), Color(0x66000000)],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    sliver: SliverList.list(
                      children: [
                        Text(c.nome, style: AppText.display(24)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            EstadoCampo(aberto: c.abertoAgora, texto: c.estado),
                            if (c.avaliacao != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded, size: 18, color: Color(0xFFE0A100)),
                                  const SizedBox(width: 2),
                                  Text(c.avaliacao!.toStringAsFixed(1).replaceAll('.', ','),
                                      style: AppText.body(14, weight: FontWeight.w600)),
                                ],
                              ),
                          ],
                        ),
                        if (c.descricao.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(c.descricao, style: AppText.body(15, color: AppColors.muted, height: 1.4)),
                        ],
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final m in c.modalidades)
                              Tag(m.nome, background: AppColors.primarySoft, foreground: AppColors.primary, fontSize: 13),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ListCard(
                          children: [
                            _Linha(Icons.place_outlined, [c.morada, c.localidade].where((t) => t.isNotEmpty).join(', '),
                                c.distanciaKm == null ? null : 'a ${km(c.distanciaKm!)}'),
                            _Linha(c.tipo == 'Interior' ? Icons.roofing_outlined : Icons.wb_sunny_outlined,
                                [c.tipo, c.piso].where((t) => t.isNotEmpty).join(' · ')),
                            _Linha(Icons.euro_rounded, c.precoHora > 0 ? '${euros(c.precoHora)} por hora' : 'Utilização gratuita'),
                            if (c.telefone != null) _Linha(Icons.call_outlined, c.telefone!),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text('Horário', style: AppText.display(19, weight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _Horario(horarios: c.horarios),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: Text('Próximos jogos aqui', style: AppText.display(19, weight: FontWeight.w600))),
                            if (c.jogos.isNotEmpty) Text('${c.jogos.length}', style: AppText.body(15, color: AppColors.muted)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (c.jogos.isEmpty)
                          SurfaceCard(
                            padding: const EdgeInsets.all(16),
                            child: Text('Ainda não há jogos marcados neste campo. Sê o primeiro!',
                                style: AppText.body(14, color: AppColors.muted)),
                          )
                        else
                          for (final j in c.jogos) ...[
                            MatchCard(
                              jogo: j,
                              onTap: () => Navigator.of(context)
                                  .push(MaterialPageRoute(builder: (_) => GameDetailScreen(jogoId: j.id)))
                                  .then((_) => _recarregar()),
                            ),
                            const SizedBox(height: 10),
                          ],
                      ],
                    ),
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
              child: CtaButton(label: 'Marcar jogo aqui', onPressed: () => _marcar(c)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.icone, this.texto, [this.detalhe]);

  final IconData icone;
  final String texto;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icone, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: AppText.body(15))),
          if (detalhe != null) Text(detalhe!, style: AppText.body(13, color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Os 7 dias da semana com o horário; hoje fica destacado.
class _Horario extends StatelessWidget {
  const _Horario({required this.horarios});

  final List<HorarioCampo> horarios;

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now().weekday;
    return ListCard(
      children: [
        for (var d = 1; d <= 7; d++)
          Builder(builder: (_) {
            final doDia = horarios.where((h) => h.diaSemana == d).toList();
            final eHoje = d == hoje;
            final texto = doDia.isEmpty ? 'Fechado' : doDia.map((h) => '${h.abre} – ${h.fecha == '23:59' ? '00:00' : h.fecha}').join(', ');
            return Container(
              color: eHoje ? AppColors.primarySoft : null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      eHoje ? '${nomeDoDia(d)} (hoje)' : nomeDoDia(d),
                      style: AppText.body(15, weight: eHoje ? FontWeight.w600 : FontWeight.w400),
                    ),
                  ),
                  Text(
                    texto,
                    style: AppText.body(
                      15,
                      weight: eHoje ? FontWeight.w600 : FontWeight.w400,
                      color: doDia.isEmpty ? AppColors.danger : (eHoje ? AppColors.primary : AppColors.ink),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
