import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:blackhole/CustomWidgets/like_button.dart';
import 'package:blackhole/Screens/Player/audioplayer.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

class MiniPlayer extends StatefulWidget {
  static const MiniPlayer _instance = MiniPlayer._internal();

  factory MiniPlayer() {
    return _instance;
  }

  const MiniPlayer._internal();

  @override
  _MiniPlayerState createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  final AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();

  Widget _buildArt(MediaItem mediaItem) {
    final uriStr = mediaItem.artUri?.toString() ?? '';
    if (uriStr.startsWith('file:')) {
      return Image.file(
        File(mediaItem.artUri!.toFilePath()),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Image(
          fit: BoxFit.cover,
          image: AssetImage('assets/cover.jpg'),
        ),
      );
    }
    if (uriStr.isNotEmpty) {
      return CachedNetworkImage(
        fit: BoxFit.cover,
        imageUrl: uriStr.replaceAll('http:', 'https:'),
        errorWidget: (_, __, ___) => const Image(
          fit: BoxFit.cover,
          image: AssetImage('assets/cover.jpg'),
        ),
        placeholder: (_, __) => const Image(
          fit: BoxFit.cover,
          image: AssetImage('assets/cover.jpg'),
        ),
      );
    }
    return const Image(
      fit: BoxFit.cover,
      image: AssetImage('assets/cover.jpg'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: StreamBuilder<PlaybackState>(
        stream: audioHandler.playbackState,
        builder: (context, snapshot) {
          final playbackState = snapshot.data;
          final processingState = playbackState?.processingState;
          if (processingState == null ||
              processingState == AudioProcessingState.idle) {
            return const SizedBox();
          }
          final playing = playbackState?.playing ?? false;
          final buffering =
              processingState == AudioProcessingState.loading ||
                  processingState == AudioProcessingState.buffering;

          return StreamBuilder<MediaItem?>(
            stream: audioHandler.mediaItem,
            builder: (context, itemSnap) {
              final mediaItem = itemSnap.data;
              if (mediaItem == null) return const SizedBox();
              final isOnline = (mediaItem.extras?['url'] ?? '')
                  .toString()
                  .startsWith('http');

              return Dismissible(
                key: const Key('miniplayer'),
                direction: DismissDirection.down,
                onDismissed: (_) {
                  Feedback.forLongPress(context);
                  audioHandler.stop();
                },
                child: Dismissible(
                  key: Key(mediaItem.id),
                  confirmDismiss: (DismissDirection direction) {
                    if (direction == DismissDirection.startToEnd) {
                      audioHandler.skipToPrevious();
                    } else {
                      audioHandler.skipToNext();
                    }
                    return Future.value(false);
                  },
                  child: GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/player'),
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(
                              EclipseColors.isDark(context) ? 0.42 : 0.1,
                            ),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Material(
                        color: EclipseColors.cardElevated(context),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color: EclipseColors.border(context),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
                            child: Row(
                              children: [
                                Hero(
                                  tag: 'currentArtwork',
                                  child: ClipOval(
                                    child: SizedBox.square(
                                      dimension: 40,
                                      child: _buildArt(mediaItem),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        mediaItem.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: EclipseColors.textPrimary(
                                            context,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        mediaItem.artist ?? '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: EclipseColors.textSecondary(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isOnline)
                                  LikeButton(
                                    mediaItem: mediaItem,
                                    size: 20,
                                  ),
                                const SizedBox(width: 2),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: EclipseColors.card(context),
                                    shape: BoxShape.circle,
                                  ),
                                  child: buffering
                                      ? const Padding(
                                          padding: EdgeInsets.all(8),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: Icon(
                                            playing
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 22,
                                            color: EclipseColors.textPrimary(
                                              context,
                                            ),
                                          ),
                                          onPressed: playing
                                              ? audioHandler.pause
                                              : audioHandler.play,
                                        ),
                                ),
                                SizedBox(
                                  width: 34,
                                  height: 36,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.skip_next_rounded,
                                      size: 22,
                                      color: EclipseColors.textSecondary(
                                        context,
                                      ),
                                    ),
                                    onPressed: audioHandler.skipToNext,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StreamBuilder<Duration>(
                            stream: AudioService.position,
                            builder: (context, posSnap) {
                              final position = posSnap.data;
                              final totalMs =
                                  mediaItem.duration?.inMilliseconds ?? 0;
                              final progress =
                                  (position == null || totalMs <= 0)
                                      ? 0.0
                                      : (position.inMilliseconds / totalMs)
                                          .clamp(0.0, 1.0);
                              return LinearProgressIndicator(
                                value: progress,
                                minHeight: 2.5,
                                backgroundColor: EclipseColors.border(context)
                                    .withOpacity(0.45),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  EclipseColors.primary,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
