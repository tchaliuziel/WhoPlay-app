import 'package:flutter/material.dart';

/// Ícones da app. Usamos os ícones Material (versão arredondada/contorno),
/// os mesmos que as pessoas já conhecem de outras apps — sem desenhos
/// próprios.
enum AppIcon {
  users,
  pin,
  plus,
  bell,
  user,
  check,
  clock,
  back,
  star,
  close,
  calendar,
  refresh,
  history,
  trophy,
  checkCircle,
  trendUp,
  alert,
  scan,
  ball,
  home,
  mail,
  lock,
  eye,
  eyeOff,
  send,
  filter,
  qr,
  arrowRight,
  info,
  euro,
  chevronRight,
}

const _contorno = <AppIcon, IconData>{
  AppIcon.users: Icons.group_outlined,
  AppIcon.pin: Icons.place_outlined,
  AppIcon.plus: Icons.add_rounded,
  AppIcon.bell: Icons.notifications_none_rounded,
  AppIcon.user: Icons.person_outline_rounded,
  AppIcon.check: Icons.check_rounded,
  AppIcon.clock: Icons.schedule_rounded,
  AppIcon.back: Icons.arrow_back_rounded,
  AppIcon.star: Icons.star_rounded,
  AppIcon.close: Icons.close_rounded,
  AppIcon.calendar: Icons.calendar_today_outlined,
  AppIcon.refresh: Icons.refresh_rounded,
  AppIcon.history: Icons.history_rounded,
  AppIcon.trophy: Icons.emoji_events_outlined,
  AppIcon.checkCircle: Icons.check_circle_outline_rounded,
  AppIcon.trendUp: Icons.trending_up_rounded,
  AppIcon.alert: Icons.error_outline_rounded,
  AppIcon.scan: Icons.qr_code_scanner_rounded,
  AppIcon.ball: Icons.sports_tennis_rounded,
  AppIcon.home: Icons.home_outlined,
  AppIcon.mail: Icons.mail_outline_rounded,
  AppIcon.lock: Icons.lock_outline_rounded,
  AppIcon.eye: Icons.visibility_outlined,
  AppIcon.eyeOff: Icons.visibility_off_outlined,
  AppIcon.send: Icons.person_add_alt_outlined,
  AppIcon.filter: Icons.tune_rounded,
  AppIcon.qr: Icons.qr_code_2_rounded,
  AppIcon.arrowRight: Icons.arrow_forward_rounded,
  AppIcon.info: Icons.info_outline_rounded,
  AppIcon.euro: Icons.euro_rounded,
  AppIcon.chevronRight: Icons.chevron_right_rounded,
};

/// Versões cheias, para o destino ativo da barra de navegação.
const _cheio = <AppIcon, IconData>{
  AppIcon.home: Icons.home_rounded,
  AppIcon.users: Icons.group_rounded,
  AppIcon.mail: Icons.mail_rounded,
  AppIcon.user: Icons.person_rounded,
  AppIcon.bell: Icons.notifications_rounded,
  AppIcon.calendar: Icons.calendar_today_rounded,
};

IconData iconData(AppIcon icon, {bool cheio = false}) =>
    (cheio ? _cheio[icon] : null) ?? _contorno[icon]!;

/// Ícone da modalidade (ténis/padel, futebol, corrida…).
IconData iconeModalidade(String modalidade) {
  final m = modalidade.toLowerCase();
  if (m.contains('fut')) return Icons.sports_soccer_rounded;
  if (m.contains('basq')) return Icons.sports_basketball_rounded;
  if (m.contains('vol')) return Icons.sports_volleyball_rounded;
  if (m.contains('corr') || m.contains('run')) return Icons.directions_run_rounded;
  return Icons.sports_tennis_rounded;
}

/// Mantém o nome antigo para não mexer em todos os ecrãs; desenha um
/// ícone Material normal. `strokeWidth` é ignorado.
class SvgIcon extends StatelessWidget {
  const SvgIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color = const Color(0xFF10201A),
    this.strokeWidth = 2,
    this.cheio = false,
  });

  final AppIcon icon;
  final double size;
  final Color color;
  final double strokeWidth;
  final bool cheio;

  @override
  Widget build(BuildContext context) => Icon(iconData(icon, cheio: cheio), size: size, color: color);
}
