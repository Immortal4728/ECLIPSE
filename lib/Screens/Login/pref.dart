import 'package:blackhole/CustomWidgets/snackbar.dart';
import 'package:blackhole/Helpers/backup_restore.dart';
import 'package:blackhole/Helpers/config.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

class PrefScreen extends StatefulWidget {
  const PrefScreen({super.key});

  @override
  _PrefScreenState createState() => _PrefScreenState();
}

class _PrefScreenState extends State<PrefScreen> {
  static const List<String> languages = [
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
    'Haryanvi',
    'Rajasthani',
    'Odia',
    'Assamese',
  ];

  List<String> preferredLanguage = (Hive.box('settings')
          .get('preferredLanguage', defaultValue: ['Hindi', 'English']) as List)
      .map((e) => e.toString())
      .toList();

  @override
  void initState() {
    super.initState();
    // Keep India hidden as the default region.
    Hive.box('settings').put('region', 'India');
  }

  void _toggleLanguage(String lang) {
    setState(() {
      if (preferredLanguage.contains(lang)) {
        preferredLanguage.remove(lang);
      } else {
        preferredLanguage.add(lang);
      }
      Hive.box('settings').put('preferredLanguage', preferredLanguage);
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = preferredLanguage.isEmpty
        ? 'None selected'
        : '${preferredLanguage.join(', ')} selected';
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () async {
                      await restore(context);
                      GetIt.I<MyTheme>().refresh();
                      if (!mounted) return;
                      Navigator.popAndPushNamed(context, '/');
                    },
                    child: Text(
                      AppLocalizations.of(context)!.restore,
                      style: TextStyle(
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.popAndPushNamed(context, '/');
                    },
                    child: Text(
                      AppLocalizations.of(context)!.skip,
                      style: TextStyle(color: EclipseColors.accent(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'STEP 2 OF 2',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: EclipseColors.accent(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Welcome Aboard! Mind telling us a few things?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                  color: EclipseColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EclipseCard(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: EclipseColors.accentBg(context),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.translate_rounded,
                                  color: EclipseColors.accent(context),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)!.langQue,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            EclipseColors.textPrimary(context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      summary,
                                      maxLines: 2,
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
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      EclipseCard(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Select Languages',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: EclipseColors.textPrimary(context),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: EclipseColors.accentBg(context),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Multi-select',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: EclipseColors.accent(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: languages.map((lang) {
                                final selected =
                                    preferredLanguage.contains(lang);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => _toggleLanguage(lang),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 120),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? EclipseColors.primaryCta(context)
                                          : EclipseColors.card(context),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: selected
                                            ? EclipseColors.primaryCta(context)
                                            : EclipseColors.border(context),
                                      ),
                                    ),
                                    child: Text(
                                      lang,
                                      style: TextStyle(
                                        fontSize: 13,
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
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    if (preferredLanguage.isEmpty) {
                      ShowSnackBar().showSnackBar(
                        context,
                        AppLocalizations.of(context)!.noLangSelected,
                      );
                      return;
                    }
                    Hive.box('settings')
                        .put('preferredLanguage', preferredLanguage);
                    Navigator.popAndPushNamed(context, '/');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EclipseColors.primaryCta(context),
                    foregroundColor: EclipseColors.onPrimaryCta(context),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.finish,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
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
