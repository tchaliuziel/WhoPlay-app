import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icons.dart';

/// Barra de navegação inferior padrão (Material 3): seis destinos com
/// ícone e nome; o ativo fica com o ícone cheio e uma pílula verde clara.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const jogosIndex = 1;
  static const createIndex = 2;
  static const camposIndex = 4;

  final int currentIndex;
  final ValueChanged<int> onTap;


  static const _items = <(AppIcon, String)>[
    (AppIcon.home, 'Início'),
    (AppIcon.ball, 'Jogos'),
    (AppIcon.plus, 'Criar'),
    (AppIcon.users, 'Jogadores'),
    (AppIcon.mail, 'Campos'),
    (AppIcon.user, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final (i, (icone, nome)) in _items.indexed)
            NavigationDestination(
              tooltip: i == createIndex ? 'Criar jogo' : nome,
              label: nome,
              icon: Icon(switch (i) {
                jogosIndex => Icons.sports_soccer_outlined,
                createIndex => Icons.add_circle_outline_rounded,
                camposIndex => Icons.stadium_outlined,
                _ => iconData(icone),
              }),
              selectedIcon: Icon(switch (i) {
                jogosIndex => Icons.sports_soccer_rounded,
                camposIndex => Icons.stadium_rounded,
                _ => iconData(icone, cheio: true),
              }),
            ),
        ],
      ),
    );
  }
}
