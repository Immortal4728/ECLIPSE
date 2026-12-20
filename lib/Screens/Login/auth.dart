import 'package:blackhole/Helpers/backup_restore.dart';
import 'package:blackhole/Helpers/config.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class AuthScreen extends StatefulWidget {
  @override
  _AuthScreenState createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController controller = TextEditingController();
  final Uuid uuid = const Uuid();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _addUserData(String name) async {
    await Hive.box('settings').put('name', name.trim());
    final String userId = uuid.v1();
    await Hive.box('settings').put('userId', userId);
  }

  Future<void> _submit() async {
    final trimmed = controller.text.trim();
    await _addUserData(
      trimmed.isEmpty ? AppLocalizations.of(context)!.guest : trimmed,
    );
    if (!mounted) return;
    Navigator.popAndPushNamed(context, '/pref');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = EclipseColors.isDark(context);
    return Scaffold(
      backgroundColor: EclipseColors.bg(context),
      body: Stack(
        children: [
          // Subtle cosmic violet ambient glow
          Positioned(
            top: -90,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      EclipseColors.primary.withOpacity(isDark ? 0.24 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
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
                        onPressed: () async {
                          await _addUserData(
                            AppLocalizations.of(context)!.guest,
                          );
                          if (!mounted) return;
                          Navigator.popAndPushNamed(context, '/pref');
                        },
                        child: Text(
                          AppLocalizations.of(context)!.skip,
                          style: TextStyle(
                            color: EclipseColors.accent(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.1),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: EclipseColors.primary
                                        .withOpacity(0.28),
                                    blurRadius: 24,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/ic_launcher.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Eclipse Music.',
                              style: TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                height: 1.08,
                                color: EclipseColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Ad-free streaming, offline downloads, and local audio in one place.',
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.45,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: EclipseColors.cardElevated(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: EclipseColors.border(context),
                                ),
                              ),
                              child: TextField(
                                controller: controller,
                                style: TextStyle(
                                  color: EclipseColors.textPrimary(context),
                                  fontSize: 15,
                                ),
                                cursorColor: EclipseColors.accent(context),
                                textCapitalization: TextCapitalization.words,
                                keyboardType: TextInputType.name,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  icon: Icon(
                                    Icons.person_rounded,
                                    color: EclipseColors.accent(context),
                                    size: 20,
                                  ),
                                  hintText:
                                      AppLocalizations.of(context)!.enterName,
                                  hintStyle: TextStyle(
                                    color: EclipseColors.textSecondary(context)
                                        .withOpacity(0.75),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      EclipseColors.primaryCta(context),
                                  foregroundColor:
                                      EclipseColors.onPrimaryCta(context),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: Text(
                                  AppLocalizations.of(context)!.getStarted,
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
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: EclipseColors.textSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'All of your data is stored locally on your device only',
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
          ),
        ],
      ),
    );
  }
}
