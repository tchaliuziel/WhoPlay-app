import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/buttons.dart';
import '../widgets/common.dart';

/// 10 Check-in por QR Code
class CheckInScreen extends StatelessWidget {
  const CheckInScreen({super.key, required this.jogo, required this.codigo});

  final Jogo jogo;

  /// Código único deste jogador neste jogo (coluna codigo_checkin).
  final String codigo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in')),
      body: FillScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset(context)),
        child: Column(
          children: [
            Text('${jogo.modalidade} · ${jogo.formato}', style: AppText.body(14, color: AppColors.muted)),
            const SizedBox(height: 4),
            Text(dataMedia(jogo.dataHora), textAlign: TextAlign.center, style: AppText.display(22)),
            const SizedBox(height: 2),
            Text(jogo.localNome, style: AppText.body(15, color: AppColors.muted)),
            const SizedBox(height: 28),
            SurfaceCard(
              padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 16),
            Text('Código', style: AppText.body(13, color: AppColors.muted)),
            SelectableText(
              codigo.substring(0, codigo.length < 8 ? codigo.length : 8).toUpperCase(),
              style: AppText.body(20, weight: FontWeight.w600, letterSpacing: 0.6),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                'Mostra este QR Code (ou o código) ao organizador para confirmar a tua presença.',
                textAlign: TextAlign.center,
                style: AppText.body(14, color: AppColors.muted, height: 1.45),
              ),
            ),
            const SizedBox(height: 24),
            const Spacer(),
            AppButton(
              label: 'Guardar QR Code',
              outlined: true,
              onPressed: () => showInfo(context, 'QR Code guardado.'),
            ),
          ],
        ),
      ),
    );
  }
}
