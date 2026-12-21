import 'dart:async';

import 'package:blackhole/APIs/api.dart';
import 'package:blackhole/CustomWidgets/copy_clipboard.dart';
import 'package:blackhole/CustomWidgets/download_button.dart';
import 'package:blackhole/CustomWidgets/like_button.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/CustomWidgets/playlist_popupmenu.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/CustomWidgets/song_tile_trailing_menu.dart';
import 'package:blackhole/Helpers/extensions.dart';
import 'package:blackhole/Helpers/image_resolution_modifier.dart';
import 'package:blackhole/Services/player_service.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:logging/logging.dart';
import 'package:share_plus/share_plus.dart';

class SongsListPage extends StatefulWidget {
  final Map listItem;

  const SongsListPage({
    super.key,
    required this.listItem,
  });

  @override
  _SongsListPageState createState() => _SongsListPageState();
}

class _SongsListPageState extends State<SongsListPage> {
  int page = 1;
  bool loading = false;
  List songList = [];
  bool fetched = false;
  bool isSharePopupShown = false;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchSongs();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent &&
          widget.listItem['type'].toString() == 'songs' &&
          !loading) {
        page += 1;
        _fetchSongs();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _fetchSongs() {
    loading = true;
    try {
      switch (widget.listItem['type'].toString()) {
        case 'songs':
          SaavnAPI()
              .fetchSongSearchResults(
            searchQuery: widget.listItem['id'].toString(),
            page: page,
          )
              .then((value) {
            if (!mounted) return;
            setState(() {
              songList.addAll(value['songs'] as List);
              fetched = true;
              loading = false;
            });
            if (value['error'].toString() != '') {
              ShowSnackBar().showSnackBar(
                context,
                'Error: ${value["error"]}',
                duration: const Duration(seconds: 3),
              );
            }
          });
          break;
        case 'album':
          SaavnAPI()
              .fetchAlbumSongs(widget.listItem['id'].toString())
              .then((value) {
            if (!mounted) return;
            setState(() {
              songList = value['songs'] as List;
              fetched = true;
              loading = false;
            });
            if (value['error'].toString() != '') {
              ShowSnackBar().showSnackBar(
                context,
                'Error: ${value["error"]}',
                duration: const Duration(seconds: 3),
              );
            }
          });
          break;
        case 'playlist':
          SaavnAPI()
              .fetchPlaylistSongs(widget.listItem['id'].toString())
              .then((value) {
            if (!mounted) return;
            setState(() {
              songList = value['songs'] as List;
              fetched = true;
              loading = false;
            });
            if (value['error'] != null && value['error'].toString() != '') {
              ShowSnackBar().showSnackBar(
                context,
                'Error: ${value["error"]}',
                duration: const Duration(seconds: 3),
              );
            }
          });
          break;
        case 'mix':
          SaavnAPI()
              .getSongFromToken(
            widget.listItem['perma_url'].toString().split('/').last,
            'mix',
          )
              .then((value) {
            if (!mounted) return;
            setState(() {
              songList = value['songs'] as List;
              fetched = true;
              loading = false;
            });
            if (value['error'] != null && value['error'].toString() != '') {
              ShowSnackBar().showSnackBar(
                context,
                'Error: ${value["error"]}',
                duration: const Duration(seconds: 3),
              );
            }
          });
          break;
        case 'show':
          SaavnAPI()
              .getSongFromToken(
            widget.listItem['perma_url'].toString().split('/').last,
            'show',
          )
              .then((value) {
            if (!mounted) return;
            setState(() {
              songList = value['songs'] as List;
              fetched = true;
              loading = false;
            });
            if (value['error'] != null && value['error'].toString() != '') {
              ShowSnackBar().showSnackBar(
                context,
                'Error: ${value["error"]}',
                duration: const Duration(seconds: 3),
              );
            }
          });
          break;
        default:
          setState(() {
            fetched = true;
            loading = false;
          });
          ShowSnackBar().showSnackBar(
            context,
            'Error: Unsupported Type ${widget.listItem['type']}',
            duration: const Duration(seconds: 3),
          );
          break;
      }
    } catch (e) {
      setState(() {
        fetched = true;
        loading = false;
      });
      Logger.root.severe(
        'Error in song_list with type ${widget.listItem["type"]}: $e',
      );
    }
  }

  String _typeBadge() {
    final t = (widget.listItem['type'] ?? 'playlist').toString();
    if (t.isEmpty) return 'Playlist';
    return t[0].toUpperCase() + t.substring(1);
  }

  String _formatTotalDuration() {
    int totalSecs = 0;
    for (final s in songList) {
      if (s is Map) {
        totalSecs += int.tryParse(s['duration']?.toString() ?? '') ?? 0;
      }
    }
    if (totalSecs <= 0) return '${songList.length} Songs · 320 kbps';
    final h = totalSecs ~/ 3600;
    final m = (totalSecs % 3600) ~/ 60;
    final s = totalSecs % 60;
    final dur = h > 0
        ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
        : '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    return '${songList.length} Songs • $dur • 320 kbps';
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.listItem['title']?.toString().unescape() ?? 'Playlist';
    final imageUrl = getImageUrl(widget.listItem['image']?.toString());
    final subtitle = widget.listItem['subTitle']?.toString() ??
        widget.listItem['subtitle']?.toString() ??
        '';

    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top bar matching Stitch playlist detail
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Row(
                children: [
                  EclipseIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (songList.isNotEmpty)
                    MultiDownloadButton(
                      data: songList,
                      playlistName: title,
                    ),
                  EclipseIconButton(
                    icon: Icons.share_rounded,
                    tooltip: AppLocalizations.of(context)!.share,
                    onTap: () {
                      if (!isSharePopupShown) {
                        isSharePopupShown = true;
                        Share.share(
                          widget.listItem['perma_url'].toString(),
                        ).whenComplete(() {
                          Timer(const Duration(milliseconds: 500), () {
                            isSharePopupShown = false;
                          });
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  PlaylistPopupMenu(
                    data: songList,
                    title: title,
                  ),
                ],
              ),
            ),
            Expanded(
              child: !fetched
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      children: [
                        // Hero Artwork + Title Block (Stitch PlaylistBollywood)
                        Center(
                          child: Stack(
                            children: [
                              Container(
                                width: 192,
                                height: 192,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.08),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.35),
                                      blurRadius: 32,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: CachedNetworkImage(
                                  fit: BoxFit.cover,
                                  imageUrl: imageUrl,
                                  errorWidget: (_, __, ___) => Image.asset(
                                    'assets/album.png',
                                    fit: BoxFit.cover,
                                  ),
                                  placeholder: (_, __) => Image.asset(
                                    'assets/album.png',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                right: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: EclipseColors.bg(context)
                                        .withOpacity(0.9),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: EclipseColors.border(context),
                                    ),
                                  ),
                                  child: Text(
                                    _typeBadge(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: EclipseColors.accent(context),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: EclipseColors.textPrimary(context),
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: EclipseColors.textSecondary(context),
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          _formatTotalDuration(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: EclipseColors.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 18),
                        // Play All + Shuffle pills
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: songList.isEmpty
                                      ? null
                                      : () {
                                          PlayerInvoke.init(
                                            songsList: songList,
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
                                  label: const Text(
                                    'Play All',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        EclipseColors.primaryCta(context),
                                    foregroundColor:
                                        EclipseColors.onPrimaryCta(context),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  onPressed: songList.isEmpty
                                      ? null
                                      : () {
                                          PlayerInvoke.init(
                                            songsList: songList,
                                            index: 0,
                                            isOffline: false,
                                            shuffle: true,
                                          );
                                          Navigator.pushNamed(
                                            context,
                                            '/player',
                                          );
                                        },
                                  icon: Icon(
                                    Icons.shuffle_rounded,
                                    size: 18,
                                    color: EclipseColors.accent(context),
                                  ),
                                  label: Text(
                                    'Shuffle',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: EclipseColors.textPrimary(context),
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        EclipseColors.cardElevated(context),
                                    side: BorderSide(
                                      color: EclipseColors.border(context),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        if (songList.isNotEmpty) ...[
                          EclipseSectionLabel(
                            'Tracks',
                            trailing: Text(
                              '${songList.length} Songs',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                          ),
                          for (int i = 0; i < songList.length; i++) ...[
                            Material(
                              color: EclipseColors.cardElevated(context),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: EclipseColors.border(context),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _buildTrackRow(
                                context,
                                songList[i] as Map,
                                i,
                              ),
                            ),
                            if (i < songList.length - 1)
                              const SizedBox(height: 8),
                          ],
                        ],
                      ],
                    ),
            ),
            MiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackRow(BuildContext context, Map entry, int index) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox.square(
          dimension: 46,
          child: CachedNetworkImage(
            fit: BoxFit.cover,
            imageUrl: (entry['image'] ?? '')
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
        '${entry["title"] ?? "Unknown"}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: EclipseColors.textPrimary(context),
        ),
      ),
      subtitle: Text(
        '${entry["subtitle"] ?? ""}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: EclipseColors.textSecondary(context),
        ),
      ),
      onLongPress: () => copyToClipboard(
        context: context,
        text: '${entry["title"]}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DownloadButton(data: entry, icon: 'download'),
          LikeButton(mediaItem: null, data: entry),
          SongTileTrailingMenu(data: entry),
        ],
      ),
      onTap: () {
        PlayerInvoke.init(
          songsList: songList,
          index: index,
          isOffline: false,
        );
        Navigator.pushNamed(context, '/player');
      },
    );
  }
}
