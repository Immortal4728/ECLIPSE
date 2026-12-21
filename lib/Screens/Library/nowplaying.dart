import 'dart:io';

import 'package:blackhole/CustomWidgets/like_button.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/Screens/Player/audioplayer.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';

class NowPlaying extends StatefulWidget {
  @override
  _NowPlayingState createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying> {
  final AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();

  Widget _buildArt(Uri? artUri, double size) {
    final uriStr = artUri?.toString() ?? '';
    if (uriStr.startsWith('file:')) {
      return Image.file(
        File(artUri!.toFilePath()),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/cover.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    if (uriStr.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: uriStr.replaceAll('http:', 'https:'),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => Image.asset(
          'assets/cover.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
        placeholder: (_, __) => Image.asset(
          'assets/cover.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      'assets/cover.jpg',
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EclipseHeader(
              eyebrow: 'Queue',
              title: AppLocalizations.of(context)!.nowPlaying,
              leading: EclipseIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: StreamBuilder<QueueState>(
                stream: audioHandler.queueState,
                builder: (context, queueSnap) {
                  final queueState = queueSnap.data ?? QueueState.empty;
                  final queue = queueState.queue;
                  final currentIndex = queueState.queueIndex ?? 0;

                  if (queue.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: EclipseColors.accentBg(context),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.queue_music_rounded,
                                size: 34,
                                color: EclipseColors.accent(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Nothing Is Playing',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Play a track from Home, Playlists, or Downloads to see your queue.',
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

                  final currentItem =
                      currentIndex >= 0 && currentIndex < queue.length
                          ? queue[currentIndex]
                          : queue.first;

                  return ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      // Current track card
                      EclipseCard(
                        padding: const EdgeInsets.all(14),
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                Navigator.pushNamed(context, '/player'),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _buildArt(currentItem.artUri, 64),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'CURRENTLY PLAYING',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                          color: EclipseColors.accent(context),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        currentItem.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: EclipseColors.textPrimary(
                                            context,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        currentItem.artist ?? '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: EclipseColors.textSecondary(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.open_in_full_rounded,
                                  size: 18,
                                  color: EclipseColors.accent(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      EclipseSectionLabel('Up Next (${queue.length} Tracks)'),
                      EclipseCard(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        children: [
                          for (int i = 0; i < queue.length; i++) ...[
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 2,
                              ),
                              selected: i == currentIndex,
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: _buildArt(queue[i].artUri, 46),
                              ),
                              title: Text(
                                queue[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: i == currentIndex
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i == currentIndex
                                      ? EclipseColors.accent(context)
                                      : EclipseColors.textPrimary(context),
                                ),
                              ),
                              subtitle: Text(
                                queue[i].artist ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: EclipseColors.textSecondary(context),
                                ),
                              ),
                              trailing: i == currentIndex
                                  ? Icon(
                                      Icons.graphic_eq_rounded,
                                      color: EclipseColors.accent(context),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if ((queue[i].extras?['url'] ?? '')
                                            .toString()
                                            .startsWith('http'))
                                          LikeButton(
                                            mediaItem: queue[i],
                                            size: 20,
                                          ),
                                        IconButton(
                                          icon: Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: EclipseColors.textSecondary(
                                              context,
                                            ),
                                          ),
                                          onPressed: () =>
                                              audioHandler.removeQueueItemAt(i),
                                        ),
                                      ],
                                    ),
                              onTap: () => audioHandler.skipToQueueItem(i),
                            ),
                            if (i < queue.length - 1)
                              Divider(
                                height: 1,
                                indent: 68,
                                color: EclipseColors.border(context),
                              ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            MiniPlayer(),
          ],
        ),
      ),
    );
  }
}
