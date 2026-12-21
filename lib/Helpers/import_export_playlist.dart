import 'dart:convert';
import 'dart:io';

import 'package:blackhole/APIs/api.dart';
import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/Helpers/picker.dart';
import 'package:blackhole/Helpers/songs_count.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive/hive.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

Future<void> exportPlaylist(
  BuildContext context,
  String playlistName,
  String showName,
) async {
  try {
    final String dirPath = await Picker.selectFolder(
      context: context,
      message: AppLocalizations.of(context)!.selectExportLocation,
    );
    if (dirPath == '') {
      ShowSnackBar().showSnackBar(
        context,
        '${AppLocalizations.of(context)!.failedExport} "$showName"',
      );
      return;
    }
    await Hive.openBox(playlistName);
    final Box playlistBox = Hive.box(playlistName);
    final Map songsMap = playlistBox.toMap();
    final String songs = json.encode(songsMap);
    File file;
    try {
      file = await File('$dirPath/$showName.json').create(recursive: true);
    } catch (e) {
      Logger.root.severe(
        'Error creating export playlist file. Retrying with file access permission',
      );
      await [
        Permission.manageExternalStorage,
      ].request();
      file = await File('$dirPath/$showName.json').create(recursive: true);
    }
    await file.writeAsString(songs);
    ShowSnackBar().showSnackBar(
      context,
      '${AppLocalizations.of(context)!.exported} "$showName"',
    );
  } catch (e) {
    Logger.root.severe('Error while exporting playlist', e);
    ShowSnackBar().showSnackBar(
      context,
      AppLocalizations.of(context)!.failedExport,
    );
  }
}

Future<void> sharePlaylist(
  BuildContext context,
  String playlistName,
  String showName,
) async {
  final Directory appDir = await getApplicationDocumentsDirectory();
  final String temp = appDir.path;

  await Hive.openBox(playlistName);
  final Box playlistBox = Hive.box(playlistName);
  final Map songsMap = playlistBox.toMap();
  final String songs = json.encode(songsMap);
  final File file = await File('$temp/$showName.json').create(recursive: true);
  await file.writeAsString(songs);
  final files = <XFile>[XFile(file.path)];
  await Share.shareXFiles(
    files,
    text: AppLocalizations.of(context)!.playlistShareText,
  );
  await Future.delayed(const Duration(seconds: 10), () {});
  if (await file.exists()) {
    await file.delete();
  }
}

Future<List> importFilePlaylist(
  BuildContext? context,
  List playlistNames, {
  String? path,
  bool pickFile = true,
}) async {
  try {
    String temp = '';
    if ((pickFile || path == null) && context != null) {
      try {
        temp = await Picker.selectFile(
          context: context,
          // ext: ['json'],
          message: AppLocalizations.of(context)!.selectJsonImport,
        );
      } catch (e) {
        temp = await Picker.selectFile(
          context: context,
          message: AppLocalizations.of(context)!.selectJsonImport,
        );
      }
    } else {
      if (path != null) {
        temp = path;
      }
    }
    if (temp == '') {
      Logger.root.severe('Error while importing playlist', 'path is empty');
      if (context != null) {
        ShowSnackBar().showSnackBar(
          context,
          AppLocalizations.of(context)!.failedImport,
        );
      }
      return playlistNames;
    }

    Logger.root.info('Got playlist path: $temp');
    final RegExp avoid = RegExp(r'[\.\\\*\:\"\?#/;\|]');
    String playlistName = temp
        .split(RegExp(r'[/\\]'))
        .last
        .replaceAll('.json', '')
        .replaceAll(avoid, '')
        .replaceAll('  ', ' ')
        .trim();

    final File file = File(temp);
    final String finString = await file.readAsString();
    final dynamic decoded = json.decode(finString);
    final Map<String, dynamic> songsMap = {};

    void addSongEntry(dynamic key, Map raw) {
      final map = Map<String, dynamic>.from(raw);
      if (map['track'] is Map && map['title'] == null) {
        final t = Map<String, dynamic>.from(map['track'] as Map);
        map['id'] ??= t['id'] ?? t['uri'];
        map['title'] ??= t['name'] ?? t['title'];
        if (t['artists'] is List && (t['artists'] as List).isNotEmpty) {
          map['artist'] ??= (t['artists'] as List)
              .map((a) => a is Map ? a['name'] : a.toString())
              .join(', ');
        }
        if (t['album'] is Map) {
          map['album'] ??= (t['album'] as Map)['name'];
          final imgs = (t['album'] as Map)['images'];
          if (imgs is List && imgs.isNotEmpty && imgs.first is Map) {
            map['image'] ??= (imgs.first as Map)['url'];
          }
        }
      }
      final id = (map['id'] ?? key ?? 'track_${songsMap.length}').toString();
      map['id'] ??= id;
      map['title'] ??= map['name'] ?? 'Unknown Track';
      map['artist'] ??= 'Unknown Artist';
      map['album'] ??= '';
      songsMap[id] = map;
    }

    bool looksLikeSongMap(Map m) {
      return m.containsKey('title') ||
          m.containsKey('name') ||
          m.containsKey('id') ||
          m.containsKey('url') ||
          m.containsKey('track');
    }

    void extractSongs(dynamic node) {
      if (node is List) {
        for (int i = 0; i < node.length; i++) {
          final item = node[i];
          if (item is Map) {
            addSongEntry('track_$i', item);
          }
        }
      } else if (node is Map) {
        // Check common wrapper keys first
        for (final k in const ['songs', 'tracks', 'items', 'list', 'data']) {
          if (node[k] is List) {
            extractSongs(node[k]);
          }
        }
        if (songsMap.isNotEmpty) return;

        node.forEach((key, value) {
          if (value is Map) {
            if (looksLikeSongMap(value)) {
              addSongEntry(key, value);
            } else {
              extractSongs(value);
            }
          } else if (value is List) {
            extractSongs(value);
          }
        });
      }
    }

    extractSongs(decoded);

    if (songsMap.isEmpty) {
      throw const FormatException('Playlist JSON contains no songs');
    }

    // Enrich songs missing stream URL or artwork so banners & playback work immediately.
    final keysNeedingResolve = songsMap.keys.where((k) {
      final s = songsMap[k] as Map;
      final url = (s['url'] ?? '').toString();
      final img = (s['image'] ?? '').toString();
      return url.isEmpty || !url.startsWith('http') || img.isEmpty;
    }).toList();

    for (int i = 0; i < keysNeedingResolve.length; i += 4) {
      final batch = keysNeedingResolve.skip(i).take(4);
      await Future.wait(
        batch.map((k) async {
          final s = Map<String, dynamic>.from(songsMap[k] as Map);
          final title = (s['title'] ?? '').toString().trim();
          final artist = (s['artist'] ?? '').toString().trim();
          if (title.isEmpty || title == 'Unknown Track') return;
          try {
            final query =
                artist == 'Unknown Artist' ? title : '$title $artist';
            final res = await SaavnAPI()
                .fetchTopSearchResult(query.trim())
                .timeout(const Duration(seconds: 4));
            if (res.isNotEmpty && res.first is Map) {
              final resolved = Map<String, dynamic>.from(res.first as Map);
              songsMap[k] = resolved;
            }
          } catch (_) {}
        }),
      );
    }

    final List songs = songsMap.values.toList();

    if (playlistName.isEmpty) {
      playlistName = 'Playlist ${playlistNames.length}';
    }
    while (playlistNames.contains(playlistName) ||
        await Hive.boxExists(playlistName)) {
      playlistName = '$playlistName (1)';
    }
    playlistNames.add(playlistName);

    final Box playlistBox = Hive.isBoxOpen(playlistName)
        ? Hive.box(playlistName)
        : await Hive.openBox(playlistName);
    await playlistBox.putAll(songsMap);
    await Hive.box('settings').put('playlistNames', playlistNames);

    addSongsCount(
      playlistName,
      songs.length,
      songs.length >= 4 ? songs.sublist(0, 4) : songs.sublist(0, songs.length),
    );

    if (context != null) {
      ShowSnackBar().showSnackBar(
        context,
        '${AppLocalizations.of(context)!.importSuccess} "$playlistName"',
      );
    }
    return playlistNames;
  } catch (e) {
    Logger.root.severe('Error while importing playlist', e);
    if (context != null) {
      ShowSnackBar().showSnackBar(
        context,
        '${AppLocalizations.of(context)!.failedImport}\nError: $e',
      );
    }
  }
  return playlistNames;
}
