import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:blackhole/Screens/Player/audioplayer.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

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
  AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;
    final bool rotated = screenHeight < screenWidth;
    return SafeArea(
      top: false,
      child: StreamBuilder<PlaybackState>(
        stream: audioHandler.playbackState,
        builder: (context, snapshot) {
          final playbackState = snapshot.data;
          final processingState = playbackState?.processingState;
          if (processingState == AudioProcessingState.idle) {
            return const SizedBox();
          }
          return StreamBuilder<MediaItem?>(
            stream: audioHandler.mediaItem,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.active) {
                return const SizedBox();
              }
              final mediaItem = snapshot.data;
              if (mediaItem == null) return const SizedBox();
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
                  child: ValueListenableBuilder(
                    valueListenable: Hive.box('settings').listenable(),
                    builder: (BuildContext context, Box box1, Widget? child) {
                      final bool useDense = box1.get(
                            'useDenseMini',
                            defaultValue: false,
                          ) as bool ||
                          rotated;
                      final List preferredMiniButtons =
                          Hive.box('settings').get(
                        'preferredMiniButtons',
                        defaultValue: ['Like', 'Play/Pause', 'Next'],
                      )?.toList() as List;

                      return Container(
                        margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        decoration: BoxDecoration(
                          color: EclipseColors.cardElevated(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: EclipseColors.border(context),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(
                                EclipseColors.isDark(context) ? 0.35 : 0.08,
                              ),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              dense: useDense,
                              contentPadding: const EdgeInsets.only(
                                left: 10,
                                right: 6,
                                top: 2,
                                bottom: 2,
                              ),
                              onTap: () {
                                Navigator.pushNamed(context, '/player');
                              },
                              title: Text(
                                mediaItem.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: EclipseColors.textPrimary(context),
                                ),
                              ),
                              subtitle: Text(
                                mediaItem.artist ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: EclipseColors.textSecondary(context),
                                ),
                              ),
                              leading: Hero(
                                tag: 'currentArtwork',
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: (mediaItem.artUri
                                          .toString()
                                          .startsWith('file:'))
                                      ? SizedBox.square(
                                          dimension: useDense ? 40.0 : 46.0,
                                          child: Image(
                                            fit: BoxFit.cover,
                                            image: FileImage(
                                              File(
                                                mediaItem.artUri!.toFilePath(),
                                              ),
                                            ),
                                            errorBuilder: (_, __, ___) =>
                                                const Image(
                                              fit: BoxFit.cover,
                                              image: AssetImage(
                                                'assets/cover.jpg',
                                              ),
                                            ),
                                          ),
                                        )
                                      : SizedBox.square(
                                          dimension: useDense ? 40.0 : 46.0,
                                          child: CachedNetworkImage(
                                            fit: BoxFit.cover,
                                            errorWidget: (_, __, ___) =>
                                                const Image(
                                              fit: BoxFit.cover,
                                              image: AssetImage(
                                                'assets/cover.jpg',
                                              ),
                                            ),
                                            placeholder: (_, __) => const Image(
                                              fit: BoxFit.cover,
                                              image: AssetImage(
                                                'assets/cover.jpg',
                                              ),
                                            ),
                                            imageUrl:
                                                mediaItem.artUri.toString(),
                                          ),
                                        ),
                                ),
                              ),
                              trailing: ControlButtons(
                                audioHandler,
                                miniplayer: true,
                                buttons: mediaItem.artUri
                                        .toString()
                                        .startsWith('file:')
                                    ? ['Like', 'Play/Pause', 'Next']
                                    : preferredMiniButtons,
                              ),
                            ),
                            StreamBuilder<Duration>(
                              stream: AudioService.position,
                              builder: (context, posSnap) {
                                final position = posSnap.data;
                                final totalMs =
                                    mediaItem.duration?.inMilliseconds ?? 0;
                                if (position == null || totalMs <= 0) {
                                  return const SizedBox(height: 2);
                                }
                                final progress =
                                    (position.inMilliseconds / totalMs)
                                        .clamp(0.0, 1.0);
                                return LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 2.5,
                                  backgroundColor: EclipseColors.border(context)
                                      .withOpacity(0.5),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    EclipseColors.primary,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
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
