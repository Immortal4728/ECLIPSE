import 'package:blackhole/Screens/Library/liked.dart';
import 'package:blackhole/Screens/LocalMusic/downed_songs.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  _LibraryPageState createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  void _openLocalTab(int tabIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DownloadedSongs(
          showPlaylists: true,
          initialTabIndex: tabIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            EclipseHeader(
              eyebrow: 'Offline & Device',
              title: AppLocalizations.of(context)!.library,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EclipseCard(
                    children: [
                      _LibraryActionTile(
                        icon: Icons.download_done_rounded,
                        title: 'Downloaded & Local',
                        subtitle: 'Offline & device tracks',
                        onTap: () => Navigator.pushNamed(context, '/downloads'),
                      ),
                      Divider(
                        height: 1,
                        indent: 62,
                        color: EclipseColors.border(context),
                      ),
                      _LibraryActionTile(
                        icon: Icons.history_rounded,
                        title: 'Listening History',
                        subtitle: AppLocalizations.of(context)!.lastSession,
                        onTap: () => Navigator.pushNamed(context, '/recent'),
                      ),
                      Divider(
                        height: 1,
                        indent: 62,
                        color: EclipseColors.border(context),
                      ),
                      _LibraryActionTile(
                        icon: Icons.favorite_rounded,
                        title: AppLocalizations.of(context)!.favSongs,
                        subtitle: AppLocalizations.of(context)!.favorites,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => LikedSongs(
                              playlistName: 'Favorite Songs',
                              showName: AppLocalizations.of(context)!.favSongs,
                            ),
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        indent: 62,
                        color: EclipseColors.border(context),
                      ),
                      _LibraryActionTile(
                        icon: Icons.queue_music_rounded,
                        title: AppLocalizations.of(context)!.nowPlaying,
                        subtitle: 'Queue shortcut',
                        onTap: () =>
                            Navigator.pushNamed(context, '/nowplaying'),
                      ),
                      Divider(
                        height: 1,
                        indent: 62,
                        color: EclipseColors.border(context),
                      ),
                      _LibraryActionTile(
                        icon: Icons.auto_graph_rounded,
                        title: AppLocalizations.of(context)!.stats,
                        subtitle: 'Your listening breakdown',
                        onTap: () => Navigator.pushNamed(context, '/stats'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.myMusic,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: EclipseColors.textPrimary(context),
                        ),
                      ),
                      Text(
                        'Local MP3 Scanner',
                        style: TextStyle(
                          fontSize: 12,
                          color: EclipseColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.5,
                    children: [
                      _LocalCategoryCard(
                        icon: Icons.music_note_rounded,
                        label: AppLocalizations.of(context)!.songs,
                        onTap: () => _openLocalTab(0),
                      ),
                      _LocalCategoryCard(
                        icon: Icons.album_rounded,
                        label: AppLocalizations.of(context)!.albums,
                        onTap: () => _openLocalTab(1),
                      ),
                      _LocalCategoryCard(
                        icon: Icons.person_rounded,
                        label: AppLocalizations.of(context)!.artists,
                        onTap: () => _openLocalTab(2),
                      ),
                      _LocalCategoryCard(
                        icon: Icons.category_rounded,
                        label: AppLocalizations.of(context)!.genres,
                        onTap: () => _openLocalTab(3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LibraryActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(
        icon,
        color: EclipseColors.accent(context),
        size: 22,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: EclipseColors.textPrimary(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: EclipseColors.textSecondary(context),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: EclipseColors.textSecondary(context),
        size: 20,
      ),
    );
  }
}

class _LocalCategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _LocalCategoryCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EclipseColors.cardElevated(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: EclipseColors.border(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(
                icon,
                color: EclipseColors.accent(context),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: EclipseColors.textPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
