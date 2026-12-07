import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.body(14, weight: FontWeight.w500));
}

/// Caixa branca de 52px com contorno, base de todos os campos.
class FieldBox extends StatelessWidget {
  const FieldBox({super.key, required this.child, this.horizontalPadding = 16});

  final Widget child;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      alignment: Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [FieldLabel(label), const SizedBox(height: 6), child],
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.initialValue,
    this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.weight = FontWeight.w500,
    this.readOnly = false,
    this.onTap,
  });

  final String label;
  final String? initialValue;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final FontWeight weight;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: FieldBox(
        child: TextFormField(
          initialValue: controller == null ? initialValue : null,
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          readOnly: readOnly,
          onTap: onTap,
          cursorColor: AppColors.primary,
          style: AppText.body(15, weight: FontWeight.w400),
          decoration: const InputDecoration.collapsed(hintText: null),
        ),
      ),
    );
  }
}

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: FieldBox(
        horizontalPadding: 12,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            borderRadius: BorderRadius.circular(12),
            dropdownColor: AppColors.white,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.ink),
            style: AppText.body(15),
            items: [
              for (final e in items.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

/// Campo alto (58px) com ícone à esquerda; ganha contorno verde e brilho
/// quando está em foco. Com `password: true` mostra o botão do olho.
class IconTextField extends StatefulWidget {
  const IconTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.password = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String hint;
  final AppIcon icon;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  State<IconTextField> createState() => _IconTextFieldState();
}

class _IconTextFieldState extends State<IconTextField> {
  final _foco = FocusNode();
  bool _escondido = true;

  @override
  void initState() {
    super.initState();
    _foco.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focado = _foco.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: focado ? AppColors.primary : AppColors.inputBorder, width: focado ? 1.5 : 1),
      ),
      padding: const EdgeInsets.only(left: 14, right: 4),
      child: Row(
        children: [
          SvgIcon(widget.icon, size: 20, color: focado ? AppColors.primary : AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _foco,
              obscureText: widget.password && _escondido,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              autofillHints: widget.autofillHints,
              style: AppText.body(15),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: widget.hint,
                filled: false,
                hintStyle: AppText.body(15, color: AppColors.muted),
              ),
            ),
          ),
          if (widget.password)
            IconButton(
              tooltip: _escondido ? 'Mostrar palavra-passe' : 'Esconder palavra-passe',
              onPressed: () => setState(() => _escondido = !_escondido),
              icon: SvgIcon(_escondido ? AppIcon.eye : AppIcon.eyeOff, size: 20, color: AppColors.muted),
            ),
        ],
      ),
    );
  }
}
