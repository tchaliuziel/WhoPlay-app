
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/models.dart';
import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/ilustracoes.dart';

class ScanCheckInScreen extends StatefulWidget {
  const ScanCheckInScreen({
    super.key,
    required this.jogoId,
  });

  final int jogoId;

  @override
  State<ScanCheckInScreen> createState() => _ScanCheckInScreenState();
}

class _ScanCheckInScreenState extends State<ScanCheckInScreen> {
  final MobileScannerController _controller =
      MobileScannerController();

  bool _aProcessar = false;
  bool _confirmado = false;
  String? _mensagem;
  bool _sucesso = false;
  String? _nomeValidado;
  String? _ultimoLido;
  DateTime _lidoEm = DateTime(2000);
  List<Presenca>? _presencas;

  @override
  void initState() {
    super.initState();
    _carregarPresencas();
  }

  Future<void> _carregarPresencas() async {
    try {
      final lista = await Api.presencas(widget.jogoId);
      // O organizador não tem QR Code: só entram os participantes.
      if (mounted) setState(() => _presencas = lista.where((p) => !p.organizador).toList());
    } catch (_) {
      if (mounted) setState(() => _presencas ??= const []);
    }
  }

  Future<void> _lerCodigo(BarcodeCapture capture) async {
    final codigo = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .firstWhere(
          (value) => value != null && value.isNotEmpty,
          orElse: () => null,
        );

    if (codigo == null) return;
    // A câmara lê o mesmo QR várias vezes por segundo: ignora repetições.
    final agora = DateTime.now();
    if (codigo == _ultimoLido && agora.difference(_lidoEm) < const Duration(seconds: 4)) return;
    _ultimoLido = codigo;
    _lidoEm = agora;
    await _validar(codigo);
  }

  /// Plano B quando não há câmara: escrever o código mostrado por baixo do QR.
  Future<void> _escreverCodigo() async {
    final controlador = TextEditingController();
    final codigo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Escrever o código', style: AppText.display(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pede ao participante o código de 8 caracteres que aparece por baixo do QR Code.',
              style: AppText.body(14, color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            FieldBox(
              child: TextField(
                controller: controlador,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                cursorColor: AppColors.primary,
                style: AppText.body(18, weight: FontWeight.w700, letterSpacing: 2),
                decoration: const InputDecoration.collapsed(hintText: 'EX.: 24711FB8'),
                onSubmitted: (v) => Navigator.of(context).pop(v),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton.small(label: 'Cancelar', outlined: true, onPressed: () => Navigator.of(context).pop()),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton.small(label: 'Validar', onPressed: () => Navigator.of(context).pop(controlador.text)),
              ),
            ],
          ),
        ],
      ),
    );
    controlador.dispose();
    final limpo = codigo?.trim() ?? '';
    if (limpo.isEmpty) return;
    await _validar(limpo);
  }

  Future<void> _validar(String codigo) async {
    if (_aProcessar || _confirmado) return;

    setState(() {
      _aProcessar = true;
      _mensagem = 'A validar presença...';
    });

    try {
      await _controller.stop();
    } catch (_) {}

    try {
      final resultado = await Api.confirmarCheckin(codigo);

      if (!mounted) return;

      setState(() {
        _confirmado = true;
        _sucesso = true;
        _nomeValidado = resultado['nome'] as String?;
        _mensagem = null;
      });
      await _carregarPresencas();
      // Volta sozinho à câmara para ler o próximo QR Code.
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      if (mounted && _confirmado) await _voltarAoScanner();
    } on ApiException catch (erro) {
      if (!mounted) return;

      setState(() {
        _sucesso = false;
        _mensagem = erro.message;
      });

      await _reiniciarCamara();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _sucesso = false;
        _mensagem = 'Ocorreu um erro ao validar o QR Code.';
      });

      await _reiniciarCamara();
    } finally {
      if (mounted) {
        setState(() {
          _aProcessar = false;
        });
      }
    }
  }

  Future<void> _voltarAoScanner() async {
    setState(() {
      _mensagem = null;
      _sucesso = false;
      _confirmado = false;
    });

    await _reiniciarCamara();
  }

  /// Sem câmara (ex.: permissão negada) o start() falha — não faz mal.
  Future<void> _reiniciarCamara() async {
    try {
      await _controller.start();
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        backgroundColor: AppColors.night,
        appBar: AppBar(
          backgroundColor: AppColors.night,
          foregroundColor: AppColors.white,
          title: Text(
            'Validar presença',
            style: AppText.display(
              21,
              color: AppColors.white,
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Aponta a câmara para o QR Code do participante.',
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    15,
                    color: AppColors.softText,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 260,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: _confirmado
                        ? _resultado()
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              MobileScanner(
                                controller: _controller,
                                onDetect: _lerCodigo,
                                errorBuilder: (context, erro) => _SemCamara(
                                  semPermissao: erro.errorCode == MobileScannerErrorCode.permissionDenied,
                                ),
                              ),
                              if (_aProcessar)
                                Container(
                                  color: Colors.black54,
                                  alignment: Alignment.center,
                                  child:
                                      const CircularProgressIndicator(),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_mensagem != null) ...[
                  Text(
                    _mensagem!,
                    textAlign: TextAlign.center,
                    style: AppText.body(
                      15,
                      color: _sucesso
                          ? AppColors.lime
                          : AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                AppButton(
                  label: 'Escrever o código',
                  outlined: true,
                  foreground: AppColors.white,
                  onPressed: _aProcessar || _confirmado ? null : _escreverCodigo,
                ),
                const SizedBox(height: 16),
                Expanded(child: _ListaPresencas(presencas: _presencas)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultado() {
    return Container(
      color: AppColors.nightLight,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgIcon(
            _sucesso ? AppIcon.checkCircle : AppIcon.alert,
            color: _sucesso ? AppColors.lime : Colors.redAccent,
            size: 76,
            strokeWidth: 1.6,
          ),
          const SizedBox(height: 18),
          Text(
            _sucesso
                ? (_nomeValidado == null ? 'Presença validada!' : '$_nomeValidado validado!')
                : 'Não foi possível validar',
            textAlign: TextAlign.center,
            style: AppText.display(
              22,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Quem já foi validado (em cima, com o visto) e quem ainda falta.
class _ListaPresencas extends StatelessWidget {
  const _ListaPresencas({required this.presencas});

  final List<Presenca>? presencas;

  @override
  Widget build(BuildContext context) {
    final lista = presencas;
    if (lista == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.lime));
    }
    final validados = lista.where((p) => p.validado).toList();
    final faltam = lista.where((p) => !p.validado).toList();
    return Container(
      decoration: BoxDecoration(color: AppColors.nightLight, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Validados', style: AppText.body(16, weight: FontWeight.w600, color: AppColors.white)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(20)),
                  child: Text('${validados.length} de ${lista.length}',
                      style: AppText.body(13, weight: FontWeight.w600, color: AppColors.night)),
                ),
              ],
            ),
          ),
          if (validados.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text('Ainda ninguém foi validado.', style: AppText.body(14, color: AppColors.softText)),
            ),
          for (final p in validados) _LinhaPresenca(p),
          if (faltam.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text('Por validar · ${faltam.length}',
                  style: AppText.body(13, weight: FontWeight.w600, color: AppColors.softText)),
            ),
            for (final p in faltam) _LinhaPresenca(p),
          ],
        ],
      ),
    );
  }
}

class _LinhaPresenca extends StatelessWidget {
  const _LinhaPresenca(this.p);

  final Presenca p;

  @override
  Widget build(BuildContext context) {
    final hora = p.validadoEm != null && p.validadoEm!.length >= 16 ? p.validadoEm!.substring(11, 16) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Opacity(opacity: p.validado ? 1 : 0.55, child: FaceAvatar(p.nome, size: 34)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              p.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body(15, color: p.validado ? AppColors.white : AppColors.softText),
            ),
          ),
          if (p.validado) ...[
            if (hora != null) Text(hora, style: AppText.body(13, color: AppColors.softText)),
            const SizedBox(width: 8),
            const Icon(Icons.check_circle_rounded, color: AppColors.lime, size: 22),
          ] else
            const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.softText, size: 22),
        ],
      ),
    );
  }
}

/// Mostrado quando a câmara não está disponível.
class _SemCamara extends StatelessWidget {
  const _SemCamara({required this.semPermissao});

  final bool semPermissao;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.nightLight,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SvgIcon(AppIcon.scan, size: 48, color: AppColors.softText, strokeWidth: 1.6),
            const SizedBox(height: 14),
            Text(
              semPermissao ? 'Sem acesso à câmara' : 'Câmara indisponível',
              textAlign: TextAlign.center,
              style: AppText.body(17, weight: FontWeight.w700, color: AppColors.white),
            ),
            const SizedBox(height: 6),
            Text(
              semPermissao
                  ? 'Autoriza a câmara nas definições do browser ou do telemóvel, ou usa "Escrever o código".'
                  : 'Usa "Escrever o código" para validar a presença.',
              textAlign: TextAlign.center,
              style: AppText.body(14, color: AppColors.softText, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
