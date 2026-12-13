import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../services/localizacao.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/alinhacao.dart';
import '../widgets/app_icons.dart';
import '../widgets/buttons.dart';
import '../widgets/campo_card.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import 'game_detail_screen.dart';

const _levels = ['Iniciante', 'Intermédio', 'Avançado'];
const _formats = ['Amigável', 'Competitivo'];

/// 07 Criar jogo
class CreateGameScreen extends StatefulWidget {
  const CreateGameScreen({super.key, this.campo, this.modalidadeId});

  /// Campo já escolhido (quando se vem do ecrã de campos).
  final Campo? campo;
  final int? modalidadeId;

  @override
  State<CreateGameScreen> createState() => _CreateGameScreenState();
}

class _CreateGameScreenState extends State<CreateGameScreen> {
  final Future<List<Modalidade>> _modalidades = Api.modalidades();
  List<Modalidade> _lista = const [Modalidade(id: 1, nome: 'Padel', descricao: '')];
  late int _modalidadeId = widget.modalidadeId ?? 1;
  DateTime _date = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  String _level = 'Intermédio';
  String _format = 'Amigável';
  int _capacidade = 4;
  int _openSlots = 1;
  bool _aCriar = false;

  late Campo? _campo = widget.campo;
  bool? _campoAberto; // aberto na data/hora escolhida (null = a verificar)
  bool _outroLocal = false;

  late final _dateCtrl = TextEditingController(text: dataCampo(_date));
  late final _timeCtrl = TextEditingController(text: _formatTime(_time));
  final _localCtrl = TextEditingController();
  final _precoCtrl = TextEditingController(text: '8 €');

  @override
  void initState() {
    super.initState();
    _modalidades.then((lista) {
      if (!mounted || lista.isEmpty) return;
      setState(() {
        _lista = lista;
        if (!lista.any((m) => m.id == _modalidadeId)) _modalidadeId = lista.first.id;
        _aplicarFormato();
      });
    });
    if (_campo != null) {
      _sugerirPreco();
      _verificarCampo();
    }
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _timeCtrl.dispose();
    _localCtrl.dispose();
    _precoCtrl.dispose();
    super.dispose();
  }

  String get _nomeModalidade =>
      _lista.firstWhere((m) => m.id == _modalidadeId, orElse: () => _lista.first).nome;

  DateTime get _quando => DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  String _formatTime(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// Escolhe o primeiro formato de equipa do desporto e acerta as vagas.
  void _aplicarFormato([int? capacidade]) {
    final opcoes = formatosEquipa(_nomeModalidade);
    _capacidade = capacidade ?? opcoes.first.$2;
    _openSlots = _openSlots.clamp(1, _capacidade - 1);
    if (_campo != null) _sugerirPreco();
  }

  /// Preço por pessoa = 1h30 de campo dividido pelos jogadores.
  void _sugerirPreco() {
    final c = _campo;
    if (c == null) return;
    final porPessoa = c.precoHora <= 0 ? 0.0 : ((c.precoHora * 1.5 / _capacidade) * 2).ceil() / 2;
    _precoCtrl.text = euros(porPessoa);
  }

  /// Confirma na API se o campo escolhido está aberto à data/hora do jogo.
  Future<void> _verificarCampo() async {
    final c = _campo;
    if (c == null) return;
    setState(() => _campoAberto = null);
    try {
      final lista = await Api.campos(data: _quando);
      final atual = lista.where((x) => x.id == c.id).firstOrNull;
      if (mounted && _campo?.id == c.id) setState(() => _campoAberto = atual?.abertoNaData ?? true);
    } on ApiException {
      if (mounted) setState(() => _campoAberto = true);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateCtrl.text = dataCampo(picked);
    });
    _verificarCampo();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null) return;
    setState(() {
      _time = picked;
      _timeCtrl.text = _formatTime(picked);
    });
    _verificarCampo();
  }

  Future<void> _escolherCampo() async {
    final escolhido = await showModalBottomSheet<Campo>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EscolherCampo(modalidadeId: _modalidadeId, modalidade: _nomeModalidade, quando: _quando),
    );
    if (escolhido == null || !mounted) return;
    setState(() {
      _campo = escolhido;
      _campoAberto = escolhido.abertoNaData ?? true;
      _outroLocal = false;
      _sugerirPreco();
    });
  }

  Future<void> _criar() async {
    if (_campo == null && _localCtrl.text.trim().isEmpty) {
      showInfo(context, 'Escolhe um campo ou escreve o local do jogo.');
      return;
    }
    if (_campo != null && _campoAberto == false) {
      showInfo(context, '${_campo!.nome} está fechado a essa hora. Muda a hora ou escolhe outro campo.');
      return;
    }
    // "8 €" → 8.0 · "7,50" → 7.5
    final preco = double.tryParse(_precoCtrl.text.replaceAll(RegExp(r'[^0-9,.]'), '').replaceAll(',', '.')) ?? 0;
    setState(() => _aCriar = true);
    try {
      double? lat, lng;
      if (_campo == null) {
        // Converte o texto do "Local" em coordenadas (Nominatim), procurando
        // primeiro perto de ti. Se não encontrar, a API usa a tua posição.
        final eu = await Api.perfil();
        final sitio = await Localizacao.procurar(
          _localCtrl.text,
          perto: eu.latitude == null ? null : Local(eu.latitude!, eu.longitude!),
        );
        lat = sitio?.latitude;
        lng = sitio?.longitude;
      }
      final id = await Api.criarJogo(
        modalidadeId: _modalidadeId,
        dataHora: _quando,
        local: _campo?.nome ?? _localCtrl.text.trim(),
        nivel: _level,
        formato: _format,
        capacidade: _capacidade,
        vagasAbertas: _openSlots,
        preco: preco,
        latitude: lat,
        longitude: lng,
        campoId: _campo?.id,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => GameDetailScreen(jogoId: id)));
    } on ApiException catch (erro) {
      if (mounted) showInfo(context, erro.message);
    } finally {
      if (mounted) setState(() => _aCriar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final opcoesEquipa = formatosEquipa(_nomeModalidade);
    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        body: FillScrollView(
          padding: EdgeInsets.fromLTRB(20, topInset(context, 48), 20, 28 + bottomInset(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleIconButton(
                    semanticLabel: 'Voltar',
                    onPressed: () => Navigator.of(context).pop(),
                    child: const SvgIcon(AppIcon.back),
                  ),
                  const SizedBox(width: 12),
                  const ScreenTitle('Criar jogo'),
                ],
              ),
              const SizedBox(height: 16),
              FutureBuilder<List<Modalidade>>(
                future: _modalidades,
                builder: (context, snapshot) => AppDropdown<int>(
                  label: 'Desporto',
                  value: _lista.any((m) => m.id == _modalidadeId) ? _modalidadeId : _lista.first.id,
                  items: {for (final m in _lista) m.id: m.nome},
                  onChanged: (v) => setState(() {
                    _modalidadeId = v ?? _modalidadeId;
                    _aplicarFormato();
                  }),
                ),
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Equipas',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (nome, total) in opcoesEquipa)
                      ChoiceChip(
                        label: Text('$nome · $total'),
                        selected: _capacidade == total,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.white,
                        side: BorderSide(color: _capacidade == total ? AppColors.primary : AppColors.inputBorder),
                        labelStyle: AppText.body(
                          14,
                          weight: FontWeight.w600,
                          color: _capacidade == total ? AppColors.white : AppColors.ink,
                        ),
                        onSelected: (_) => setState(() => _aplicarFormato(total)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: 'Data',
                      controller: _dateCtrl,
                      weight: FontWeight.w600,
                      readOnly: true,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      label: 'Hora',
                      controller: _timeCtrl,
                      weight: FontWeight.w600,
                      readOnly: true,
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_outroLocal) ...[
                AppTextField(label: 'Local', controller: _localCtrl, weight: FontWeight.w600),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _escolherCampo,
                    icon: const Icon(Icons.stadium_outlined, size: 18),
                    label: const Text('Escolher um campo da lista'),
                  ),
                ),
              ] else ...[
                LabeledField(
                  label: 'Campo',
                  child: _CampoEscolhido(campo: _campo, aberto: _campoAberto, onTap: _escolherCampo),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _outroLocal = true;
                      _campo = null;
                    }),
                    child: const Text('Jogar noutro local'),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _ChoiceGroup(
                label: 'Nível',
                options: _levels,
                selected: _level,
                onSelected: (v) => setState(() => _level = v),
              ),
              const SizedBox(height: 16),
              _ChoiceGroup(
                label: 'Formato',
                options: _formats,
                selected: _format,
                onSelected: (v) => setState(() => _format = v),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 3,
                    child: LabeledField(
                      label: 'Vagas abertas',
                      child: FieldBox(
                        horizontalPadding: 4,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _StepperButton(
                              label: '−',
                              semanticLabel: 'Menos uma vaga',
                              onTap: _openSlots > 1 ? () => setState(() => _openSlots--) : null,
                            ),
                            Text('$_openSlots de $_capacidade', style: AppText.body(16, weight: FontWeight.w700)),
                            _StepperButton(
                              label: '+',
                              semanticLabel: 'Mais uma vaga',
                              onTap: _openSlots < _capacidade - 1 ? () => setState(() => _openSlots++) : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      label: 'Preço por pessoa',
                      controller: _precoCtrl,
                      weight: FontWeight.w600,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Spacer(),
              AppButton(label: _aCriar ? 'A criar…' : 'Criar jogo', onPressed: _aCriar ? null : _criar),
            ],
          ),
        ),
      ),
    );
  }
}

/// Caixa que mostra o campo escolhido (ou convida a escolher um).
class _CampoEscolhido extends StatelessWidget {
  const _CampoEscolhido({required this.campo, required this.aberto, required this.onTap});

  final Campo? campo;
  final bool? aberto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = campo;
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: c != null && aberto == false ? AppColors.danger : AppColors.inputBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.stadium_rounded, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: c == null
                    ? Text('Escolher campo', style: AppText.body(16, weight: FontWeight.w600, color: AppColors.primary))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.nome, style: AppText.body(16, weight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          if (aberto == null)
                            Text('A verificar horário…', style: AppText.body(13, color: AppColors.muted))
                          else
                            EstadoCampo(
                              aberto: aberto!,
                              texto: aberto! ? 'Aberto à hora do jogo' : 'Fechado à hora do jogo',
                            ),
                        ],
                      ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Folha com os campos do desporto, ordenados por distância, a dizer se
/// estão abertos à hora do jogo.
class _EscolherCampo extends StatefulWidget {
  const _EscolherCampo({required this.modalidadeId, required this.modalidade, required this.quando});

  final int modalidadeId;
  final String modalidade;
  final DateTime quando;

  @override
  State<_EscolherCampo> createState() => _EscolherCampoState();
}

class _EscolherCampoState extends State<_EscolherCampo> {
  late Future<List<Campo>> _campos = Api.campos(modalidadeId: widget.modalidadeId, data: widget.quando);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Row(
              children: [
                Expanded(child: Text('Campos de ${widget.modalidade}', style: AppText.display(20, weight: FontWeight.w600))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Para ${diaCurto(widget.quando).toLowerCase()} às ${hora(widget.quando)}',
                  style: AppText.body(14, color: AppColors.muted)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<Campo>>(
              future: _campos,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(() => _campos = Api.campos(modalidadeId: widget.modalidadeId, data: widget.quando)),
                      child: const Text('Não deu para carregar. Tentar de novo'),
                    ),
                  );
                }
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final lista = [...snap.data!]
                  ..sort((a, b) => (b.abertoNaData == true ? 1 : 0) - (a.abertoNaData == true ? 1 : 0));
                if (lista.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Ainda não há campos de ${widget.modalidade} registados.',
                          textAlign: TextAlign.center, style: AppText.body(15, color: AppColors.muted)),
                    ),
                  );
                }
                return ListView.separated(
                  controller: scroll,
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset(context)),
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _LinhaCampo(campo: lista[i], modalidade: widget.modalidade, onTap: () => Navigator.of(context).pop(lista[i])),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LinhaCampo extends StatelessWidget {
  const _LinhaCampo({required this.campo, required this.modalidade, required this.onTap});

  final Campo campo;
  final String modalidade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = campo;
    final aberto = c.abertoNaData ?? c.abertoAgora;
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: aberto ? 1 : 0.6,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)),
                  child: Icon(iconeModalidade(modalidade), color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(c.nome,
                                style: AppText.body(15, weight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          if (c.recomendado)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (c.distanciaKm != null) km(c.distanciaKm!),
                          c.tipo,
                          c.precoHora > 0 ? '${euros(c.precoHora)}/h' : 'Grátis',
                        ].join(' · '),
                        style: AppText.body(13, color: AppColors.muted),
                      ),
                      const SizedBox(height: 6),
                      EstadoCampo(aberto: aberto, texto: aberto ? 'Aberto à hora do jogo' : 'Fechado à hora do jogo'),
                    ],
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

class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: ChoiceTile(
                label: options[i],
                selected: options[i] == selected,
                onTap: () => onSelected(options[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.label, required this.semanticLabel, this.onTap});

  final String label;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Text(
                label,
                style: AppText.body(
                  20,
                  weight: FontWeight.w700,
                  color: onTap == null ? AppColors.muted : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
