import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/animacoes.dart';
import '../widgets/campo_card.dart';
import '../widgets/common.dart';
import 'campo_detail_screen.dart';
import 'create_game_screen.dart';

/// Separador "Campos": locais para jogar perto de ti, com horário e estado.
class CamposScreen extends StatefulWidget {
  const CamposScreen({super.key});

  @override
  State<CamposScreen> createState() => _CamposScreenState();
}

class _CamposScreenState extends State<CamposScreen> {
  List<Modalidade> _modalidades = const [];
  int? _modalidadeId;
  bool _soAbertos = false;
  List<Campo>? _campos;
  String? _erro;

  @override
  void initState() {
    super.initState();
    Api.modalidades().then((m) {
      if (mounted) setState(() => _modalidades = m);
    }).catchError((_) {});
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _campos = null;
      _erro = null;
    });
    try {
      final lista = await Api.campos(modalidadeId: _modalidadeId);
      if (mounted) setState(() => _campos = lista);
    } on ApiException catch (e) {
      if (mounted) setState(() => _erro = e.message);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível carregar os campos.');
    }
  }

  void _abrir(Campo c) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => CampoDetailScreen(campoId: c.id)))
      .then((_) => _carregar());

  void _marcar(Campo c) => Navigator.of(context)
      .push(MaterialPageRoute(
        builder: (_) => CreateGameScreen(
          campo: c,
          modalidadeId: _modalidadeId ?? (c.modalidades.isEmpty ? null : c.modalidades.first.id),
        ),
      ))
      .then((_) => _carregar());

  @override
  Widget build(BuildContext context) {
    final lista = _campos?.where((c) => !_soAbertos || c.abertoAgora).toList();
    final abertos = _campos?.where((c) => c.abertoAgora).length ?? 0;

    return RefreshIndicator(
      onRefresh: _carregar,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Campos', style: AppText.display(26)),
                  const SizedBox(height: 2),
                  Text(
                    _campos == null
                        ? 'À procura de sítios para jogar…'
                        : '${_campos!.length} locais perto de ti · $abertos abertos agora',
                    style: AppText.body(14, color: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        PillChip(
                          label: 'Abertos agora',
                          selected: _soAbertos,
                          onTap: () => setState(() => _soAbertos = !_soAbertos),
                        ),
                        const SizedBox(width: 8),
                        Container(width: 1, height: 24, color: AppColors.border),
                        const SizedBox(width: 8),
                        PillChip(
                          label: 'Todos',
                          selected: _modalidadeId == null,
                          onTap: () {
                            if (_modalidadeId == null) return;
                            setState(() => _modalidadeId = null);
                            _carregar();
                          },
                        ),
                        for (final m in _modalidades) ...[
                          const SizedBox(width: 8),
                          PillChip(
                            label: m.nome,
                            selected: m.id == _modalidadeId,
                            onTap: () {
                              if (m.id == _modalidadeId) return;
                              setState(() => _modalidadeId = m.id);
                              _carregar();
                            },
                          ),
                        ],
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
              child: _Mensagem(texto: _erro!, acao: 'Tentar novamente', onTap: _carregar),
            )
          else if (lista == null)
            SliverList.separated(
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, __) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Shimmer(width: double.infinity, height: 250, radius: 14),
              ),
            )
          else if (lista.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Mensagem(
                texto: _soAbertos ? 'Não há campos abertos agora com este filtro.' : 'Ainda não há campos para esta modalidade.',
                acao: _soAbertos ? 'Ver todos' : 'Atualizar',
                onTap: _soAbertos ? () => setState(() => _soAbertos = false) : _carregar,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.separated(
                itemCount: lista.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, k) => Entrada(
                  atraso: Duration(milliseconds: 40 * k),
                  child: CampoCard(campo: lista[k], onTap: () => _abrir(lista[k]), onMarcar: () => _marcar(lista[k])),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Mensagem extends StatelessWidget {
  const _Mensagem({required this.texto, required this.acao, required this.onTap});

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
          const Icon(Icons.stadium_outlined, size: 40, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center, style: AppText.body(15, color: AppColors.muted)),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onTap, child: Text(acao)),
        ],
      ),
    );
  }
}
