import 'dart:io';

import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/Helpers/audio_query.dart';
import 'package:blackhole/Screens/Home/home.dart';
import 'package:blackhole/Services/player_service.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive/hive.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

class Downloads extends StatefulWidget {
  final int initialTabIndex;
  const Downloads({super.key, this.initialTabIndex = 0});
  @override
  _DownloadsState createState() => _DownloadsState();
}

class _DownloadsState extends State<Downloads>
    with SingleTickerProviderStateMixin {
  final Box downloadsBox = Hive.box('downloads');
  final OfflineAudioQuery _audioQuery = OfflineAudioQuery();
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  static List<SongModel>? _cachedLocalSongs;

  List<Map> _downloaded = [];
  List<SongModel> _localSongs = [];
  bool _scanningLocal = false;
  bool _permissionDenied = false;
  bool _showSearch = false;
  bool _openingPlayer = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );
    _downloaded = downloadsBox.values.whereType<Map>().toList();
    if (_cachedLocalSongs != null) {
      _localSongs = _cachedLocalSongs!;
    }
    _loadAll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool forceRescan = false}) async {
    final existingDownloads = downloadsBox.values.whereType<Map>().toList();
    if (mounted) {
      setState(() {
        _downloaded = existingDownloads;
        if (!forceRescan && _cachedLocalSongs != null) {
          _localSongs = _cachedLocalSongs!;
          _scanningLocal = false;
        } else {
          _scanningLocal = true;
        }
        _permissionDenied = false;
      });
    }

    if (!forceRescan && _cachedLocalSongs != null) {
      return;
    }

    // Safely request local audio permission & scan device MP3s with timeouts
    List<SongModel> local = _localSongs;
    bool denied = false;
    try {
      final granted = await _audioQuery
          .requestPermission()
          .timeout(const Duration(seconds: 5), onTimeout: () => false);
      if (granted) {
        final minDuration =
            Hive.box('settings').get('minDuration', defaultValue: 10) as int;
        final scanned = await _audioQuery
            .getSongs()
            .timeout(const Duration(seconds: 6), onTimeout: () => <SongModel>[]);
        local = scanned
            .where((s) => (s.duration ?? 0) >= minDuration * 1000)
            .toList();
        _cachedLocalSongs = local;
      } else {
        denied = true;
      }
    } catch (_) {
      denied = true;
    }

    if (!mounted) return;
    setState(() {
      _downloaded = existingDownloads;
      _localSongs = local;
      _permissionDenied = denied && local.isEmpty;
      _scanningLocal = false;
    });
  }

  Future<void> _deleteDownload(Map song) async {
    try {
      await downloadsBox.delete(song['id']);
      final audioPath = song['path']?.toString() ?? '';
      if (audioPath.isNotEmpty) {
        final f = File(audioPath);
        if (await f.exists()) await f.delete();
      }
      final imagePath = song['image']?.toString() ?? '';
      if (imagePath.isNotEmpty && !imagePath.startsWith('http')) {
        final img = File(imagePath);
        if (await img.exists()) await img.delete();
      }
      setState(() {
        _downloaded.remove(song);
      });
      if (mounted) {
        ShowSnackBar().showSnackBar(
          context,
          'Deleted ${song['title'] ?? 'track'}',
        );
      }
    } catch (e) {
      if (mounted) {
        ShowSnackBar().showSnackBar(context, 'Failed to delete: $e');
      }
    }
  }

  Future<void> _playDownloaded(int index, {bool shuffle = false}) async {
    if (_openingPlayer || _downloaded.isEmpty) return;
    final playable = _downloaded.where((s) {
      final p = s['path']?.toString() ?? '';
      return p.isNotEmpty && File(p).existsSync();
    }).toList();
    if (playable.isEmpty) {
      ShowSnackBar().showSnackBar(
        context,
        'Audio file not found on device storage.',
      );
      return;
    }
    final target = _downloaded[index];
    final safeIdx = playable.indexOf(target);
    if (safeIdx < 0) {
      ShowSnackBar().showSnackBar(
        context,
        '${target['title'] ?? 'Track'} file is missing from storage.',
      );
      return;
    }
    _openingPlayer = true;
    PlayerInvoke.init(
      songsList: playable,
      index: safeIdx,
      isOffline: true,
      fromDownloads: true,
      shuffle: shuffle,
      recommend: false,
    ).whenComplete(() {
      _openingPlayer = false;
    });
    if (mounted) {
      Navigator.pushNamed(context, '/player');
    }
  }

  Future<void> _playLocal(int index, {bool shuffle = false}) async {
    if (_openingPlayer || _localSongs.isEmpty) return;
    _openingPlayer = true;
    PlayerInvoke.init(
      songsList: _localSongs,
      index: index,
      isOffline: true,
      shuffle: shuffle,
      recommend: false,
    ).whenComplete(() {
      _openingPlayer = false;
    });
    if (mounted) {
      Navigator.pushNamed(context, '/player');
    }
  }

  String _formatDurationSeconds(dynamic rawSeconds) {
    final secs = double.tryParse(rawSeconds?.toString() ?? '')?.round() ?? 0;
    if (secs <= 0) return '--:--';
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatDurationMs(int? ms) {
    if (ms == null || ms <= 0) return '--:--';
    final totalSecs = ms ~/ 1000;
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _shortFolder(String path) {
    if (path.isEmpty) return '/Local';
    final dir = File(path).parent.path;
    final segments = dir.split('/').where((e) => e.isNotEmpty).toList();
    if (segments.length >= 2) {
      return '/${segments[segments.length - 2]}/${segments.last}';
    }
    return dir;
  }

  String _formatSizeMb(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  List<Map> get _filteredDownloads {
    if (_searchQuery.isEmpty) return _downloaded;
    final q = _searchQuery.toLowerCase();
    return _downloaded.where((s) {
      final t = (s['title'] ?? '').toString().toLowerCase();
      final a = (s['artist'] ?? '').toString().toLowerCase();
      return t.contains(q) || a.contains(q);
    }).toList();
  }

  List<SongModel> get _filteredLocal {
    if (_searchQuery.isEmpty) return _localSongs;
    final q = _searchQuery.toLowerCase();
    return _localSongs.where((s) {
      final t = s.title.toLowerCase();
      final a = (s.artist ?? '').toLowerCase();
      return t.contains(q) || a.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final downloadsList = _filteredDownloads;
    final localList = _filteredLocal;
    final totalCount = downloadsList.length + localList.length;

    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header matching Stitch Offline Downloaded design
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  EclipseIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 13,
                              color: EclipseColors.accent(context),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'OFFLINE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: EclipseColors.accent(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Downloaded',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: EclipseColors.textPrimary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  EclipseIconButton(
                    icon: _showSearch
                        ? Icons.close_rounded
                        : Icons.search_rounded,
                    tooltip: 'Search offline tracks',
                    onTap: () {
                      setState(() {
                        _showSearch = !_showSearch;
                        if (!_showSearch) {
                          _searchController.clear();
                          _searchQuery = '';
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  EclipseIconButton(
                    icon: Icons.sync_rounded,
                    tooltip: 'Rescan local files',
                    onTap: () => _loadAll(forceRescan: true),
                  ),
                ],
              ),
            ),
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: TextStyle(
                    fontSize: 14,
                    color: EclipseColors.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Filter downloaded or local tracks...',
                    hintStyle: TextStyle(
                      color: EclipseColors.textSecondary(context),
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: EclipseColors.textSecondary(context),
                    ),
                    filled: true,
                    fillColor: EclipseColors.card(context),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: EclipseColors.border(context),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: EclipseColors.border(context),
                      ),
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),
              ),
            // 3 Tabs: All | Downloaded | Local MP3
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: EclipseColors.separator(context)),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: EclipseColors.primary,
                  indicatorWeight: 2.5,
                  labelColor: EclipseColors.textPrimary(context),
                  unselectedLabelColor: EclipseColors.textSecondary(context),
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: const [
                    Tab(text: 'All'),
                    Tab(text: 'Downloaded'),
                    Tab(text: 'Local MP3'),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                  children: [
                    Text(
                      '$totalCount Tracks',
                      style: TextStyle(
                        fontSize: 12,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: EclipseColors.card(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: EclipseColors.border(context),
                        ),
                      ),
                      child: Text(
                        'Offline Ready',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: EclipseColors.accent(context),
                        ),
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: totalCount == 0
                          ? null
                          : () {
                              if (_tabController.index == 2 ||
                                  _downloaded.isEmpty) {
                                _playLocal(0, shuffle: true);
                              } else {
                                _playDownloaded(0, shuffle: true);
                              }
                            },
                      icon: const Icon(Icons.shuffle_rounded, size: 16),
                      label: const Text('Shuffle'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: EclipseColors.textPrimary(context),
                        backgroundColor: EclipseColors.card(context),
                        side: BorderSide(color: EclipseColors.border(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: totalCount == 0
                          ? null
                          : () {
                              if (_tabController.index == 2 ||
                                  _downloaded.isEmpty) {
                                _playLocal(0);
                              } else {
                                _playDownloaded(0);
                              }
                            },
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Play'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EclipseColors.primaryCta(context),
                        foregroundColor: EclipseColors.onPrimaryCta(context),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_scanningLocal)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: EclipseColors.accent(context),
                  backgroundColor: EclipseColors.separator(context),
                ),
              ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(context, downloadsList, localList),
                  _buildDownloadedTab(context, downloadsList),
                  _buildLocalTab(context, localList),
                ],
              ),
            ),
            MiniPlayer(),
          ],
        ),
      ),
      bottomNavigationBar: _buildFooterNav(context),
    );
  }

  Widget _buildFooterNav(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void goToTab(int tabIdx) {
      Navigator.pop(context);
      HomePage.switchTab(tabIdx);
    }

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
              _FooterTab(
                icon: Icons.home_outlined,
                label: l10n.home,
                active: false,
                onTap: () => goToTab(0),
              ),
              _FooterTab(
                icon: Icons.graphic_eq_rounded,
                label: l10n.equalizer,
                active: false,
                onTap: () => goToTab(1),
              ),
              _FooterTab(
                icon: Icons.queue_music_rounded,
                label: l10n.playlists,
                active: false,
                onTap: () => goToTab(2),
              ),
              _FooterTab(
                icon: Icons.library_music_rounded,
                label: l10n.library,
                active: true,
                onTap: () => Navigator.pop(context),
              ),
              _FooterTab(
                icon: Icons.settings_outlined,
                label: l10n.settings,
                active: false,
                onTap: () => goToTab(4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    IconData icon,
    String title,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: EclipseColors.accent(context)),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: EclipseColors.textPrimary(context),
            ),
          ),
          const Spacer(),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: EclipseColors.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllTab(
    BuildContext context,
    List<Map> downloadsList,
    List<SongModel> localList,
  ) {
    if (downloadsList.isEmpty && localList.isEmpty) {
      return _buildEmpty(
        context,
        Icons.offline_pin_outlined,
        'No Offline Tracks',
        _permissionDenied
            ? 'Grant audio storage permission to scan local MP3 files.'
            : 'Download songs or add MP3 files to your device.',
        showPermissionBtn: _permissionDenied,
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (downloadsList.isNotEmpty) ...[
          _sectionHeader(
            context,
            Icons.download_done_rounded,
            'Downloaded',
            downloadsList.length,
          ),
          ..._downloadedRows(context, downloadsList),
          const SizedBox(height: 16),
        ],
        if (localList.isNotEmpty) ...[
          _sectionHeader(
            context,
            Icons.folder_outlined,
            'Local Files',
            localList.length,
          ),
          ..._localRows(context, localList),
        ],
      ],
    );
  }

  Widget _buildDownloadedTab(BuildContext context, List<Map> downloadsList) {
    if (downloadsList.isEmpty) {
      return _buildEmpty(
        context,
        Icons.download_done_rounded,
        'No Downloads Yet',
        'Downloaded tracks will appear here for offline playback.',
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: _downloadedRows(context, downloadsList),
    );
  }

  Widget _buildLocalTab(BuildContext context, List<SongModel> localList) {
    if (_permissionDenied) {
      return _buildEmpty(
        context,
        Icons.folder_off_rounded,
        'Permission Needed',
        'Allow audio access so Eclipse can list MP3 files on your phone.',
        showPermissionBtn: true,
      );
    }
    if (localList.isEmpty) {
      return _buildEmpty(
        context,
        Icons.audio_file_rounded,
        'No Local MP3 Files',
        'No audio files found on your device.',
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: _localRows(context, localList),
    );
  }

  List<Widget> _downloadedRows(BuildContext context, List<Map> items) {
    return [
      for (int i = 0; i < items.length; i++) ...[
        Builder(
          builder: (context) {
            final song = items[i];
            final originalIdx = _downloaded.indexOf(song);
            final quality = (song['quality'] ?? '320 kbps').toString();
            final durationStr = _formatDurationSeconds(song['duration']);
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              leading: _buildDownloadArt(song['image']?.toString()),
              title: Text(
                (song['title'] ?? 'Unknown').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: EclipseColors.textPrimary(context),
                ),
              ),
              subtitle: Row(
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: EclipseColors.textSecondary(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${song['artist'] ?? 'Unknown'} · $quality',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    durationStr,
                    style: TextStyle(
                      fontSize: 12,
                      color: EclipseColors.textSecondary(context),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: EclipseColors.textSecondary(context),
                    ),
                    color: EclipseColors.cardElevated(context),
                    onSelected: (value) {
                      if (value == 'play') {
                        _playDownloaded(originalIdx >= 0 ? originalIdx : i);
                      } else if (value == 'delete') {
                        _deleteDownload(song);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'play',
                        child: Text('Play'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Download'),
                      ),
                    ],
                  ),
                ],
              ),
              onTap: () => _playDownloaded(originalIdx >= 0 ? originalIdx : i),
            );
          },
        ),
        if (i < items.length - 1)
          Divider(
            height: 1,
            indent: 62,
            color: EclipseColors.separator(context),
          ),
      ],
    ];
  }

  List<Widget> _localRows(BuildContext context, List<SongModel> items) {
    return [
      for (int i = 0; i < items.length; i++) ...[
        Builder(
          builder: (context) {
            final song = items[i];
            final originalIdx = _localSongs.indexOf(song);
            final folder = _shortFolder(song.data);
            final sizeStr = _formatSizeMb(song.size);
            final meta = sizeStr.isNotEmpty ? '$folder · $sizeStr' : folder;
            final durationStr = _formatDurationMs(song.duration);
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox.square(
                  dimension: 46,
                  child: QueryArtworkWidget(
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    artworkBorder: BorderRadius.circular(10),
                    artworkFit: BoxFit.cover,
                    nullArtworkWidget: Container(
                      color: EclipseColors.card(context),
                      child: Icon(
                        Icons.audio_file_outlined,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                  ),
                ),
              ),
              title: Text(
                song.title.isNotEmpty ? song.title : song.displayNameWOExt,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: EclipseColors.textPrimary(context),
                ),
              ),
              subtitle: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 13,
                    color: EclipseColors.textSecondary(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    durationStr,
                    style: TextStyle(
                      fontSize: 12,
                      color: EclipseColors.textSecondary(context),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: EclipseColors.textSecondary(context),
                    ),
                    color: EclipseColors.cardElevated(context),
                    onSelected: (value) {
                      if (value == 'play') {
                        _playLocal(originalIdx >= 0 ? originalIdx : i);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'play',
                        child: Text('Play'),
                      ),
                    ],
                  ),
                ],
              ),
              onTap: () => _playLocal(originalIdx >= 0 ? originalIdx : i),
            );
          },
        ),
        if (i < items.length - 1)
          Divider(
            height: 1,
            indent: 62,
            color: EclipseColors.separator(context),
          ),
      ],
    ];
  }

  Widget _buildDownloadArt(String? imagePath) {
    if (imagePath != null &&
        imagePath.isNotEmpty &&
        !imagePath.startsWith('http') &&
        File(imagePath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(imagePath),
          width: 46,
          height: 46,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/cover.jpg',
            width: 46,
            height: 46,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        'assets/cover.jpg',
        width: 46,
        height: 46,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildEmpty(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle, {
    bool showPermissionBtn = false,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: EclipseColors.accentBg(context),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: EclipseColors.accent(context)),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: EclipseColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: EclipseColors.textSecondary(context),
              ),
            ),
            if (showPermissionBtn) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  await openAppSettings();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: EclipseColors.primaryCta(context),
                  foregroundColor: EclipseColors.onPrimaryCta(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text('Open App Settings'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FooterTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FooterTab({
    required this.icon,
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
              child: Icon(icon, color: color, size: 24),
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
