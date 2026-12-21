import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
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
          // Subtle eclipse orb & concentric orbital rings matching Stitch dark design
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _EclipseOrbPainter(
                  accentColor: EclipseColors.primary,
                  bgColor: EclipseColors.bg(context),
                  isDark: isDark,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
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
                            const SizedBox(height: 28),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? EclipseColors.surfaceCardDark
                                    : EclipseColors.cardElevated(context),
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
                                    Icons.person_outline_rounded,
                                    color: EclipseColors.textSecondary(context),
                                    size: 20,
                                  ),
                                  hintText:
                                      AppLocalizations.of(context)!.enterName,
                                  hintStyle: TextStyle(
                                    color: EclipseColors.textSecondary(context)
                                        .withOpacity(0.8),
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
                          size: 14,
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

class _EclipseOrbPainter extends CustomPainter {
  final Color accentColor;
  final Color bgColor;
  final bool isDark;

  _EclipseOrbPainter({
    required this.accentColor,
    required this.bgColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.14, size.height * 0.31);
    final orbRadius = size.width * 0.23;

    // Soft outer corona glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withOpacity(isDark ? 0.16 : 0.10),
          accentColor.withOpacity(isDark ? 0.05 : 0.03),
          Colors.transparent,
        ],
        stops: const [0.45, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: orbRadius * 2.1));
    canvas.drawCircle(center, orbRadius * 2.1, glowPaint);

    // Subtle concentric orbital rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 5; i++) {
      final r = orbRadius * (1.1 + i * 0.52);
      ringPaint.color = accentColor.withOpacity((0.12 - i * 0.018).clamp(0.02, 0.12));
      canvas.drawCircle(center, r, ringPaint);
    }

    // Dark eclipse core + luminous rim
    final corePaint = Paint()..color = bgColor.withOpacity(0.96);
    canvas.drawCircle(center, orbRadius * 0.92, corePaint);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accentColor.withOpacity(isDark ? 0.32 : 0.20);
    canvas.drawCircle(center, orbRadius * 0.94, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _EclipseOrbPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.bgColor != bgColor ||
      oldDelegate.isDark != isDark;
}
