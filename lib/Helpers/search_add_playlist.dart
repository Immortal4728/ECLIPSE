import 'dart:convert';

import 'package:blackhole/APIs/api.dart';
import 'package:blackhole/APIs/spotify_api.dart';
import 'package:blackhole/CustomWidgets/gradient_containers.dart';
import 'package:blackhole/Helpers/playlist.dart';
import 'package:blackhole/Services/youtube_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:http/http.dart';
import 'package:logging/logging.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

// ignore: avoid_classes_with_only_static_members
class SearchAddPlaylist {
  static Future<Map> addYtPlaylist(String inLink) async {
    final String trimmed = inLink.trim();
    try {
      String? playlistId;
      final RegExpMatch? match =
          RegExp(r'[?&]list=([a-zA-Z0-9_-]+)').firstMatch(trimmed);
      if (match != null) {
        playlistId = match.group(1);
      } else if (RegExp(r'^[a-zA-Z0-9_-]{12,}$').hasMatch(trimmed)) {
        playlistId = trimmed;
      }
      if (playlistId != null && playlistId.isNotEmpty) {
        final Playlist metadata =
            await YouTubeServices().getPlaylistDetails(playlistId);
        final List<Video> tracks =
            await YouTubeServices().getPlaylistSongs(playlistId);
        return {
          'title': metadata.title,
          'image': metadata.thumbnails.standardResUrl,
          'author': metadata.author,
          'description': metadata.description,
          'tracks': tracks,
          'count': tracks.length,
        };
      }
      return {};
    } catch (e) {
      Logger.root.severe('Error while adding YT playlist: $e');
      return {};
    }
  }

  static Future<Map> addSpotifyPlaylist(
    String title,
    String accessToken,
    String playlistId,
  ) async {
    try {
      final List tracks =
          await SpotifyApi().getAllTracksOfPlaylist(accessToken, playlistId);
      return {
        'title': title,
        'count': tracks.length,
        'tracks': tracks,
      };
    } catch (e) {
      Logger.root.severe('Error while adding Spotify playlist: $e');
      return {};
    }
  }

  static Future<Map> addRessoPlaylist(String inLink) async {
    try {
      final RegExpMatch? id = RegExp(r'.*?id\=(.*)&').firstMatch('$inLink&');
      if (id != null) {
        final List tracks = await getRessoSongs(playlistId: id[1]!);
        return {
          'title': 'Resso Playlist',
          'count': tracks.length,
          'tracks': tracks,
        };
      } else {
        final Request req = Request('Get', Uri.parse(inLink))
          ..followRedirects = false;
        final Client baseClient = Client();
        final StreamedResponse response = await baseClient.send(req);
        final Uri redirectUri =
            Uri.parse(response.headers['location'].toString());
        baseClient.close();
        final RegExpMatch? id2 =
            RegExp(r'.*?id\=(.*)&').firstMatch('$redirectUri&');
        if (id2 != null) {
          final List tracks = await getRessoSongs(playlistId: id2[1]!);
          return {
            'title': 'Resso Playlist',
            'count': tracks.length,
            'tracks': tracks,
          };
        }
      }
      return {};
    } catch (e) {
      Logger.root.severe('Error while adding Resso playlist: $e');
      return {};
    }
  }

  static Future<List> getRessoSongs({required String playlistId}) async {
    const url = 'https://api.resso.app/resso/playlist/detail?playlist_id=';
    final Uri link = Uri.parse(url + playlistId);
    final Response response = await get(link);
    if (response.statusCode != 200) {
      return [];
    }
    final res = await jsonDecode(response.body);
    return res['tracks'] as List;
  }

  static Future<Map> addJioSaavnPlaylist(String inLink) async {
    try {
      final String id = inLink.split('/').last;
      if (id != '') {
        final Map data =
            await SaavnAPI().getSongFromToken(id, 'playlist', n: -1);
        return {
          'title': data['title'],
          'count': data['list'].length,
          'tracks': data['list'],
        };
      }
      return {};
    } catch (e) {
      Logger.root.severe('Error while adding JioSaavn playlist: $e');
      return {};
    }
  }

  static Stream<Map> ytSongsAdder(String playName, List tracks) async* {
    int done = 0;
    for (final track in tracks) {
      String trackName = '';
      Video? ytVideo;
      try {
        ytVideo = track as Video;
        trackName = ytVideo.title;
      } catch (_) {}

      if (trackName.isNotEmpty) {
        bool added = false;
        try {
          final List result = await SaavnAPI()
              .fetchTopSearchResult(trackName.split('|')[0])
              .timeout(const Duration(seconds: 5));
          if (result.isNotEmpty && result[0] is Map) {
            await addMapToPlaylist(playName, Map.from(result[0] as Map));
            added = true;
          }
        } catch (e) {
          Logger.root.warning('JioSaavn lookup skipped for "$trackName": $e');
        }
        if (!added && ytVideo != null) {
          try {
            final formatted = await YouTubeServices().formatVideo(
              video: ytVideo,
              quality: 'High',
              getUrl: false,
            );
            if (formatted != null) {
              await addMapToPlaylist(playName, formatted);
            }
          } catch (e) {
            Logger.root.severe('Error adding YT track "$trackName": $e');
          }
        }
      }
      yield {'done': ++done, 'name': trackName};
    }
  }

  static Stream<Map> spotifySongsAdder(String playName, List tracks) async* {
    int done = 0;
    for (final track in tracks) {
      String? trackName;
      String? artistName;
      try {
        trackName = track['track']['name'].toString();
        artistName = (track['track']['artists'] as List)
            .map((e) => e['name'])
            .toList()
            .join(', ');
        yield {'done': ++done, 'name': '$trackName - $artistName'};
      } catch (e) {
        yield {'done': ++done, 'name': ''};
      }
      try {
        final List result =
            await SaavnAPI().fetchTopSearchResult('$trackName by $artistName');
        addMapToPlaylist(playName, result[0] as Map);
      } catch (e) {
        Logger.root.severe('Error in $done: $e');
      }
    }
  }

  static Stream<Map> ressoSongsAdder(String playName, List tracks) async* {
    int done = 0;
    for (final track in tracks) {
      String? trackName;
      String? artistName;
      try {
        trackName = track['name'].toString();
        artistName = (track['artists'] as List)
            .map((e) => e['name'])
            .toList()
            .join(', ');

        yield {'done': ++done, 'name': '$trackName - $artistName'};
      } catch (e) {
        yield {'done': ++done, 'name': ''};
      }
      try {
        final List result =
            await SaavnAPI().fetchTopSearchResult('$trackName by $artistName');
        addMapToPlaylist(playName, result[0] as Map);
      } catch (e) {
        Logger.root.severe('Error in $done: $e');
      }
    }
  }

  static Future<void> showProgress(
    int total,
    BuildContext cxt,
    Stream songAdd,
  ) async {
    if (total != 0) {
      await showModalBottomSheet(
        isDismissible: false,
        backgroundColor: Colors.transparent,
        context: cxt,
        builder: (BuildContext context) {
          return StatefulBuilder(
            builder: (BuildContext context, StateSetter setStt) {
              return BottomGradientContainer(
                child: SizedBox(
                  height: 300,
                  width: 300,
                  child: StreamBuilder<Object>(
                    stream: songAdd as Stream<Object>?,
                    builder: (ctxt, AsyncSnapshot snapshot) {
                      final Map? data = snapshot.data as Map?;
                      final int done = (data ?? const {})['done'] as int? ?? 0;
                      final String name =
                          (data ?? const {})['name'] as String? ?? '';
                      if (snapshot.connectionState == ConnectionState.done ||
                          done >= total) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (Navigator.canPop(ctxt)) {
                            Navigator.pop(ctxt);
                          }
                        });
                      }
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Center(
                            child: Text(
                              AppLocalizations.of(context)!.convertingSongs,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          SizedBox(
                            height: 80,
                            width: 80,
                            child: Stack(
                              children: [
                                Center(
                                  child: Text('$done / $total'),
                                ),
                                Center(
                                  child: SizedBox(
                                    height: 77,
                                    width: 77,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Theme.of(ctxt).colorScheme.secondary,
                                      ),
                                      value: done / total,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Center(
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      );
    }
  }
}
