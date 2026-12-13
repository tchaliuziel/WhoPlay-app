
import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav.dart';
import 'campos_screen.dart';
import 'create_game_screen.dart';
import 'find_players_screen.dart';
import 'home_screen.dart';
import 'invites_screen.dart';
import 'jogos_screen.dart';
import 'map_screen.dart';
import 'profile_screen.dart';

/// Navegação principal do WhoPlay:
/// Início, Jogos, Criar, Jogadores e Perfil.
/// Campos passa a ser um separador dentro de Jogos.
/// Os convites abrem-se pelo sino do Início.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.initialTab = homeTab,
  });

  static const homeTab = 0;
  static const jogosTab = 1;
  static const createTab = 2;
  static const exploreTab = 3;
  static const profileTab = 4;

  final int initialTab;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  int _homeVersion = 0;
  int _jogosVersion = 0;
  int _profileVersion = 0;
  int _convitesPorVer = 0;

  static const _stackIndex = {
    HomeShell.homeTab: 0,
    HomeShell.jogosTab: 1,
    HomeShell.exploreTab: 2,
    HomeShell.profileTab: 3,
  };

  @override
  void initState() {
    super.initState();
    _contarConvites();
  }

  Future<void> _contarConvites() async {
    try {
      final convites = await Api.convites();
      final n = convites.recebidos
          .where((c) => c.estado == 'pendente')
          .length;

      if (mounted) {
        setState(() => _convitesPorVer = n);
      }
    } catch (_) {
      // Sem ligação: a barra fica simplesmente sem número.
    }
  }

  void _onNavTap(int index) {
    if (index == AppBottomNav.createIndex) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => const CreateGameScreen(),
            ),
          )
          .then((_) {
        if (mounted) {
          _openTab(HomeShell.homeTab);
        }
      });
      return;
    }

    _openTab(index);
  }

  void _openTab(int index) {
    setState(() {
      if (index == HomeShell.homeTab && _tab != index) {
        _homeVersion++;
      }

      if (index == HomeShell.jogosTab) {
        _jogosVersion++;
      }

      if (index == HomeShell.profileTab) {
        _profileVersion++;
      }

      _tab = index;
    });
  }

  void _abrirConvites() {
    setState(() => _convitesPorVer = 0);

    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: InvitesScreen(comVoltar: true),
            ),
          ),
        )
        .then((_) => _contarConvites());
  }

  void _abrirJogos() {
    _openTab(HomeShell.jogosTab);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: AppTheme.darkStatusIcons,
      child: Scaffold(
        body: IndexedStack(
          index: _stackIndex[_tab]!,
          children: [
            // INÍCIO
            HomeScreen(
              key: ValueKey('inicio_$_homeVersion'),
              onVerJogadores: () {
                _openTab(HomeShell.exploreTab);
              },
              onVerJogos: _abrirJogos,
              onVerConvites: _abrirConvites,
              onVerPerfil: () {
                _openTab(HomeShell.profileTab);
              },
              onCriar: () {
                _onNavTap(AppBottomNav.createIndex);
              },
              convitesPorVer: _convitesPorVer,
            ),

            // JOGOS + CAMPOS
            _SectionTabs(
              key: ValueKey('jogos_$_jogosVersion'),
              tabs: const ['Jogos', 'Campos'],
              children: const [
                JogosScreen(),
                CamposScreen(),
              ],
            ),

            // JOGADORES: DESCOBRIR + MAPA
            _SectionTabs(
              key: const ValueKey('explorar'),
              tabs: const ['Descobrir', 'Mapa'],
              children: [
                FindPlayersScreen(
                  onInviteSent: () {},
                ),
                const MapScreen(),
              ],
            ),

            // PERFIL
            ProfileScreen(
              key: ValueKey(_profileVersion),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _tab,
          onTap: _onNavTap,
        ),
      ),
    );
  }
}

/// Agrupa ecrãs relacionados através de separadores internos.
class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    super.key,
    required this.tabs,
    required this.children,
  });

  final List<String> tabs;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              bottom: false,
              child: TabBar(
                tabs: [
                  for (final tab in tabs)
                    Tab(text: tab),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final child in children)
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: child,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
