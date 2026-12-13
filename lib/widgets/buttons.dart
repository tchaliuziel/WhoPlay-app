import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Botão principal (verde) ou contornado, como no mockup.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.height = 52,
    this.radius = 12,
    this.fontSize = 16,
    this.foreground,
    this.expand = true,
    this.horizontalPadding = 0,
  });

  /// Botão pequeno usado nos cartões (44px, raio 12, 15px).
  const AppButton.small({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.foreground,
  })  : height = 44,
        radius = 10,
        fontSize = 14,
        expand = true,
        horizontalPadding = 0;

  /// Botão em forma de pílula (ex.: "Editar").
  const AppButton.pill({
    super.key,
    required this.label,
    required this.onPressed,
    this.foreground,
  })  : outlined = true,
        height = 40,
        radius = 20,
        fontSize = 14,
        expand = false,
        horizontalPadding = 18;

  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final double height;
  final double radius;
  final double fontSize;
  final Color? foreground;
  final bool expand;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? (outlined ? AppColors.ink : AppColors.white);
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: Material(
        color: outlined ? Colors.transparent : AppColors.primary,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: outlined ? const BorderSide(color: AppColors.inputBorder) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                style: AppText.body(fontSize, weight: FontWeight.w600, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo de 44px (voltar / fechar).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.background = AppColors.white,
    this.bordered = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color background;
  final bool bordered;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: bordered ? const BorderSide(color: AppColors.border) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );
  }
}

/// Botão principal: retângulo verde cheio com o texto ao centro, como nas
/// apps habituais. Mostra um indicador enquanto `aCarregar`.
class CtaButton extends StatelessWidget {
  const CtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.aCarregar = false,
    this.cor = AppColors.primary,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool aCarregar;
  final Color cor;

  /// Informação extra à direita do texto (ex.: "1 vaga").
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton(
        onPressed: aCarregar ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: cor,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: cor.withValues(alpha: aCarregar ? 0.85 : 0.45),
          disabledForegroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: AppText.body(16, weight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: aCarregar
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  if (trailing != null) ...[
                    const SizedBox(width: 10),
                    trailing!,
                  ],
                ],
              ),
      ),
    );
  }
}
