import 'package:blackhole/CustomWidgets/collage.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/CustomWidgets/textinput_dialog.dart';
import 'package:blackhole/Helpers/import_export_playlist.dart';
import 'package:blackhole/Screens/Library/import.dart';
import 'package:blackhole/Screens/Library/liked.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logging/logging.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

class PlaylistScreen extends StatefulWidget {
  final bool isTab;
  const PlaylistScreen({super.key, this.isTab = false});

  @override
  _PlaylistScreenState createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  final Box settingsBox = Hive.box('settings');
  List playlistNames =
      Hive.box('settings').get('playlistNames')?.toList() as List? ??
          ['Favorite Songs'];
  Map playlistDetails =
      Hive.box('settings').get('playlistDetails', defaultValue: {}) as Map;

  Future<void> _createPlaylist() async {
    await showTextInputDialog(
      context: context,
      title: AppLocalizations.of(context)!.createNewPlaylist,
      initialText: '',
      keyboardType: TextInputType.name,
      onSubmitted: (String value) async {
        final RegExp avoid = RegExp(r'[\.\\\*\:\"\?#/;\|]');
        value = value.replaceAll(avoid, '').replaceAll('  ', ' ').trim();
        if (value.isEmpty) {
          value = 'Playlist ${playlistNames.length}';
        }
        while (playlistNames.contains(value) || await Hive.boxExists(value)) {
          value = '$value (1)';
        }
        playlistNames.add(value);
        await settingsBox.put('playlistNames', playlistNames);
        if (!mounted) return;
        Navigator.pop(context);
      },
    );
  }

  Future<void> _mergePlaylists() async {
    final List<int> checked = [];
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStt) {
            return AlertDialog(
              backgroundColor: EclipseColors.cardElevated(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                AppLocalizations.of(context)!.mergePlaylists,
                style: TextStyle(color: EclipseColors.textPrimary(context)),
              ),
              content: SizedBox(
                width: 420,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: playlistNames.length,
                  itemBuilder: (context, index) {
                    final String name = playlistNames[index].toString();
                    final String showName = playlistDetails.containsKey(name)
                        ? playlistDetails[name]['name']?.toString() ?? name
                        : name;
                    return CheckboxListTile(
                      activeColor: EclipseColors.primary,
                      value: checked.contains(index),
                      onChanged: (value) {
                        if (value ?? false) {
                          checked.add(index);
                        } else {
                          checked.remove(index);
                        }
                        setStt(() {});
                      },
                      title: Text(showName, overflow: TextOverflow.ellipsis),
                      subtitle: playlistDetails[name] == null ||
                              playlistDetails[name]['count'] == null ||
                              playlistDetails[name]['count'] == 0
                          ? null
                          : Text(
                              '${playlistDetails[name]['count']} ${AppLocalizations.of(context)!.songs}',
                            ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EclipseColors.primaryCta(context),
                    foregroundColor: EclipseColors.onPrimaryCta(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () async {
                    try {
                      final List<String> playlistsToMerge = checked
                          .map((int e) => playlistNames[e].toString())
                          .toList();
                      if (playlistsToMerge.contains('Favorite Songs')) {
                        playlistsToMerge.remove('Favorite Songs');
                        playlistsToMerge.insert(0, 'Favorite Songs');
                      }
                      if (playlistsToMerge.length > 1) {
                        final finalMap = {};
                        for (final String playlistName
                            in playlistsToMerge.sublist(1)) {
                          try {
                            final Box playlistBox =
                                await Hive.openBox(playlistName);
                            finalMap.addAll(playlistBox.toMap());
                            playlistDetails.remove(playlistName);
                            playlistNames.remove(playlistName);
                            await playlistBox.deleteFromDisk();
                          } catch (e) {
                            Logger.root.severe(
                              'Error merging $playlistName: $e',
                            );
                          }
                        }
                        final Box finalPlaylistBox =
                            await Hive.openBox(playlistsToMerge.first);
                        await finalPlaylistBox.putAll(finalMap);
                        await settingsBox.put(
                          'playlistDetails',
                          playlistDetails,
                        );
                        await settingsBox.put('playlistNames', playlistNames);
                      }
                    } catch (e) {
                      Logger.root.severe('Error merging playlists: $e');
                      ShowSnackBar().showSnackBar(context, 'Error: $e');
                    }
                    if (!mounted) return;
                    Navigator.pop(context);
                  },
                  child: Text(AppLocalizations.of(context)!.ok),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!playlistNames.contains('Favorite Songs')) {
      playlistNames.insert(0, 'Favorite Songs');
      settingsBox.put('playlistNames', playlistNames);
    }

    final body = SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          EclipseHeader(
            eyebrow: 'Your Collection',
            title: AppLocalizations.of(context)!.playlists,
            leading: widget.isTab
                ? null
                : EclipseIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
            trailing: EclipseIconButton(
              icon: Icons.merge_type_rounded,
              tooltip: AppLocalizations.of(context)!.mergePlaylists,
              onTap: _mergePlaylists,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Actions Card (matching Stitch design)
                EclipseCard(
                  children: [
                    _PlaylistActionRow(
                      icon: Icons.add_rounded,
                      iconBg: EclipseColors.primaryCta(context),
                      iconColor: EclipseColors.onPrimaryCta(context),
                      title: AppLocalizations.of(context)!.createPlaylist,
                      subtitle: 'Start a new local playlist',
                      onTap: _createPlaylist,
                    ),
                    Divider(
                      height: 1,
                      indent: 72,
                      color: EclipseColors.border(context),
                    ),
                    _PlaylistActionRow(
                      icon: Icons.cloud_download_rounded,
                      iconBg: EclipseColors.accentBg(context),
                      iconColor: EclipseColors.accent(context),
                      title: AppLocalizations.of(context)!.importSpotify,
                      subtitle: 'Liked Songs & Playlists',
                      onTap: () => connectToSpotify(
                        context,
                        playlistNames,
                        settingsBox,
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 72,
                      color: EclipseColors.border(context),
                    ),
                    _PlaylistActionRow(
                      icon: Icons.file_open_rounded,
                      iconBg: EclipseColors.card(context),
                      iconColor: EclipseColors.accent(context),
                      title: AppLocalizations.of(context)!.importPlaylist,
                      subtitle: 'JSON file, YouTube, JioSaavn, Resso',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ImportPlaylist(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  'Your Playlists',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: EclipseColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder(
                  valueListenable: settingsBox.listenable(),
                  builder: (BuildContext context, Box box, Widget? child) {
                    final List playlistNamesValue = box.get(
                          'playlistNames',
                          defaultValue: ['Favorite Songs'],
                        )?.toList() as List? ??
                        ['Favorite Songs'];
                    playlistNames = playlistNamesValue;
                    playlistDetails =
                        box.get('playlistDetails', defaultValue: {}) as Map;

                    return EclipseCard(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      children: [
                        for (int index = 0;
                            index < playlistNamesValue.length;
                            index++) ...[
                          _buildPlaylistItem(
                            context,
                            playlistNamesValue[index].toString(),
                            index,
                          ),
                          if (index < playlistNamesValue.length - 1)
                            Divider(
                              height: 1,
                              indent: 70,
                              color: EclipseColors.border(context),
                            ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.isTab) {
      return body;
    }
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: Column(
        children: [
          Expanded(child: body),
          MiniPlayer(),
        ],
      ),
    );
  }

  Widget _buildPlaylistItem(BuildContext context, String name, int index) {
    final String showName = playlistDetails.containsKey(name)
        ? playlistDetails[name]['name']?.toString() ?? name
        : name;
    final bool isFavorites = name == 'Favorite Songs';
    final List? imagesList = playlistDetails[name]?['imagesList'] as List?;
    final dynamic count = playlistDetails[name]?['count'];

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      leading: isFavorites && (imagesList == null || imagesList.isEmpty)
          ? Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: EclipseColors.accentBg(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.favorite_rounded,
                color: EclipseColors.accent(context),
                size: 24,
              ),
            )
          : (imagesList == null || imagesList.isEmpty)
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Image(
                      fit: BoxFit.cover,
                      image: AssetImage('assets/album.png'),
                    ),
                  ),
                )
              : Collage(
                  imageList: imagesList,
                  showGrid: true,
                  placeholderImage: 'assets/cover.jpg',
                ),
      title: Text(
        showName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: EclipseColors.textPrimary(context),
        ),
      ),
      subtitle: (count == null || count == 0)
          ? null
          : Text(
              '$count ${AppLocalizations.of(context)!.songs}',
              style: TextStyle(
                fontSize: 12,
                color: EclipseColors.textSecondary(context),
              ),
            ),
      trailing: PopupMenuButton<int>(
        icon: Icon(
          Icons.more_vert_rounded,
          color: EclipseColors.textSecondary(context),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(15.0)),
        ),
        onSelected: (int value) async {
          if (value == 1) {
            exportPlaylist(context, name, showName);
          } else if (value == 2) {
            sharePlaylist(context, name, showName);
          } else if (value == 0) {
            ShowSnackBar().showSnackBar(
              context,
              '${AppLocalizations.of(context)!.deleted} $showName',
            );
            playlistDetails.remove(name);
            await settingsBox.put('playlistDetails', playlistDetails);
            playlistNames.removeAt(index);
            await settingsBox.put('playlistNames', playlistNames);
            await Hive.openBox(name);
            await Hive.box(name).deleteFromDisk();
          } else if (value == 3) {
            showDialog(
              context: context,
              builder: (BuildContext context) {
                final controller = TextEditingController(text: showName);
                return AlertDialog(
                  backgroundColor: EclipseColors.cardElevated(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  title: Text(
                    AppLocalizations.of(context)!.rename,
                    style: TextStyle(color: EclipseColors.accent(context)),
                  ),
                  content: TextField(
                    autofocus: true,
                    controller: controller,
                    onSubmitted: (val) async {
                      Navigator.pop(context);
                      if (playlistDetails[name] == null) {
                        playlistDetails[name] = {'name': val.trim()};
                      } else {
                        playlistDetails[name]['name'] = val.trim();
                      }
                      await settingsBox.put('playlistDetails', playlistDetails);
                    },
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(AppLocalizations.of(context)!.cancel),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EclipseColors.primaryCta(context),
                        foregroundColor: EclipseColors.onPrimaryCta(context),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(context);
                        if (playlistDetails[name] == null) {
                          playlistDetails[name] = {
                            'name': controller.text.trim(),
                          };
                        } else {
                          playlistDetails[name]['name'] =
                              controller.text.trim();
                        }
                        await settingsBox.put(
                          'playlistDetails',
                          playlistDetails,
                        );
                      },
                      child: Text(AppLocalizations.of(context)!.ok),
                    ),
                  ],
                );
              },
            );
          }
        },
        itemBuilder: (context) => [
          if (!isFavorites)
            PopupMenuItem(
              value: 3,
              child: Row(
                children: [
                  const Icon(Icons.edit_rounded),
                  const SizedBox(width: 10.0),
                  Text(AppLocalizations.of(context)!.rename),
                ],
              ),
            ),
          if (!isFavorites)
            PopupMenuItem(
              value: 0,
              child: Row(
                children: [
                  const Icon(Icons.delete_rounded),
                  const SizedBox(width: 10.0),
                  Text(AppLocalizations.of(context)!.delete),
                ],
              ),
            ),
          PopupMenuItem(
            value: 1,
            child: Row(
              children: [
                const Icon(MdiIcons.export),
                const SizedBox(width: 10.0),
                Text(AppLocalizations.of(context)!.export),
              ],
            ),
          ),
          PopupMenuItem(
            value: 2,
            child: Row(
              children: [
                const Icon(MdiIcons.share),
                const SizedBox(width: 10.0),
                Text(AppLocalizations.of(context)!.share),
              ],
            ),
          ),
        ],
      ),
      onTap: () async {
        await Hive.openBox(name);
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => LikedSongs(
              playlistName: name,
              showName: showName,
            ),
          ),
        );
      },
    );
  }
}

class _PlaylistActionRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PlaylistActionRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconBg,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 21),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: EclipseColors.textPrimary(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: EclipseColors.textSecondary(context),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: EclipseColors.textSecondary(context),
        size: 20,
      ),
    );
  }
}
