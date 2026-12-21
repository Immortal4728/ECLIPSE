import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:blackhole/APIs/api.dart';
import 'package:blackhole/Helpers/mediaitem_converter.dart';
import 'package:blackhole/Screens/Player/audioplayer.dart';
import 'package:blackhole/Services/youtube_services.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:logging/logging.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';

// ignore: avoid_classes_with_only_static_members
class PlayerInvoke {
  static final AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();

  static Future<void> init({
    required List songsList,
    required int index,
    bool fromMiniplayer = false,
    bool? isOffline,
    bool recommend = true,
    bool fromDownloads = false,
    bool shuffle = false,
    String? playlistBox,
  }) async {
    final int globalIndex = index < 0 ? 0 : index;
    bool? offline = isOffline;
    final List finalList = songsList.toList();
    if (shuffle) finalList.shuffle();
    if (offline == null) {
      if (audioHandler.mediaItem.value?.extras!['url'].startsWith('http')
          as bool) {
        offline = false;
      } else {
        offline = true;
      }
    } else {
      offline = offline;
    }

    if (!fromMiniplayer) {
      if (Platform.isIOS) {
        // Don't know why but it fixes the playback issue with iOS Side
        audioHandler.stop();
      }
      if (offline) {
        if (fromDownloads) {
          await setDownValues(finalList, globalIndex);
        } else if (Platform.isWindows || Platform.isLinux) {
          await setOffDesktopValues(finalList, globalIndex);
        } else {
          await setOffValues(finalList, globalIndex);
        }
      } else {
        await setValues(
          finalList,
          globalIndex,
          recommend: recommend,
          // playlistBox: playlistBox,
        );
      }
    }
  }

  static MediaItem setTags(
    SongModel response,
    Directory tempDir,
  ) {
    String playTitle = response.title;
    if (playTitle.trim().isEmpty) {
      playTitle = response.displayNameWOExt;
    }
    String playArtist = response.artist ?? 'Unknown';
    if (playArtist == '<unknown>' || playArtist.trim().isEmpty) {
      playArtist = 'Unknown';
    }

    final String playAlbum = response.album ?? 'Local Audio';
    final int playDuration = response.duration ?? 180000;
    final String imagePath = '${tempDir.path}/cover.jpg';
    final String playableUrl =
        (response.uri != null && response.uri!.isNotEmpty)
            ? response.uri!
            : response.data;

    return MediaItem(
      id: response.id.toString(),
      album: playAlbum,
      duration: Duration(milliseconds: playDuration),
      title: playTitle.split('(')[0].trim().isEmpty
          ? playTitle
          : playTitle.split('(')[0].trim(),
      artist: playArtist,
      genre: response.genre ?? 'Local',
      artUri: Uri.file(imagePath),
      extras: {
        'url': playableUrl,
        'date_added': response.dateAdded,
        'date_modified': response.dateModified,
        'size': response.size,
        'year': response.getMap['year'],
      },
    );
  }

  static Future<void> setOffDesktopValues(List response, int index) async {
    final tempDir = await getTemporaryDirectory();
    final File file = File('${tempDir.path}/cover.jpg');
    if (!await file.exists()) {
      final byteData = await rootBundle.load('assets/cover.jpg');
      await file.writeAsBytes(
        byteData.buffer
            .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
      );
    }
    final List<MediaItem> queue = [];
    queue.addAll(
      response.map(
        (song) => MediaItem(
          id: song['id'].toString(),
          album: song['album'].toString(),
          artist: song['artist'].toString(),
          duration: Duration(
            seconds: double.tryParse(
                  (song['duration'] == null || song['duration'] == 'null')
                      ? '180'
                      : song['duration'].toString(),
                )?.round() ??
                180,
          ),
          title: song['title'].toString(),
          artUri: Uri.file(file.path),
          genre: song['genre'].toString(),
          extras: {
            'url': song['path'].toString(),
            'subtitle': song['subtitle'],
            'quality': song['quality'],
          },
        ),
      ),
    );
    await updateNplay(queue, index);
  }

  static Future<void> setOffValues(List response, int index) async {
    if (response.isEmpty) return;
    final safeIndex = index.clamp(0, response.length - 1);
    final tempDir = await getTemporaryDirectory();
    final File file = File('${tempDir.path}/cover.jpg');
    if (!await file.exists()) {
      final byteData = await rootBundle.load('assets/cover.jpg');
      await file.writeAsBytes(
        byteData.buffer
            .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
      );
    }
    final tappedItem = setTags(response[safeIndex] as SongModel, tempDir);
    await updateNplay([tappedItem], 0);

    // Append remaining local tracks (up to 40) after playback has started
    // so ExoPlayer never stalls preparing 150+ local URIs upfront.
    if (response.length > 1) {
      final rest = <MediaItem>[];
      for (int i = safeIndex + 1;
          i < response.length && rest.length < 40;
          i++) {
        rest.add(setTags(response[i] as SongModel, tempDir));
      }
      if (rest.isNotEmpty) {
        audioHandler.addQueueItems(rest);
      }
    }
  }

  static Future<void> setDownValues(List response, int index) async {
    final List<MediaItem> queue = [];
    queue.addAll(
      response.map(
        (song) => MediaItemConverter.downMapToMediaItem(song as Map),
      ),
    );
    await updateNplay(queue, index);
  }

  static Future<void> refreshYtLink(Map playItem) async {
    // final bool cacheSong =
    // Hive.box('settings').get('cacheSong', defaultValue: true) as bool;
    final int expiredAt = int.parse((playItem['expire_at'] ?? '0').toString());
    if ((DateTime.now().millisecondsSinceEpoch ~/ 1000) + 350 > expiredAt) {
      Logger.root.info(
        'before service | youtube link expired for ${playItem["title"]}',
      );
      if (Hive.box('ytlinkcache').containsKey(playItem['id'])) {
        final Map cache =
            await Hive.box('ytlinkcache').get(playItem['id']) as Map;
        final int expiredAt = int.parse((cache['expire_at'] ?? '0').toString());
        // final String wasCacheEnabled = cache['cached'].toString();
        if ((DateTime.now().millisecondsSinceEpoch ~/ 1000) + 350 > expiredAt) {
          Logger.root
              .info('youtube link expired in cache for ${playItem["title"]}');
          final newData =
              await YouTubeServices().refreshLink(playItem['id'].toString());
          Logger.root.info(
            'before service | received new link for ${playItem["title"]}',
          );
          if (newData != null) {
            playItem['url'] = newData['url'];
            playItem['duration'] = newData['duration'];
            playItem['expire_at'] = newData['expire_at'];
          }
        } else {
          Logger.root
              .info('youtube link found in cache for ${playItem["title"]}');
          playItem['url'] = cache['url'];
          playItem['expire_at'] = cache['expire_at'];
        }
      } else {
        final newData =
            await YouTubeServices().refreshLink(playItem['id'].toString());
        Logger.root.info(
          'before service | received new link for ${playItem["title"]}',
        );
        if (newData != null) {
          playItem['url'] = newData['url'];
          playItem['duration'] = newData['duration'];
          playItem['expire_at'] = newData['expire_at'];
        }
      }
    }
  }

  static Future<void> _ensurePlayable(Map item) async {
    final currentUrl = (item['url'] ?? '').toString();
    if (item['genre'] == 'YouTube') {
      await refreshYtLink(item);
      if ((item['url'] ?? '').toString().isNotEmpty) return;
      final fallback = await YouTubeServices().formatVideoFromId(
        id: (item['id'] ?? '').toString(),
        data: item,
      );
      if (fallback != null) {
        item.addAll(fallback);
        return;
      }
    }
    if (currentUrl.isEmpty || !currentUrl.startsWith('http')) {
      final title = (item['title'] ?? '').toString().trim();
      final artist = (item['artist'] ?? '').toString().trim();
      if (title.isEmpty) return;
      try {
        final query = artist == 'Unknown Artist' ? title : '$title $artist';
        final results = await SaavnAPI()
            .fetchTopSearchResult(query.trim())
            .timeout(const Duration(seconds: 5));
        if (results.isNotEmpty && results.first is Map) {
          final resolved = Map<String, dynamic>.from(results.first as Map);
          // Preserve original id if needed, or update playable fields
          item['url'] = resolved['url'];
          item['lowUrl'] = resolved['lowUrl'];
          item['highUrl'] = resolved['highUrl'];
          item['320kbps'] = resolved['320kbps'];
          item['duration'] ??= resolved['duration'];
          if ((item['image'] ?? '').toString().isEmpty ||
              item['image'].toString() == 'null') {
            item['image'] = resolved['image'];
          }
          if ((item['album'] ?? '').toString().isEmpty) {
            item['album'] = resolved['album'];
          }
        }
      } catch (e) {
        Logger.root.warning('Auto-resolve failed for "$title": $e');
      }
    }
  }

  static Future<void> setValues(
    List response,
    int index, {
    bool recommend = true,
    // String? playlistBox,
  }) async {
    final List<MediaItem> queue = [];
    final Map playItem = response[index] as Map;
    final Map? nextItem =
        index == response.length - 1 ? null : response[index + 1] as Map;
    await _ensurePlayable(playItem);
    if (nextItem != null) {
      await _ensurePlayable(nextItem);
    }

    queue.addAll(
      response.map(
        (song) => MediaItemConverter.mapToMediaItem(
          song as Map,
          autoplay: recommend,
          // playlistBox: playlistBox,
        ),
      ),
    );
    await updateNplay(queue, index);
  }

  static Future<void> updateNplay(List<MediaItem> queue, int index) async {
    await audioHandler.setShuffleMode(AudioServiceShuffleMode.none);
    await audioHandler.updateQueue(queue);
    await audioHandler.customAction('skipToIndex', {'index': index});
    // Do NOT await play(): just_audio's play() Future completes only when
    // playback ends/pauses, which would block callers indefinitely.
    audioHandler.play();
    final String repeatMode =
        Hive.box('settings').get('repeatMode', defaultValue: 'None').toString();
    final bool enforceRepeat =
        Hive.box('settings').get('enforceRepeat', defaultValue: false) as bool;
    if (enforceRepeat) {
      switch (repeatMode) {
        case 'None':
          audioHandler.setRepeatMode(AudioServiceRepeatMode.none);
          break;
        case 'All':
          audioHandler.setRepeatMode(AudioServiceRepeatMode.all);
          break;
        case 'One':
          audioHandler.setRepeatMode(AudioServiceRepeatMode.one);
          break;
        default:
          break;
      }
    } else {
      audioHandler.setRepeatMode(AudioServiceRepeatMode.none);
      Hive.box('settings').put('repeatMode', 'None');
    }
  }
}
