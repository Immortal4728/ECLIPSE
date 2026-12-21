import 'dart:math';

import 'package:blackhole/Screens/Player/audioplayer.dart';
import 'package:blackhole/theme/eclipse_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

/// Dialog wrapper kept for the Now Playing popup menu.
class Equalizer extends StatelessWidget {
  const Equalizer({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: EclipseColors.bg(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: const EqualizerPage(isDialog: true),
      ),
    );
  }
}

/// Pixel-matched Stitch Equalizer wired to real AndroidEqualizer &
/// AndroidLoudnessEnhancer DSP effects.
class EqualizerPage extends StatefulWidget {
  final bool isDialog;
  const EqualizerPage({super.key, this.isDialog = false});

  @override
  State<EqualizerPage> createState() => _EqualizerPageState();
}

class _EqualizerPageState extends State<EqualizerPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => !widget.isDialog;
  final AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();
  final Box settingsBox = Hive.box('settings');

  late bool enabled;
  late String activePreset;
  late double preampDb;
  late bool limiterEnabled;
  late double bassBoost; // 0..100
  late double virtualizer; // 0..100
  late bool loudnessEnabled;

  // Base 5-band gains in dB (-12..+12) before Bass/Virtualizer shaping
  List<double> baseGains = [6.0, 4.0, 0.0, 2.0, 3.0];
  List<double> bandFreqs = [60, 230, 910, 3600, 14000];
  double hwMinDb = -12.0;
  double hwMaxDb = 12.0;
  bool hwReady = false;
  bool loading = false;

  static const Map<String, List<double>> _presets = {
    'Bass Boost': [5.5, 3.0, -1.0, 1.5, 2.5],
    'Studio': [2.5, 1.5, 0.0, 2.0, 3.0],
    'Flat': [0, 0, 0, 0, 0],
    'Pop': [-1.0, 2.0, 3.5, 2.5, 0.5],
    'Rock': [4.5, 2.0, -1.5, 3.0, 4.5],
    'Vocal': [-2.0, -0.5, 4.5, 4.0, 1.5],
    'Jazz': [3.0, 1.5, -1.0, 2.0, 4.0],
    'Classical': [3.5, 1.5, 0.0, 2.0, 4.5],
  };

  @override
  void initState() {
    super.initState();
    enabled =
        settingsBox.get('setEqualizer', defaultValue: false) as bool? ?? false;
    activePreset =
        settingsBox.get('eqPreset', defaultValue: 'Bass Boost') as String? ??
            'Bass Boost';
    preampDb =
        (settingsBox.get('eqPreamp', defaultValue: 0.0) as num?)?.toDouble() ??
            0.0;
    limiterEnabled =
        settingsBox.get('eqLimiter', defaultValue: true) as bool? ?? true;
    bassBoost = (settingsBox.get('eqBassBoost', defaultValue: 65.0) as num?)
            ?.toDouble() ??
        65.0;
    virtualizer = (settingsBox.get('eqVirtualizer', defaultValue: 40.0) as num?)
            ?.toDouble() ??
        40.0;
    loudnessEnabled =
        settingsBox.get('eqLoudness', defaultValue: false) as bool? ?? false;

    for (int i = 0; i < 5; i++) {
      final saved = settingsBox.get('equalizerBand$i');
      if (saved is num) {
        baseGains[i] = saved.toDouble().clamp(-12.0, 12.0);
      }
    }
    _initHardwareEq();
  }

  Future<void> _initHardwareEq() async {
    if (!mounted) return;
    setState(() => loading = true);
    try {
      final result = await audioHandler
          .customAction('getEqualizerParams')
          .timeout(const Duration(seconds: 3));
      if (!mounted) return;
      if (result is Map && result['bands'] is List) {
        final bands = result['bands'] as List;
        if (bands.isNotEmpty) {
          hwMinDb = (result['minDecibels'] as num?)?.toDouble() ?? -12.0;
          hwMaxDb = (result['maxDecibels'] as num?)?.toDouble() ?? 12.0;
          bandFreqs = bands
              .map((b) => (b['centerFrequency'] as num).toDouble())
              .toList();
          if (bands.length != baseGains.length) {
            baseGains = bands
                .map((b) => (b['gain'] as num).toDouble().clamp(-12.0, 12.0))
                .toList();
          }
          hwReady = true;
          _pushAllToHardware();
        }
      }
    } catch (_) {
      hwReady = false;
    }
    if (mounted) {
      setState(() => loading = false);
    }
  }

  /// Combines each band's dB setting with Bass Boost (warm low-shelf + anti-mud
  /// mid carve) and Virtualizer (air/presence shelf) for clean, studio-grade
  /// tonal separation.
  double _effectiveGain(int index) {
    double g = baseGains[index];
    if (index == 0) {
      g += (bassBoost / 100.0) * 5.0;
    } else if (index == 1) {
      g += (bassBoost / 100.0) * 2.5;
    } else if (index == 2) {
      // Subtle lower-mid carve when Bass Boost is high keeps vocals clear.
      g -= (bassBoost / 100.0) * 0.8;
    }
    if (index == bandFreqs.length - 1) {
      g += (virtualizer / 100.0) * 4.0;
    } else if (index == bandFreqs.length - 2) {
      g += (virtualizer / 100.0) * 2.2;
    }
    return g.clamp(hwMinDb, hwMaxDb);
  }

  void _pushAllToHardware() {
    audioHandler.customAction('setEqualizer', {'value': enabled});
    for (int i = 0; i < baseGains.length; i++) {
      audioHandler.customAction(
        'setBandGain',
        {'band': i, 'gain': _effectiveGain(i)},
      );
    }
    audioHandler.customAction('setPreamp', {'value': preampDb});
    audioHandler.customAction('setLimiter', {'value': limiterEnabled});
    audioHandler.customAction('setLoudness', {'value': loudnessEnabled});
  }

  void _toggleEnabled(bool val) {
    setState(() => enabled = val);
    settingsBox.put('setEqualizer', val);
    audioHandler.customAction('setEqualizer', {'value': val});
  }

  void _setBand(int index, double db) {
    setState(() {
      baseGains[index] = db;
      activePreset = 'Custom';
    });
    settingsBox.put('equalizerBand$index', db);
    settingsBox.put('eqPreset', 'Custom');
    audioHandler.customAction(
      'setBandGain',
      {'band': index, 'gain': _effectiveGain(index)},
    );
  }

  void _applyPreset(String name) {
    final vals = _presets[name];
    if (vals == null) return;
    setState(() {
      activePreset = name;
      for (int i = 0; i < baseGains.length; i++) {
        final v = i < vals.length ? vals[i] : 0.0;
        baseGains[i] = v;
        settingsBox.put('equalizerBand$i', v);
        audioHandler.customAction(
          'setBandGain',
          {'band': i, 'gain': _effectiveGain(i)},
        );
      }
      if (name == 'Flat') {
        preampDb = 0.0;
        settingsBox.put('eqPreamp', 0.0);
        audioHandler.customAction('setPreamp', {'value': 0.0});
      }
    });
    settingsBox.put('eqPreset', name);
  }

  String _formatFreq(double hz) {
    if (hz >= 1000) {
      final k = hz / 1000.0;
      return k == k.roundToDouble()
          ? '${k.round()}kHz'
          : '${k.toStringAsFixed(1)}kHz';
    }
    return '${hz.round()}Hz';
  }

  String _formatDb(double db) {
    final r = db.round();
    return r > 0 ? '+${r}dB' : '${r}dB';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final streamQuality = settingsBox.get(
      'streamingQuality',
      defaultValue: '320 kbps',
    ) as String;
    final isDark = EclipseColors.isDark(context);
    final sliderThemeVertical = SliderTheme.of(context).copyWith(
      trackHeight: 7,
      activeTrackColor: EclipseColors.primary,
      inactiveTrackColor: isDark
          ? EclipseColors.surfaceHighDark
          : Colors.white.withOpacity(0.92),
      thumbColor: isDark ? EclipseColors.primary : const Color(0xFFB388FF),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayColor: EclipseColors.primary.withOpacity(0.18),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
    );
    final sliderThemeHorizontal = SliderTheme.of(context).copyWith(
      trackHeight: 6,
      activeTrackColor: EclipseColors.primary,
      inactiveTrackColor: isDark
          ? EclipseColors.surfaceHighDark
          : Colors.white.withOpacity(0.92),
      thumbColor: isDark ? EclipseColors.primary : const Color(0xFFB388FF),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayColor: EclipseColors.primary.withOpacity(0.18),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Header
            EclipseHeader(
              eyebrow: 'Audio DSP',
              title: AppLocalizations.of(context)!.equalizer,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _toggleEnabled(!enabled),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: enabled
                            ? EclipseColors.primary
                            : EclipseColors.cardElevated(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: enabled
                              ? EclipseColors.primary
                              : EclipseColors.border(context),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 16,
                            color: enabled
                                ? EclipseColors.bgDark
                                : EclipseColors.textSecondary(context),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            enabled ? 'ON' : 'OFF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: enabled
                                  ? EclipseColors.bgDark
                                  : EclipseColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.isDialog) ...[
                    const SizedBox(width: 8),
                    EclipseIconButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ],
              ),
            ),

            // Presets
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: EclipseSectionLabel(
                'Presets',
                trailing: InkWell(
                  onTap: enabled ? () => _applyPreset('Flat') : null,
                  child: Text(
                    'Reset Flat',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: EclipseColors.accent(context),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  ..._presets.keys.map((preset) {
                    final selected = activePreset == preset;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: enabled ? () => _applyPreset(preset) : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? EclipseColors.primary
                                : EclipseColors.cardElevated(context),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected
                                  ? EclipseColors.primary
                                  : EclipseColors.border(context),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              preset,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? EclipseColors.bgDark
                                    : EclipseColors.textSecondary(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: activePreset == 'Custom'
                          ? EclipseColors.accentBg(context)
                          : EclipseColors.cardElevated(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: activePreset == 'Custom'
                            ? EclipseColors.accent(context)
                            : EclipseColors.border(context),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Custom',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: activePreset == 'Custom'
                              ? EclipseColors.accent(context)
                              : EclipseColors.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Frequency Bands card (Preamp + 5 Bands)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Opacity(
                opacity: enabled ? 1.0 : 0.45,
                child: EclipseCard(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Frequency Bands',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: EclipseColors.textPrimary(context),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (loading)
                              const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                  ),
                                ),
                              ),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: enabled
                                  ? () {
                                      setState(() {
                                        limiterEnabled = !limiterEnabled;
                                      });
                                      settingsBox.put(
                                        'eqLimiter',
                                        limiterEnabled,
                                      );
                                      audioHandler.customAction(
                                        'setLimiter',
                                        {'value': limiterEnabled},
                                      );
                                    }
                                  : null,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: limiterEnabled
                                      ? EclipseColors.primary
                                      : EclipseColors.card(context),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: limiterEnabled
                                        ? EclipseColors.primary
                                        : EclipseColors.border(context),
                                  ),
                                ),
                                child: Text(
                                  limiterEnabled ? 'LIMIT ON' : 'LIMIT OFF',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: limiterEnabled
                                        ? EclipseColors.bgDark
                                        : EclipseColors.textSecondary(context),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '+12 / -12 dB',
                              style: TextStyle(
                                fontSize: 12,
                                color: EclipseColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 210,
                      child: Row(
                        children: [
                          // Preamp column
                          Expanded(
                            child: _VerticalBand(
                              label: 'Preamp',
                              labelBold: true,
                              dbText: _formatDb(preampDb),
                              highlightDb: preampDb != 0,
                              value: preampDb,
                              min: -12,
                              max: 12,
                              enabled: enabled,
                              sliderTheme: sliderThemeVertical,
                              onChanged: (v) {
                                setState(() => preampDb = v);
                                settingsBox.put('eqPreamp', v);
                                audioHandler.customAction(
                                  'setPreamp',
                                  {'value': v},
                                );
                              },
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 170,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            color: EclipseColors.border(context),
                          ),
                          // 5 Frequency bands
                          for (int i = 0; i < baseGains.length; i++)
                            Expanded(
                              child: _VerticalBand(
                                label: _formatFreq(
                                  i < bandFreqs.length
                                      ? bandFreqs[i]
                                      : (i + 1) * 1000,
                                ),
                                dbText: _formatDb(baseGains[i]),
                                highlightDb: baseGains[i] != 0,
                                value: baseGains[i],
                                min: -12,
                                max: 12,
                                enabled: enabled,
                                sliderTheme: sliderThemeVertical,
                                onChanged: (v) => _setBand(i, v),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Sound Enhancements card
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: EclipseSectionLabel('Sound Enhancements'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Opacity(
                opacity: enabled ? 1.0 : 0.45,
                child: EclipseCard(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  children: [
                    // Bass Boost
                    Row(
                      children: [
                        Icon(
                          Icons.speaker_rounded,
                          size: 20,
                          color: EclipseColors.accent(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bass Boost',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: EclipseColors.textPrimary(context),
                            ),
                          ),
                        ),
                        Text(
                          '${bassBoost.round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: EclipseColors.accent(context),
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: sliderThemeHorizontal,
                      child: Slider(
                        value: bassBoost,
                        max: 100,
                        onChanged: enabled
                            ? (v) {
                                setState(() => bassBoost = v);
                                settingsBox.put('eqBassBoost', v);
                                audioHandler.customAction(
                                  'setBandGain',
                                  {'band': 0, 'gain': _effectiveGain(0)},
                                );
                                if (baseGains.length > 1) {
                                  audioHandler.customAction(
                                    'setBandGain',
                                    {'band': 1, 'gain': _effectiveGain(1)},
                                  );
                                }
                                if (baseGains.length > 2) {
                                  audioHandler.customAction(
                                    'setBandGain',
                                    {'band': 2, 'gain': _effectiveGain(2)},
                                  );
                                }
                              }
                            : null,
                      ),
                    ),
                    Divider(height: 16, color: EclipseColors.border(context)),

                    // Virtualizer
                    Row(
                      children: [
                        Icon(
                          Icons.surround_sound_rounded,
                          size: 20,
                          color: EclipseColors.accent(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Virtualizer',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: EclipseColors.textPrimary(context),
                            ),
                          ),
                        ),
                        Text(
                          '${virtualizer.round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: EclipseColors.accent(context),
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: sliderThemeHorizontal,
                      child: Slider(
                        value: virtualizer,
                        max: 100,
                        onChanged: enabled
                            ? (v) {
                                setState(() => virtualizer = v);
                                settingsBox.put('eqVirtualizer', v);
                                final last = baseGains.length - 1;
                                if (last >= 0) {
                                  audioHandler.customAction(
                                    'setBandGain',
                                    {
                                      'band': last,
                                      'gain': _effectiveGain(last),
                                    },
                                  );
                                }
                                if (last - 1 >= 0) {
                                  audioHandler.customAction(
                                    'setBandGain',
                                    {
                                      'band': last - 1,
                                      'gain': _effectiveGain(last - 1),
                                    },
                                  );
                                }
                                if (baseGains.length > 2) {
                                  audioHandler.customAction(
                                    'setBandGain',
                                    {'band': 2, 'gain': _effectiveGain(2)},
                                  );
                                }
                              }
                            : null,
                      ),
                    ),
                    Divider(height: 16, color: EclipseColors.border(context)),

                    // Loudness Enhancer toggle
                    Row(
                      children: [
                        Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: EclipseColors.accent(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Loudness Enhancer',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: EclipseColors.textPrimary(context),
                                ),
                              ),
                              Text(
                                'Normalize quiet tracks',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: EclipseColors.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: loudnessEnabled,
                          activeColor: EclipseColors.primary,
                          onChanged: enabled
                              ? (val) {
                                  setState(() => loudnessEnabled = val);
                                  settingsBox.put('eqLoudness', val);
                                  audioHandler.customAction(
                                    'setLoudness',
                                    {'value': val},
                                  );
                                }
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Output device card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: EclipseCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.headphones_rounded,
                        size: 20,
                        color: EclipseColors.accent(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Output: System Audio',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: EclipseColors.textPrimary(context),
                          ),
                        ),
                      ),
                      Text(
                        streamQuality,
                        style: TextStyle(
                          fontSize: 12,
                          color: EclipseColors.textSecondary(context),
                        ),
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

class _VerticalBand extends StatelessWidget {
  final String label;
  final bool labelBold;
  final String dbText;
  final bool highlightDb;
  final double value;
  final double min;
  final double max;
  final bool enabled;
  final SliderThemeData sliderTheme;
  final ValueChanged<double> onChanged;

  const _VerticalBand({
    required this.label,
    this.labelBold = false,
    required this.dbText,
    required this.highlightDb,
    required this.value,
    required this.min,
    required this.max,
    required this.enabled,
    required this.sliderTheme,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          dbText,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: highlightDb
                ? EclipseColors.accent(context)
                : EclipseColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: sliderTheme,
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: labelBold ? FontWeight.w700 : FontWeight.w500,
            color: labelBold
                ? EclipseColors.textPrimary(context)
                : EclipseColors.textSecondary(context),
          ),
        ),
      ],
    );
  }
}

/// Kept for backwards compatibility if anything references VerticalSlider.
class VerticalSlider extends StatelessWidget {
  final double? value;
  final double? min;
  final double? max;
  final int bandIndex;
  final AudioPlayerHandler audioHandler;

  const VerticalSlider({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    required this.bandIndex,
    required this.audioHandler,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -pi / 2,
      child: Slider(
        value: value ?? 0.0,
        min: min!,
        max: max!,
        onChanged: (double newValue) {
          Hive.box('settings').put('equalizerBand$bandIndex', newValue);
          audioHandler.customAction(
            'setBandGain',
            {'band': bandIndex, 'gain': newValue},
          );
        },
      ),
    );
  }
}
