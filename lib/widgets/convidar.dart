import 'package:flutter/material.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'animacoes.dart';
import 'app_icons.dart';

/// Botão "Convidar" que envia o convite e se transforma:
/// texto → círculo a carregar → verde-lima com "Enviado".
class InviteButton extends StatefulWidget {
  const InviteButton({
    super.key,
    required this.jogador,
    required this.modalidadeId,
    this.grande = false,
    this.rotulo,
    this.onEnviado,
  });

  final Jogador jogador;
  final int modalidadeId;

  /// Versão de ecrã inteiro (56px) em vez da compacta dos cartões.
  final bool grande;
  final String? rotulo;
  final VoidCallback? onEnviado;

  @override
  State<InviteButton> createState() => _InviteButtonState();
}

enum _Estado { normal, aEnviar, enviado }

class _InviteButtonState extends State<InviteButton> {
  _Estado _estado = _Estado.normal;

  Future<void> _enviar() async {
    if (_estado != _Estado.normal) return;
    setState(() => _estado = _Estado.aEnviar);
    try {
      await Api.enviarConvite(
        jogadorId: widget.jogador.id,
        modalidadeId: widget.modalidadeId,
        dataHora: inicioConvite(widget.jogador.disponivelHoje),
      );
      if (!mounted) return;
      setState(() => _estado = _Estado.enviado);
      showToast(context, 'Convite enviado a ${widget.jogador.nome}', nome: widget.jogador.nome);
      widget.onEnviado?.call();
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() => _estado = _Estado.normal);
      showToast(context, erro.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _estado = _Estado.normal);
      showToast(context, 'Não foi possível enviar o convite.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.grande;
    final altura = g ? 52.0 : 36.0;
    final enviado = _estado == _Estado.enviado;
    final aEnviar = _estado == _Estado.aEnviar;

    final Widget conteudo = switch (_estado) {
      _Estado.aEnviar => SizedBox(
          key: const ValueKey('a'),
          width: g ? 22 : 16,
          height: g ? 22 : 16,
          child: const CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white),
        ),
      _Estado.enviado => Row(
          key: const ValueKey('e'),
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgIcon(AppIcon.check, size: g ? 20 : 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(g ? 'Convite enviado' : 'Enviado',
                style: AppText.body(g ? 16 : 13, weight: FontWeight.w600, color: AppColors.primary)),
          ],
        ),
      _Estado.normal => Row(
          key: const ValueKey('n'),
          mainAxisSize: MainAxisSize.min,
          children: [
            if (g) ...[
              const SvgIcon(AppIcon.send, size: 20, color: AppColors.white),
              const SizedBox(width: 8),
            ],
            Text(widget.rotulo ?? 'Convidar',
                style: AppText.body(g ? 16 : 13, weight: FontWeight.w600, color: AppColors.white)),
          ],
        ),
    };

    return Semantics(
      button: true,
      label: enviado ? 'Convite enviado' : (widget.rotulo ?? 'Convidar ${widget.jogador.nome}'),
      child: Pressable(
        onTap: _estado == _Estado.normal ? _enviar : null,
        child: LayoutBuilder(
          builder: (context, c) => Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: altura,
              width: aEnviar ? altura : c.maxWidth,
              decoration: BoxDecoration(
                color: enviado ? AppColors.primarySoft : AppColors.primary,
                borderRadius: BorderRadius.circular(g ? 12 : 10),
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: conteudo,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
