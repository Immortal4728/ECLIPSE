import 'dart:io';

import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/Helpers/config.dart';
import 'package:blackhole/Helpers/picker.dart';
import 'package:blackhole/Screens/Settings/backup_and_restore.dart';
import 'package:blackhole/Screens/Settings/theme.dart';
import 'package:blackhole/Services/ext_storage_provider.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

class NewSettingsPage extends StatefulWidget {
  final Function? callback;
  const NewSettingsPage({this.callback});

  @override
  State<NewSettingsPage> createState() => _NewSettingsPageState();
}

class _NewSettingsPageState extends State<NewSettingsPage>
    with AutomaticKeepAliveClientMixin<NewSettingsPage> {
  final Box settingsBox = Hive.box('settings');
  final MyTheme currentTheme = GetIt.I<MyTheme>();

  bool _langExpanded = false;
  static const List<String> _languages = [
    'Hindi',
    'English',
    'Punjabi',
    'Tamil',
    'Telugu',
    'Marathi',
    'Gujarati',
    'Bengali',
    'Kannada',
    'Malayalam',
    'Bhojpuri',
    'Urdu',
  ];

  @override
  bool get wantKeepAlive => true;

  Future<String> _getCacheSize() async {
    try {
      final path = Hive.box('cache').path;
      if (path == null) return 'Clear';
      final bytes = await File(path).length();
      if (bytes < 1024) return 'Clear';
      if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(0)} KB · Clear';
      }
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB · Clear';
    } catch (_) {
      return 'Clear';
    }
  }

  Future<void> _pickDownloadLocation() async {
    final path = await ExtStorageProvider.getExtStorage(
          dirName: 'Music',
          writeAccess: true,
        ) ??
        await Picker.selectFolder(
          context: context,
          message: AppLocalizations.of(context)!.downLocation,
        );
    if (path != null && path.isNotEmpty) {
      await settingsBox.put('downloadPath', path);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isTab = widget.callback != null;

    return Scaffold(
      backgroundColor: isTab ? Colors.transparent : EclipseColors.bg(context),
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder(
          valueListenable: settingsBox.listenable(),
          builder: (context, Box box, _) {
            final streamQuality = box.get(
              'streamingQuality',
              defaultValue: '320 kbps',
            ) as String;
            final ytQuality = box.get(
              'ytQuality',
              defaultValue: 'High',
            ) as String;
            final downloadQuality = box.get(
              'downloadQuality',
              defaultValue: '320 kbps',
            ) as String;
            final downloadPath = box.get(
              'downloadPath',
              defaultValue: '/storage/emulated/0/Music/Eclipse',
            ) as String;
            final List<String> preferredLangs = (box.get(
              'preferredLanguage',
              defaultValue: ['Hindi', 'English'],
            ) as List)
                .map((e) => e.toString())
                .toList();
            final isDark = box.get('darkMode', defaultValue: true) as bool;

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                EclipseHeader(
                  eyebrow: 'App Preferences',
                  title: AppLocalizations.of(context)!.settings,
                  leading: isTab
                      ? null
                      : EclipseIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.pop(context),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Music & Playback
                      const EclipseSectionLabel('Music & Playback'),
                      EclipseCard(
                        children: [
                          _DropdownSettingRow(
                            title: AppLocalizations.of(context)!.streamQuality,
                            subtitle: 'JioSaavn audio bitrate',
                            value: streamQuality,
                            items: const ['96 kbps', '160 kbps', '320 kbps'],
                            onChanged: (val) {
                              box.put('streamingQuality', val);
                              box.put('streamingWifiQuality', val);
                            },
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          _DropdownSettingRow(
                            title:
                                AppLocalizations.of(context)!.ytStreamQuality,
                            subtitle: 'Preferred YouTube stream',
                            value: ytQuality,
                            items: const ['Low', 'High'],
                            onChanged: (val) {
                              box.put('ytQuality', val);
                              box.put('ytDownloadQuality', val);
                            },
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          // Expandable Music Language chips
                          InkWell(
                            onTap: () => setState(() {
                              _langExpanded = !_langExpanded;
                            }),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)!
                                              .musicLang,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: EclipseColors.textPrimary(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          preferredLangs.isEmpty
                                              ? 'None selected'
                                              : preferredLangs.join(', '),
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
                                  AnimatedRotation(
                                    turns: _langExpanded ? 0.25 : 0,
                                    duration:
                                        const Duration(milliseconds: 140),
                                    child: Icon(
                                      Icons.chevron_right_rounded,
                                      color:
                                          EclipseColors.textSecondary(context),
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_langExpanded)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _languages.map((lang) {
                                    final selected =
                                        preferredLangs.contains(lang);
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () {
                                        final updated =
                                            List<String>.from(preferredLangs);
                                        if (selected) {
                                          updated.remove(lang);
                                        } else {
                                          updated.add(lang);
                                        }
                                        box.put('preferredLanguage', updated);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? EclipseColors.primaryCta(
                                                  context,
                                                )
                                              : EclipseColors.card(context),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: selected
                                                ? EclipseColors.primaryCta(
                                                    context,
                                                  )
                                                : EclipseColors.border(context),
                                          ),
                                        ),
                                        child: Text(
                                          lang,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: selected
                                                ? EclipseColors.onPrimaryCta(
                                                    context,
                                                  )
                                                : EclipseColors.textSecondary(
                                                    context,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          // Cache clear
                          FutureBuilder<String>(
                            future: _getCacheSize(),
                            builder: (context, snap) {
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 2,
                                ),
                                title: Text(
                                  AppLocalizations.of(context)!.cache,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: EclipseColors.textPrimary(context),
                                  ),
                                ),
                                subtitle: Text(
                                  'Cached songs & artwork',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        EclipseColors.textSecondary(context),
                                  ),
                                ),
                                trailing: Text(
                                  snap.data ?? 'Clear',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: EclipseColors.accent(context),
                                  ),
                                ),
                                onTap: () async {
                                  await Hive.box('cache').clear();
                                  await Hive.box('ytlinkcache').clear();
                                  if (!mounted) return;
                                  setState(() {});
                                  ShowSnackBar().showSnackBar(
                                    context,
                                    'Cache cleared',
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Downloads
                      const EclipseSectionLabel('Downloads'),
                      EclipseCard(
                        children: [
                          _DropdownSettingRow(
                            title: AppLocalizations.of(context)!.downQuality,
                            subtitle: 'Offline MP3/M4A quality',
                            value: downloadQuality,
                            items: const ['96 kbps', '160 kbps', '320 kbps'],
                            onChanged: (val) {
                              box.put('downloadQuality', val);
                            },
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            title: Text(
                              AppLocalizations.of(context)!.downLocation,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              downloadPath,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.folder_outlined,
                              color: EclipseColors.textSecondary(context),
                              size: 20,
                            ),
                            onTap: _pickDownloadLocation,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Theme & Data
                      const EclipseSectionLabel('Theme & Data'),
                      EclipseCard(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            title: Text(
                              AppLocalizations.of(context)!.theme,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              'Light / Dark / Accent',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: isDark,
                                  activeColor: EclipseColors.primary,
                                  onChanged: (val) {
                                    currentTheme.switchTheme(
                                      isDark: val,
                                      useSystemTheme: false,
                                    );
                                  },
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: EclipseColors.textSecondary(context),
                                  size: 20,
                                ),
                              ],
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    ThemePage(callback: widget.callback),
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            title: Text(
                              AppLocalizations.of(context)!.backNRest,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              'Export or restore local data',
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
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const BackupAndRestorePage(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // About (matches Stitch settings export!)
                      EclipseCard(
                        children: [
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            title: Text(
                              AppLocalizations.of(context)!.about,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: EclipseColors.textSecondary(context),
                              size: 20,
                            ),
                            onTap: () => Navigator.pushNamed(context, '/about'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DropdownSettingRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _DropdownSettingRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.last;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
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
      trailing: DropdownButton<String>(
        value: safeValue,
        underline: const SizedBox(),
        dropdownColor: EclipseColors.cardElevated(context),
        icon: const SizedBox.shrink(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: EclipseColors.accent(context),
        ),
        items: items
            .map(
              (item) => DropdownMenuItem<String>(
                value: item,
                child: Text(item),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) onChanged(val);
        },
      ),
    );
  }
}
