import 'package:blackhole/CustomWidgets/copy_clipboard.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatefulWidget {
  @override
  _AboutScreenState createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String appVersion = '1.15.8';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      appVersion = packageInfo.version;
    });
  }

  Future<void> _openUrl(String url) async {
    await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = EclipseColors.isDark(context);
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: Stack(
        children: [
          Positioned(
            top: -80,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        EclipseColors.primary.withOpacity(isDark ? 0.18 : 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                EclipseHeader(
                  eyebrow: 'Eclipse Music',
                  title: AppLocalizations.of(context)!.about,
                  trailing: EclipseIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      // App Overview Card
                      EclipseCard(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: EclipseColors.primary
                                          .withOpacity(0.25),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.asset(
                                  'assets/ic_launcher.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          AppLocalizations.of(context)!
                                              .appTitle,
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: EclipseColors.textPrimary(
                                              context,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                EclipseColors.accentBg(context),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            'v$appVersion',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  EclipseColors.accent(context),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Open-source music streaming & local audio player',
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
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Developer Card
                      const EclipseSectionLabel('About the Developer'),
                      EclipseCard(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: EclipseColors.accentBg(context),
                                  border: Border.all(
                                    color: EclipseColors.border(context),
                                  ),
                                ),
                                child: Icon(
                                  Icons.code_rounded,
                                  color: EclipseColors.accent(context),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rishi Chowdary',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            EclipseColors.textPrimary(context),
                                      ),
                                    ),
                                    Text(
                                      'Android App Developer',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: EclipseColors.accent(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => copyToClipboard(
                                  context: context,
                                  text: '@Immortal4728',
                                  displayText: 'Copied @Immortal4728',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: EclipseColors.card(context),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: EclipseColors.border(context),
                                    ),
                                  ),
                                  child: Text(
                                    '@Immortal4728',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color:
                                          EclipseColors.textSecondary(context),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Indie mobile engineer focused on crisp interfaces, low-latency audio DSP, and open-source music players.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: EclipseColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _openUrl(
                                    'https://github.com/Immortal4728/ECLIPSE',
                                  ),
                                  icon: const Icon(
                                    Icons.open_in_new_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('GitHub Repo'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        EclipseColors.primaryCta(context),
                                    foregroundColor:
                                        EclipseColors.onPrimaryCta(context),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openUrl(
                                    'https://github.com/Immortal4728',
                                  ),
                                  icon: Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: EclipseColors.accent(context),
                                  ),
                                  label: Text(
                                    'Star & Follow',
                                    style: TextStyle(
                                      color: EclipseColors.textPrimary(context),
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color: EclipseColors.border(context),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Project & License Card (GPL-3.0 + attribution preserved)
                      const EclipseSectionLabel('Project & License'),
                      EclipseCard(
                        children: [
                          ListTile(
                            onTap: () => _openUrl(
                              'https://github.com/Immortal4728/ECLIPSE',
                            ),
                            title: Text(
                              'Source Code',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              'github.com/Immortal4728/ECLIPSE',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                              color: EclipseColors.textSecondary(context),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          ListTile(
                            title: Text(
                              'License',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              'GNU General Public License v3.0 (GPL-3.0)',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.gavel_rounded,
                              size: 18,
                              color: EclipseColors.accent(context),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: 16,
                            color: EclipseColors.border(context),
                          ),
                          ListTile(
                            title: Text(
                              'Open-Source Attribution',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            subtitle: Text(
                              'Modified from BlackHole by Ankit Sangwan under GPL-3.0.',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          AppLocalizations.of(context)!.madeBy,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: EclipseColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
