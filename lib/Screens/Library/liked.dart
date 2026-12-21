import 'package:blackhole/CustomWidgets/data_search.dart';
import 'package:blackhole/CustomWidgets/download_button.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/song_tile_trailing_menu.dart';
import 'package:blackhole/Helpers/songs_count.dart' as songs_count;
import 'package:blackhole/Screens/Library/show_songs.dart';
import 'package:blackhole/Services/player_service.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

final ValueNotifier<bool> selectMode = ValueNotifier<bool>(false);
final Set<String> selectedItems = <String>{};

class LikedSongs extends StatefulWidget {
  final String playlistName;
  final String? showName;
  final bool fromPlaylist;
  final List? songs;
  const LikedSongs({
    super.key,
    required this.playlistName,
    this.showName,
    this.fromPlaylist = false,
    this.songs,
  });
  @override
  _LikedSongsState createState() => _LikedSongsState();
}

class _LikedSongsState extends State<LikedSongs>
    with SingleTickerProviderStateMixin {
  Box? likedBox;
  bool loading = true;
  List _songs = [];
  final Map<String, List<Map>> _albums = {};
  final Map<String, List<Map>> _artists = {};
  final Map<String, List<Map>> _genres = {};
  List<String> _sortedAlbumKeysList = [];
  List<String> _sortedArtistKeysList = [];
  List<String> _sortedGenreKeysList = [];
  late final TabController _tcontroller;
  int sortValue = Hive.box('settings').get('sortValue', defaultValue: 1) as int;
  int orderValue =
      Hive.box('settings').get('orderValue', defaultValue: 1) as int;

  @override
  void initState() {
    super.initState();
    _tcontroller = TabController(length: 4, vsync: this);
    _initLiked();
  }

  @override
  void dispose() {
    _tcontroller.dispose();
    super.dispose();
  }

  Future<void> _initLiked() async {
    try {
      if (widget.fromPlaylist) {
        _songs = List.from(widget.songs ?? []);
      } else {
        likedBox = Hive.isBoxOpen(widget.playlistName)
            ? Hive.box(widget.playlistName)
            : await Hive.openBox(widget.playlistName);
        _songs = likedBox!.values.whereType<Map>().toList();
        songs_count.addSongsCount(
          widget.playlistName,
          _songs.length,
          _songs.length >= 4
              ? _songs.sublist(0, 4)
              : _songs.sublist(0, _songs.length),
        );
      }
      _rebuildGroups();
    } catch (_) {
      _songs = [];
    }
    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  void _rebuildGroups() {
    _albums.clear();
    _artists.clear();
    _genres.clear();
    for (final raw in _songs) {
      if (raw is! Map) continue;
      final album = (raw['album'] ?? 'Unknown Album').toString();
      _albums.putIfAbsent(album, () => []).add(raw);

      final artistStr = (raw['artist'] ?? 'Unknown Artist').toString();
      for (final single in artistStr.split(', ')) {
        final key = single.trim().isEmpty ? 'Unknown Artist' : single.trim();
        _artists.putIfAbsent(key, () => []).add(raw);
      }

      final genre = (raw['genre'] ?? 'Unknown').toString();
      _genres.putIfAbsent(genre, () => []).add(raw);
    }
    _sortSongs();
    _sortedAlbumKeysList = _albums.keys.toList()
      ..sort((a, b) => _albums[b]!.length.compareTo(_albums[a]!.length));
    _sortedArtistKeysList = _artists.keys.toList()
      ..sort((a, b) => _artists[b]!.length.compareTo(_artists[a]!.length));
    _sortedGenreKeysList = _genres.keys.toList()
      ..sort((a, b) => _genres[b]!.length.compareTo(_genres[a]!.length));
  }

  void _sortSongs() {
    switch (sortValue) {
      case 0:
        _songs.sort(
          (a, b) => (a['title'] ?? '')
              .toString()
              .toUpperCase()
              .compareTo((b['title'] ?? '').toString().toUpperCase()),
        );
        break;
      case 2:
        _songs.sort(
          (a, b) => (a['album'] ?? '')
              .toString()
              .toUpperCase()
              .compareTo((b['album'] ?? '').toString().toUpperCase()),
        );
        break;
      case 3:
        _songs.sort(
          (a, b) => (a['artist'] ?? '')
              .toString()
              .toUpperCase()
              .compareTo((b['artist'] ?? '').toString().toUpperCase()),
        );
        break;
      default:
        _songs.sort(
          (a, b) => (a['dateAdded'] ?? '')
              .toString()
              .toUpperCase()
              .compareTo((b['dateAdded'] ?? '').toString().toUpperCase()),
        );
        break;
    }
    if (orderValue == 1) {
      _songs = _songs.reversed.toList();
    }
  }

  void _deleteSong(Map song) {
    likedBox?.delete(song['id']);
    setState(() {
      _songs.remove(song);
      _rebuildGroups();
    });
    songs_count.addSongsCount(
      widget.playlistName,
      _songs.length,
      _songs.length >= 4
          ? _songs.sublist(0, 4)
          : _songs.sublist(0, _songs.length),
    );
  }

  String _titleText() {
    final raw = widget.showName ?? widget.playlistName;
    if (raw.isEmpty) return 'Playlist';
    return raw[0].toUpperCase() + raw.substring(1);
  }

  String _formatDuration(dynamic secondsRaw) {
    final secs = int.tryParse(secondsRaw?.toString() ?? '') ?? 0;
    if (secs <= 0) return '';
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final title = _titleText();
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EclipseHeader(
              eyebrow: 'Library',
              title: title,
              leading: EclipseIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => Navigator.pop(context),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_songs.isNotEmpty)
                    MultiDownloadButton(
                      data: _songs,
                      playlistName: title,
                    ),
                  EclipseIconButton(
                    icon: Icons.search_rounded,
                    tooltip: AppLocalizations.of(context)!.search,
                    onTap: () => showSearch(
                      context: context,
                      delegate: DownloadsSearch(data: _songs),
                    ),
                  ),
                  const SizedBox(width: 6),
                  PopupMenuButton<int>(
                    icon: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: EclipseColors.cardElevated(context),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: EclipseColors.border(context),
                        ),
                      ),
                      child: Icon(
                        Icons.sort_rounded,
                        size: 20,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                    padding: EdgeInsets.zero,
                    color: EclipseColors.cardElevated(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onSelected: (val) {
                      setState(() {
                        if (val == 10) {
                          orderValue = orderValue == 0 ? 1 : 0;
                          Hive.box('settings').put('orderValue', orderValue);
                        } else {
                          sortValue = val;
                          Hive.box('settings').put('sortValue', sortValue);
                        }
                        _rebuildGroups();
                      });
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 0,
                        child: Text(AppLocalizations.of(context)!.displayName),
                      ),
                      PopupMenuItem(
                        value: 1,
                        child: Text(AppLocalizations.of(context)!.dateAdded),
                      ),
                      PopupMenuItem(
                        value: 2,
                        child: Text(AppLocalizations.of(context)!.album),
                      ),
                      PopupMenuItem(
                        value: 3,
                        child: Text(AppLocalizations.of(context)!.artist),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 10,
                        child: Text(
                          orderValue == 0 ? 'Descending' : 'Ascending',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: EclipseColors.border(context)),
                  ),
                ),
                child: TabBar(
                  controller: _tcontroller,
                  indicatorColor: EclipseColors.primary,
                  indicatorWeight: 2.5,
                  labelColor: EclipseColors.accent(context),
                  unselectedLabelColor: EclipseColors.textSecondary(context),
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    Tab(text: AppLocalizations.of(context)!.songs),
                    Tab(text: AppLocalizations.of(context)!.albums),
                    Tab(text: AppLocalizations.of(context)!.artists),
                    Tab(text: AppLocalizations.of(context)!.genres),
                  ],
                ),
              ),
            ),
            // Count + Shuffle / Play bar
            if (!loading && _songs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Text(
                      '${_songs.length} ${AppLocalizations.of(context)!.songs}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: EclipseColors.accentBg(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '320 kbps',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: EclipseColors.accent(context),
                        ),
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () {
                        PlayerInvoke.init(
                          songsList: _songs,
                          index: 0,
                          isOffline: false,
                          shuffle: true,
                        );
                        Navigator.pushNamed(context, '/player');
                      },
                      icon: const Icon(Icons.shuffle_rounded, size: 16),
                      label: const Text('Shuffle'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: EclipseColors.textPrimary(context),
                        backgroundColor: EclipseColors.cardElevated(context),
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
                      onPressed: () {
                        PlayerInvoke.init(
                          songsList: _songs,
                          index: 0,
                          isOffline: false,
                        );
                        Navigator.pushNamed(context, '/player');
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
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : _songs.isEmpty
                      ? _buildEmptyState(context)
                      : TabBarView(
                          controller: _tcontroller,
                          children: [
                            _buildSongsList(context),
                            _buildGroupList(
                              context,
                              _sortedAlbumKeysList,
                              _albums,
                              Icons.album_rounded,
                            ),
                            _buildGroupList(
                              context,
                              _sortedArtistKeysList,
                              _artists,
                              Icons.person_rounded,
                            ),
                            _buildGroupList(
                              context,
                              _sortedGenreKeysList,
                              _genres,
                              Icons.category_rounded,
                            ),
                          ],
                        ),
            ),
            MiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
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
              child: Icon(
                Icons.favorite_border_rounded,
                size: 32,
                color: EclipseColors.accent(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Songs Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: EclipseColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap the heart icon on any song to add it here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: EclipseColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongsList(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        EclipseCard(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          children: [
            for (int index = 0; index < _songs.length; index++)
              if (_songs[index] is Map) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox.square(
                      dimension: 48,
                      child: CachedNetworkImage(
                        fit: BoxFit.cover,
                        imageUrl: (_songs[index]['image'] ?? '')
                            .toString()
                            .replaceAll('http:', 'https:'),
                        errorWidget: (_, __, ___) => Image.asset(
                          'assets/cover.jpg',
                          fit: BoxFit.cover,
                        ),
                        placeholder: (_, __) => Image.asset(
                          'assets/cover.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    (_songs[index]['title'] ?? 'Unknown').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: EclipseColors.textPrimary(context),
                    ),
                  ),
                  subtitle: Text(
                    (_songs[index]['artist'] ?? '').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: EclipseColors.textSecondary(context),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_formatDuration(_songs[index]['duration']).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Text(
                            _formatDuration(_songs[index]['duration']),
                            style: TextStyle(
                              fontSize: 11,
                              color: EclipseColors.textSecondary(context),
                            ),
                          ),
                        ),
                      if (!widget.fromPlaylist)
                        SongTileTrailingMenu(
                          data: _songs[index] as Map,
                          isPlaylist: true,
                          deleteLiked: (Map song) => _deleteSong(song),
                        )
                      else
                        SongTileTrailingMenu(
                          data: _songs[index] as Map,
                        ),
                    ],
                  ),
                  onTap: () {
                    PlayerInvoke.init(
                      songsList: _songs,
                      index: index,
                      isOffline: false,
                    );
                    Navigator.pushNamed(context, '/player');
                  },
                ),
                if (index < _songs.length - 1)
                  Divider(
                    height: 1,
                    indent: 70,
                    color: EclipseColors.border(context),
                  ),
              ],
          ],
        ),
      ],
    );
  }

  Widget _buildGroupList(
    BuildContext context,
    List<String> keys,
    Map<String, List<Map>> map,
    IconData fallbackIcon,
  ) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        EclipseCard(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          children: [
            for (int i = 0; i < keys.length; i++) ...[
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: EclipseColors.accentBg(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    fallbackIcon,
                    color: EclipseColors.accent(context),
                    size: 22,
                  ),
                ),
                title: Text(
                  keys[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: EclipseColors.textPrimary(context),
                  ),
                ),
                subtitle: Text(
                  '${map[keys[i]]?.length ?? 0} ${AppLocalizations.of(context)!.songs}',
                  style: TextStyle(
                    fontSize: 12,
                    color: EclipseColors.textSecondary(context),
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: EclipseColors.textSecondary(context),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SongsList(
                      data: map[keys[i]] ?? [],
                      offline: false,
                    ),
                  ),
                ),
              ),
              if (i < keys.length - 1)
                Divider(
                  height: 1,
                  indent: 70,
                  color: EclipseColors.border(context),
                ),
            ],
          ],
        ),
      ],
    );
  }
}
