import 'package:blackhole/CustomWidgets/like_button.dart';
import 'package:blackhole/CustomWidgets/miniplayer.dart';
import 'package:blackhole/Services/player_service.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';

class RecentlyPlayed extends StatefulWidget {
  @override
  _RecentlyPlayedState createState() => _RecentlyPlayedState();
}

class _RecentlyPlayedState extends State<RecentlyPlayed> {
  List _songs = [];

  @override
  void initState() {
    super.initState();
    _songs = List.from(
      Hive.box('cache').get('recentSongs', defaultValue: []) as List,
    );
  }

  void _clearAll() {
    Hive.box('cache').put('recentSongs', []);
    setState(() {
      _songs = [];
    });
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
              eyebrow: 'Library',
              title: 'Listening History',
              leading: EclipseIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => Navigator.pop(context),
              ),
              trailing: _songs.isEmpty
                  ? null
                  : EclipseIconButton(
                      icon: Icons.clear_all_rounded,
                      tooltip: AppLocalizations.of(context)!.clearAll,
                      onTap: _clearAll,
                    ),
            ),
            Expanded(
              child: _songs.isEmpty
                  ? Center(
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
                                Icons.history_rounded,
                                size: 32,
                                color: EclipseColors.accent(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No Listening History Yet',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Songs you play will show up here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '${_songs.length} Recent Tracks · Swipe left to remove',
                            style: TextStyle(
                              fontSize: 12,
                              color: EclipseColors.textSecondary(context),
                            ),
                          ),
                        ),
                        EclipseCard(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          children: [
                            for (int index = 0; index < _songs.length; index++)
                              if (_songs[index] is Map) ...[
                                Dismissible(
                                  key: Key(
                                    '${_songs[index]['id']}_$index',
                                  ),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 18),
                                    color: EclipseColors.error.withOpacity(0.2),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: EclipseColors.error,
                                    ),
                                  ),
                                  onDismissed: (_) {
                                    setState(() {
                                      _songs.removeAt(index);
                                    });
                                    Hive.box('cache')
                                        .put('recentSongs', _songs);
                                  },
                                  child: ListTile(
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
                                          imageUrl:
                                              (_songs[index]['image'] ?? '')
                                                  .toString()
                                                  .replaceAll(
                                                    'http:',
                                                    'https:',
                                                  ),
                                          errorWidget: (_, __, ___) =>
                                              Image.asset(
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
                                      '${_songs[index]["title"] ?? "Unknown"}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            EclipseColors.textPrimary(context),
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${_songs[index]["artist"] ?? ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: EclipseColors.textSecondary(
                                          context,
                                        ),
                                      ),
                                    ),
                                    trailing: LikeButton(
                                      mediaItem: null,
                                      data: _songs[index] as Map,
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
                    ),
            ),
            MiniPlayer(),
          ],
        ),
      ),
    );
  }
}
