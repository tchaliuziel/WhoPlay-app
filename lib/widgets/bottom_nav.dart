import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_icons.dart';

/// Barra de navegação inferior padrão (Material 3): cinco destinos com
/// ícone e nome; o ativo fica com o ícone cheio e uma pílula verde clara.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.convitesPorVer = 0,
  });

  static const createIndex = 2;

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Número em "Convites" (0 esconde).
  final int convitesPorVer;

  static const _items = <(AppIcon, String)>[
    (AppIcon.home, 'Início'),
    (AppIcon.users, 'Jogadores'),
    (AppIcon.plus, 'Criar'),
    (AppIcon.mail, 'Convites'),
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
              icon: _comNumero(i, Icon(i == createIndex ? Icons.add_circle_outline_rounded : iconData(icone))),
              selectedIcon: _comNumero(i, Icon(iconData(icone, cheio: true))),
            ),
        ],
      ),
    );
  }

  Widget _comNumero(int index, Widget icon) {
    if (index != 3 || convitesPorVer <= 0) return icon;
    return Badge(
      backgroundColor: AppColors.danger,
      label: Text(convitesPorVer > 9 ? '9+' : '$convitesPorVer'),
      child: icon,
    );
  }
}
