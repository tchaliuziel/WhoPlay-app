import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/common.dart';

/// 10 Check-in por QR Code. Vai perguntando à API se o organizador já
/// validou e, quando valida, o ecrã passa sozinho a "Presença validada".
class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key, required this.jogo, required this.codigo});

  final Jogo jogo;

  /// Código único deste jogador neste jogo (coluna codigo_checkin).
  final String codigo;

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  Timer? _timer;

  /// "18:42" quando já foi validado.
  String? _validadoAs;

  @override
  void initState() {
    super.initState();
    _verificar();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _verificar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _verificar() async {
    try {
      final dados = await Api.codigoCheckin(widget.jogo.id);
      final em = dados['checkin_em'] as String?;
      if (!mounted || em == null) return;
      _timer?.cancel();
      setState(() => _validadoAs = em.length >= 16 ? em.substring(11, 16) : em);
    } catch (_) {
      // Sem rede: tenta outra vez daqui a 3 s.
    }
  }

  @override
  Widget build(BuildContext context) {
    final jogo = widget.jogo;
    final codigo = widget.codigo;
    final validado = _validadoAs != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Check-in')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + bottomInset(context)),
        children: [
          Text('${jogo.modalidade} · ${jogo.formato}',
              textAlign: TextAlign.center, style: AppText.body(14, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(dataMedia(jogo.dataHora), textAlign: TextAlign.center, style: AppText.display(22)),
          const SizedBox(height: 2),
          Text(jogo.localNome, textAlign: TextAlign.center, style: AppText.body(15, color: AppColors.muted)),
          const SizedBox(height: 24),
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: validado ? AppColors.primary : AppColors.border, width: validado ? 2.5 : 1),
              ),
              // Tamanho fixo: o QrImageView não pode medir-se sozinho.
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  children: [
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: validado ? 0.12 : 1,
                      child: QrImageView(
                        data: codigo,
                        size: 220,
                        padding: EdgeInsets.zero,
                        backgroundColor: AppColors.white,
                        semanticsLabel: 'QR Code de check-in',
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (validado)
                      Center(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.6, end: 1),
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutBack,
                          builder: (_, escala, filho) => Transform.scale(scale: escala, child: filho),
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, size: 72, color: AppColors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (validado) ...[
            Text('Presença validada', textAlign: TextAlign.center, style: AppText.display(22, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text('O organizador confirmou-te às $_validadoAs. Bom jogo!',
                textAlign: TextAlign.center, style: AppText.body(15, color: AppColors.muted)),
          ] else ...[
            Text('Código', textAlign: TextAlign.center, style: AppText.body(13, color: AppColors.muted)),
            SelectableText(
              codigo.substring(0, codigo.length < 8 ? codigo.length : 8).toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.body(20, weight: FontWeight.w600, letterSpacing: 0.6),
            ),
            const SizedBox(height: 14),
            Text(
              'Mostra este QR Code (ou o código) ao organizador para confirmar a tua presença.',
              textAlign: TextAlign.center,
              style: AppText.body(14, color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
                const SizedBox(width: 8),
                Text('À espera da validação…', style: AppText.body(13, color: AppColors.primary, weight: FontWeight.w600)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
