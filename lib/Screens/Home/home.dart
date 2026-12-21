import 'package:blackhole/CustomWidgets/custom_physics.dart';
import 'package:blackhole/CustomWidgets/equalizer.dart';
import 'package:blackhole/CustomWidgets/gradient_containers.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/CustomWidgets/textinput_dialog.dart';
import 'package:blackhole/Helpers/backup_restore.dart';
import 'package:blackhole/Helpers/downloads_checker.dart';
import 'package:blackhole/Helpers/github.dart';
import 'package:blackhole/Helpers/update.dart';
import 'package:blackhole/Screens/Home/saavn.dart';
import 'package:blackhole/Screens/Library/library.dart';
import 'package:blackhole/Screens/Library/playlists.dart';
import 'package:blackhole/Screens/Search/search.dart';
import 'package:blackhole/Screens/Settings/new_settings_page.dart';
import 'package:blackhole/Services/ext_storage_provider.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class HomePage extends StatefulWidget {
  static void Function(int)? _tabSwitcher;

  static void switchTab(int index) {
    _tabSwitcher?.call(index);
  }

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ValueNotifier<int> _selectedIndex = ValueNotifier<int>(0);
  final ScrollController _scrollController = ScrollController();
  final PageController _pageController = PageController();

  bool checked = false;
  String? appVersion;
  String name =
      Hive.box('settings').get('name', defaultValue: 'Guest') as String;
  bool checkUpdate =
      Hive.box('settings').get('checkUpdate', defaultValue: false) as bool;
  bool autoBackup =
      Hive.box('settings').get('autoBackup', defaultValue: false) as bool;
  DateTime? backButtonPressTime;

  void callback() {
    if (mounted) setState(() {});
  }

  void _onItemTapped(int index) {
    _selectedIndex.value = index;
    _pageController.jumpToPage(index);
  }

  Future<bool> handleWillPop(BuildContext context) async {
    if (_selectedIndex.value != 0) {
      _onItemTapped(0);
      return false;
    }
    final now = DateTime.now();
    final expired = backButtonPressTime == null ||
        now.difference(backButtonPressTime!) > const Duration(seconds: 3);

    if (expired) {
      backButtonPressTime = now;
      ShowSnackBar().showSnackBar(
        context,
        AppLocalizations.of(context)!.exitConfirm,
        duration: const Duration(seconds: 2),
        noAction: true,
      );
      return false;
    }
    return true;
  }

  Widget checkVersion() {
    if (!checked) {
      checked = true;
      PackageInfo.fromPlatform().then((PackageInfo packageInfo) {
        appVersion = packageInfo.version;

        if (checkUpdate) {
          GitHub.getLatestVersion().then((String version) async {
            if (compareVersion(version, appVersion!)) {
              if (!mounted) return;
              ShowSnackBar().showSnackBar(
                context,
                AppLocalizations.of(context)!.updateAvailable,
                duration: const Duration(seconds: 15),
                action: SnackBarAction(
                  textColor: Theme.of(context).colorScheme.secondary,
                  label: AppLocalizations.of(context)!.update,
                  onPressed: () {
                    Navigator.pop(context);
                    launchUrl(
                      Uri.parse(
                        'https://github.com/Immortal4728/ECLIPSE/releases',
                      ),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
              );
            }
          });
        }
        if (autoBackup) {
          final List<String> checkedBoxes = [
            AppLocalizations.of(context)!.settings,
            AppLocalizations.of(context)!.downs,
            AppLocalizations.of(context)!.playlists,
          ];
          final List playlistNames = Hive.box('settings').get(
            'playlistNames',
            defaultValue: ['Favorite Songs'],
          ) as List;
          final Map<String, List> boxNames = {
            AppLocalizations.of(context)!.settings: ['settings'],
            AppLocalizations.of(context)!.cache: ['cache'],
            AppLocalizations.of(context)!.downs: ['downloads'],
            AppLocalizations.of(context)!.playlists: playlistNames,
          };
          final String autoBackPath = Hive.box('settings').get(
            'autoBackPath',
            defaultValue: '',
          ) as String;
          if (autoBackPath == '') {
            ExtStorageProvider.getExtStorage(
              dirName: 'Eclipse/Backups',
              writeAccess: true,
            ).then((value) {
              Hive.box('settings').put('autoBackPath', value);
              createBackup(
                context,
                checkedBoxes,
                boxNames,
                path: value,
                fileName: 'Eclipse_AutoBackup',
                showDialog: false,
              );
            });
          } else {
            createBackup(
              context,
              checkedBoxes,
              boxNames,
              path: autoBackPath,
              fileName: 'Eclipse_AutoBackup',
              showDialog: false,
            );
          }
        }
      });
      if (Hive.box('settings').get('proxyIp') == null) {
        Hive.box('settings').put('proxyIp', '103.47.67.134');
      }
      if (Hive.box('settings').get('proxyPort') == null) {
        Hive.box('settings').put('proxyPort', 8080);
      }
      downloadChecker();
    }
    return const SizedBox();
  }

  @override
  void initState() {
    super.initState();
    HomePage._tabSwitcher = _onItemTapped;
  }

  @override
  void dispose() {
    if (HomePage._tabSwitcher == _onItemTapped) {
      HomePage._tabSwitcher = null;
    }
    _pageController.dispose();
    _scrollController.dispose();
    _selectedIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool rotated = MediaQuery.of(context).size.height < screenWidth;

    return GradientContainer(
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.transparent,
        body: WillPopScope(
          onWillPop: () => handleWillPop(context),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                if (rotated)
                  ValueListenableBuilder<int>(
                    valueListenable: _selectedIndex,
                    builder: (context, indexValue, _) {
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: IntrinsicHeight(
                                child: NavigationRail(
                                  minWidth: 72.0,
                                  groupAlignment: 0.0,
                                  backgroundColor: EclipseColors.isDark(context)
                                      ? EclipseColors.navBg(context)
                                      : EclipseColors.cardElevated(context),
                                  selectedIndex: indexValue,
                                  onDestinationSelected: _onItemTapped,
                                  labelType: screenWidth > 950
                                      ? NavigationRailLabelType.all
                                      : NavigationRailLabelType.selected,
                                  selectedLabelTextStyle: TextStyle(
                                    color: EclipseColors.accent(context),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                  unselectedLabelTextStyle: TextStyle(
                                    color:
                                        EclipseColors.textSecondary(context),
                                    fontSize: 11,
                                  ),
                                  selectedIconTheme: IconThemeData(
                                    color: EclipseColors.accent(context),
                                  ),
                                  unselectedIconTheme: IconThemeData(
                                    color:
                                        EclipseColors.textSecondary(context),
                                  ),
                                  useIndicator: false,
                                  destinations: [
                                    NavigationRailDestination(
                                      icon: const Icon(Icons.home_outlined),
                                      selectedIcon:
                                          const Icon(Icons.home_rounded),
                                      label: Text(
                                        AppLocalizations.of(context)!.home,
                                      ),
                                    ),
                                    NavigationRailDestination(
                                      icon:
                                          const Icon(Icons.graphic_eq_rounded),
                                      label: Text(
                                        AppLocalizations.of(context)!.equalizer,
                                      ),
                                    ),
                                    NavigationRailDestination(
                                      icon: const Icon(
                                        Icons.queue_music_rounded,
                                      ),
                                      label: Text(
                                        AppLocalizations.of(context)!.playlists,
                                      ),
                                    ),
                                    NavigationRailDestination(
                                      icon: const Icon(
                                        Icons.library_music_outlined,
                                      ),
                                      selectedIcon: const Icon(
                                        Icons.library_music_rounded,
                                      ),
                                      label: Text(
                                        AppLocalizations.of(context)!.library,
                                      ),
                                    ),
                                    NavigationRailDestination(
                                      icon:
                                          const Icon(Icons.settings_outlined),
                                      selectedIcon:
                                          const Icon(Icons.settings_rounded),
                                      label: Text(
                                        AppLocalizations.of(context)!.settings,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: PageView(
                          physics: const CustomPhysics(),
                          onPageChanged: (indx) {
                            _selectedIndex.value = indx;
                          },
                          controller: _pageController,
                          children: [
                            // Tab 0: Home & Discovery
                            Stack(
                              children: [
                                checkVersion(),
                                NestedScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  controller: _scrollController,
                                  headerSliverBuilder: (context, _) {
                                    return [
                                      SliverToBoxAdapter(
                                        child: GestureDetector(
                                          onTap: () async {
                                            await showTextInputDialog(
                                              context: context,
                                              title: 'Name',
                                              initialText: name,
                                              keyboardType: TextInputType.name,
                                              onSubmitted: (value) {
                                                Hive.box('settings').put(
                                                  'name',
                                                  value.trim(),
                                                );
                                                name = value.trim();
                                                Navigator.pop(context);
                                              },
                                            );
                                            if (mounted) setState(() {});
                                          },
                                          child: ValueListenableBuilder(
                                            valueListenable:
                                                Hive.box('settings')
                                                    .listenable(),
                                            builder: (context, Box box, _) {
                                              final rawName =
                                                  box.get('name')?.toString() ??
                                                      '';
                                              final firstName = rawName
                                                      .trim()
                                                      .isEmpty
                                                  ? 'Guest'
                                                  : rawName
                                                      .trim()
                                                      .split(' ')
                                                      .first;
                                              return EclipseHeader(
                                                eyebrow: 'Listen Now',
                                                title: 'Hi There, $firstName',
                                                trailing: Container(
                                                  width: 38,
                                                  height: 38,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                    border: Border.all(
                                                      color: EclipseColors
                                                          .border(context),
                                                    ),
                                                  ),
                                                  clipBehavior: Clip.antiAlias,
                                                  child: Image.asset(
                                                    'assets/ic_launcher.png',
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      SliverAppBar(
                                        automaticallyImplyLeading: false,
                                        pinned: true,
                                        backgroundColor:
                                            EclipseColors.bg(context)
                                                .withOpacity(0.92),
                                        elevation: 0,
                                        toolbarHeight: 66,
                                        titleSpacing: 20,
                                        title: GestureDetector(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const SearchPage(
                                                query: '',
                                                fromHome: true,
                                                autofocus: true,
                                              ),
                                            ),
                                          ),
                                          child: Container(
                                            height: 48,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                            ),
                                            decoration: BoxDecoration(
                                              color: EclipseColors.cardElevated(
                                                context,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: EclipseColors.border(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  CupertinoIcons.search,
                                                  size: 19,
                                                  color: EclipseColors.accent(
                                                    context,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    AppLocalizations.of(
                                                      context,
                                                    )!
                                                        .searchText,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      color: EclipseColors
                                                          .textSecondary(
                                                        context,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ];
                                  },
                                  body: SaavnHomePage(),
                                ),
                              ],
                            ),
                            // Tab 1: Equalizer
                            const EqualizerPage(),
                            // Tab 2: Playlists
                            const PlaylistScreen(isTab: true),
                            // Tab 3: Library
                            const LibraryPage(),
                            // Tab 4: Settings (includes About)
                            NewSettingsPage(callback: callback),
                          ],
                        ),
                      ),
                      MiniPlayer(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: rotated
            ? null
            : ValueListenableBuilder<int>(
                valueListenable: _selectedIndex,
                builder: (context, indexValue, _) {
                  return Container(
                    decoration: BoxDecoration(
                      color: EclipseColors.isDark(context)
                          ? EclipseColors.navBg(context)
                          : EclipseColors.cardElevated(context),
                      border: Border(
                        top: BorderSide(
                          color: EclipseColors.border(context),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: SizedBox(
                        height: 64,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _NavTabItem(
                              icon: Icons.home_outlined,
                              activeIcon: Icons.home_rounded,
                              label: AppLocalizations.of(context)!.home,
                              active: indexValue == 0,
                              onTap: () => _onItemTapped(0),
                            ),
                            _NavTabItem(
                              icon: Icons.graphic_eq_rounded,
                              activeIcon: Icons.graphic_eq_rounded,
                              label: AppLocalizations.of(context)!.equalizer,
                              active: indexValue == 1,
                              onTap: () => _onItemTapped(1),
                            ),
                            _NavTabItem(
                              icon: Icons.queue_music_rounded,
                              activeIcon: Icons.queue_music_rounded,
                              label: AppLocalizations.of(context)!.playlists,
                              active: indexValue == 2,
                              onTap: () => _onItemTapped(2),
                            ),
                            _NavTabItem(
                              icon: Icons.library_music_outlined,
                              activeIcon: Icons.library_music_rounded,
                              label: AppLocalizations.of(context)!.library,
                              active: indexValue == 3,
                              onTap: () => _onItemTapped(3),
                            ),
                            _NavTabItem(
                              icon: Icons.settings_outlined,
                              activeIcon: Icons.settings_rounded,
                              label: AppLocalizations.of(context)!.settings,
                              active: indexValue == 4,
                              onTap: () => _onItemTapped(4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = EclipseColors.isDark(context);
    final color = active
        ? EclipseColors.accent(context)
        : EclipseColors.textSecondary(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: (isDark && active)
                    ? EclipseColors.cardSecondary(context)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(active ? activeIcon : icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
