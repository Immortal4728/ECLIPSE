import 'package:blackhole/APIs/api.dart';
import 'package:blackhole/CustomWidgets/artist_like_button.dart';
import 'package:blackhole/CustomWidgets/copy_clipboard.dart';
import 'package:blackhole/CustomWidgets/download_button.dart';
import 'package:blackhole/CustomWidgets/empty_screen.dart';
import 'package:blackhole/CustomWidgets/horizontal_albumlist.dart';
import 'package:blackhole/CustomWidgets/like_button.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/playlist_popupmenu.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/CustomWidgets/song_tile_trailing_menu.dart';
import 'package:blackhole/Helpers/image_resolution_modifier.dart';
import 'package:blackhole/Screens/Common/song_list.dart';
import 'package:blackhole/Services/player_service.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

class ArtistSearchPage extends StatefulWidget {
  final Map data;

  const ArtistSearchPage({
    super.key,
    required this.data,
  });

  @override
  _ArtistSearchPageState createState() => _ArtistSearchPageState();
}

class _ArtistSearchPageState extends State<ArtistSearchPage> {
  String category = '';
  String sortOrder = '';
  Map<String, List> data = {};
  bool fetched = false;

  @override
  void initState() {
    super.initState();
    _loadArtist();
  }

  void _loadArtist() {
    SaavnAPI()
        .fetchArtistSongs(
      artistToken: widget.data['artistToken'].toString(),
      category: category,
      sortOrder: sortOrder,
    )
        .then((value) {
      if (!mounted) return;
      setState(() {
        data = value;
        fetched = true;
      });
    });
  }

  void _changeSort(String newCategory, String newOrder) {
    setState(() {
      category = newCategory;
      sortOrder = newOrder;
    });
    _loadArtist();
  }

  @override
  Widget build(BuildContext context) {
    final artistName =
        widget.data['title']?.toString() ?? AppLocalizations.of(context)!.songs;
    final imageUrl = getImageUrl(widget.data['image']?.toString());
    final topSongs = data['Top Songs'] ?? [];

    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: Column(
        children: [
          Expanded(
            child: !fetched
                ? const Center(child: CircularProgressIndicator())
                : data.isEmpty
                    ? emptyScreen(
                        context,
                        0,
                        ':( ',
                        100,
                        AppLocalizations.of(context)!.sorry,
                        60,
                        AppLocalizations.of(context)!.resultsNotFound,
                        20,
                      )
                    : CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          // Full-bleed Hero Banner matching Stitch artist_imagine_dragons
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 290,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => Image.asset(
                                      'assets/artist.png',
                                      fit: BoxFit.cover,
                                    ),
                                    placeholder: (_, __) => Image.asset(
                                      'assets/artist.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.35),
                                          Colors.black.withOpacity(0.15),
                                          EclipseColors.bg(context)
                                              .withOpacity(0.95),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SafeArea(
                                    bottom: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          EclipseIconButton(
                                            icon: Icons.arrow_back_rounded,
                                            tooltip: 'Back',
                                            onTap: () => Navigator.pop(context),
                                          ),
                                          const Spacer(),
                                          Container(
                                            decoration: BoxDecoration(
                                              color: EclipseColors.cardElevated(
                                                context,
                                              ).withOpacity(0.88),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: EclipseColors.border(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            child: ArtistLikeButton(
                                              data: widget.data,
                                              size: 22.0,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          EclipseIconButton(
                                            icon: Icons.share_rounded,
                                            tooltip:
                                                AppLocalizations.of(context)!
                                                    .share,
                                            onTap: () => Share.share(
                                              widget.data['perma_url']
                                                  .toString(),
                                            ),
                                          ),
                                          if (topSongs.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            PlaylistPopupMenu(
                                              data: topSongs,
                                              title: artistName,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 20,
                                    right: 20,
                                    bottom: 16,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'ARTIST',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.1,
                                            color: EclipseColors.accent(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          artistName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 32,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.6,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Play + Radio + Shuffle action bar
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 48,
                                      child: ElevatedButton.icon(
                                        onPressed: topSongs.isEmpty
                                            ? null
                                            : () {
                                                PlayerInvoke.init(
                                                  songsList: topSongs,
                                                  index: 0,
                                                  isOffline: false,
                                                );
                                                Navigator.pushNamed(
                                                  context,
                                                  '/player',
                                                );
                                              },
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 22,
                                        ),
                                        label: Text(
                                          AppLocalizations.of(context)!.play,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              EclipseColors.primaryCta(context),
                                          foregroundColor:
                                              EclipseColors.onPrimaryCta(
                                            context,
                                          ),
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: SizedBox(
                                      height: 48,
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          ShowSnackBar().showSnackBar(
                                            context,
                                            AppLocalizations.of(context)!
                                                .connectingRadio,
                                            duration: const Duration(
                                              seconds: 2,
                                            ),
                                          );
                                          SaavnAPI()
                                              .createRadio(
                                            names: [artistName],
                                            language: widget.data['language']
                                                    ?.toString() ??
                                                'hindi',
                                            stationType: 'artist',
                                          )
                                              .then((stationId) {
                                            if (stationId != null) {
                                              SaavnAPI()
                                                  .getRadioSongs(
                                                stationId: stationId,
                                              )
                                                  .then((songs) {
                                                PlayerInvoke.init(
                                                  songsList: songs,
                                                  index: 0,
                                                  isOffline: false,
                                                );
                                                Navigator.pushNamed(
                                                  context,
                                                  '/player',
                                                );
                                              });
                                            }
                                          });
                                        },
                                        icon: Icon(
                                          Icons.sensors_rounded,
                                          size: 18,
                                          color: EclipseColors.accent(context),
                                        ),
                                        label: Text(
                                          AppLocalizations.of(context)!.radio,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: EclipseColors.textPrimary(
                                              context,
                                            ),
                                          ),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor:
                                              EclipseColors.cardElevated(
                                            context,
                                          ),
                                          side: BorderSide(
                                            color:
                                                EclipseColors.border(context),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  EclipseIconButton(
                                    icon: Icons.shuffle_rounded,
                                    tooltip: 'Shuffle',
                                    onTap: () {
                                      if (topSongs.isEmpty) return;
                                      PlayerInvoke.init(
                                        songsList: topSongs,
                                        index: 0,
                                        isOffline: false,
                                        shuffle: true,
                                      );
                                      Navigator.pushNamed(context, '/player');
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Sections (Top Songs + Albums / Singles / Playlists)
                          SliverList(
                            delegate: SliverChildListDelegate(
                              data.entries.map((entry) {
                                if (entry.value.isEmpty) {
                                  return const SizedBox();
                                }
                                if (entry.key == 'Top Songs') {
                                  return Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      0,
                                      20,
                                      24,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        EclipseSectionLabel(
                                          'Top Songs',
                                          trailing: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: EclipseColors.accentBg(
                                                context,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              'HD',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: EclipseColors.accent(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            _sortChip(
                                              context,
                                              AppLocalizations.of(context)!
                                                  .popularity,
                                              category == '',
                                              () => _changeSort('', ''),
                                            ),
                                            _sortChip(
                                              context,
                                              AppLocalizations.of(context)!
                                                  .date,
                                              category == 'latest',
                                              () => _changeSort(
                                                'latest',
                                                'desc',
                                              ),
                                            ),
                                            _sortChip(
                                              context,
                                              AppLocalizations.of(context)!
                                                  .alphabetical,
                                              category == 'alphabetical',
                                              () => _changeSort(
                                                'alphabetical',
                                                'asc',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        for (int i = 0;
                                            i < entry.value.length;
                                            i++) ...[
                                          Material(
                                            color: EclipseColors.cardElevated(
                                              context,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              side: BorderSide(
                                                color: EclipseColors.border(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: _buildSongRow(
                                              context,
                                              entry.value[i] as Map,
                                              entry.value,
                                              i,
                                            ),
                                          ),
                                          if (i < entry.value.length - 1)
                                            const SizedBox(height: 8),
                                        ],
                                      ],
                                    ),
                                  );
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                        ),
                                        child: Text(
                                          entry.key,
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: EclipseColors.textPrimary(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      HorizontalAlbumsList(
                                        songsList: entry.value,
                                        onTap: (int idx) {
                                          Navigator.push(
                                            context,
                                            PageRouteBuilder(
                                              opaque: false,
                                              pageBuilder: (_, __, ___) =>
                                                  SongsListPage(
                                                listItem:
                                                    entry.value[idx] as Map,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
          ),
          MiniPlayer(),
        ],
      ),
    );
  }

  Widget _sortChip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: EclipseColors.primaryCta(context),
      backgroundColor: EclipseColors.cardElevated(context),
      side: BorderSide(
        color: selected
            ? EclipseColors.primaryCta(context)
            : EclipseColors.border(context),
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected
            ? EclipseColors.onPrimaryCta(context)
            : EclipseColors.textSecondary(context),
      ),
    );
  }

  Widget _buildSongRow(
    BuildContext context,
    Map song,
    List songsList,
    int index,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox.square(
          dimension: 46,
          child: CachedNetworkImage(
            fit: BoxFit.cover,
            imageUrl: (song['image'] ?? '')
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
        '${song["title"] ?? "Unknown"}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: EclipseColors.textPrimary(context),
        ),
      ),
      subtitle: Text(
        '${song["album"] ?? song["subtitle"] ?? ""}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: EclipseColors.textSecondary(context),
        ),
      ),
      onLongPress: () => copyToClipboard(
        context: context,
        text: '${song["title"]}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DownloadButton(data: song, icon: 'download'),
          LikeButton(mediaItem: null, data: song),
          SongTileTrailingMenu(data: song),
        ],
      ),
      onTap: () {
        PlayerInvoke.init(
          songsList: songsList,
          index: index,
          isOffline: false,
        );
        Navigator.pushNamed(context, '/player');
      },
    );
  }
}
