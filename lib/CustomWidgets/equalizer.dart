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
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: const EqualizerPage(isDialog: true),
      ),
    );
  }
}

/// Full Stitch-styled Equalizer screen wired to real AndroidEqualizer bands.
class EqualizerPage extends StatefulWidget {
  final bool isDialog;
  const EqualizerPage({super.key, this.isDialog = false});

  @override
  State<EqualizerPage> createState() => _EqualizerPageState();
}

class _EqualizerPageState extends State<EqualizerPage> {
  final AudioPlayerHandler audioHandler = GetIt.I<AudioPlayerHandler>();
  final Box settingsBox = Hive.box('settings');

  late bool enabled;
  String activePreset = 'Custom';
  Map? eqParams;
  bool loading = false;
  String? errorMsg;

  static const Map<String, List<double>> _presets = {
    'Flat': [0.0, 0.0, 0.0, 0.0, 0.0],
    'Bass Boost': [0.75, 0.45, 0.0, 0.1, 0.2],
    'Pop': [-0.1, 0.3, 0.5, 0.3, -0.1],
    'Rock': [0.55, 0.25, -0.15, 0.35, 0.6],
    'Vocal': [-0.25, 0.0, 0.55, 0.45, 0.1],
    'Jazz': [0.4, 0.15, -0.1, 0.25, 0.45],
    'Classical': [0.45, 0.2, -0.1, 0.25, 0.5],
  };

  @override
  void initState() {
    super.initState();
    enabled =
        settingsBox.get('setEqualizer', defaultValue: false) as bool? ?? false;
    activePreset =
        settingsBox.get('eqPreset', defaultValue: 'Custom') as String? ??
            'Custom';
    _loadEqParams();
  }

  Future<void> _loadEqParams() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      errorMsg = null;
    });
    try {
      final result = await audioHandler
          .customAction('getEqualizerParams')
          .timeout(const Duration(seconds: 4));
      if (!mounted) return;
      if (result is Map && result['bands'] is List) {
        setState(() {
          eqParams = result;
          loading = false;
        });
      } else {
        setState(() {
          loading = false;
          errorMsg = 'Audio equalizer is not available on this device yet. '
              'Try playing a track first.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        errorMsg = 'Play a song to initialize the hardware equalizer DSP.';
      });
    }
  }

  void _toggleEnabled(bool value) {
    setState(() {
      enabled = value;
    });
    settingsBox.put('setEqualizer', value);
    settingsBox.put('supportEq', true);
    audioHandler.customAction('setEqualizer', {'value': value});
    if (value && eqParams == null) {
      _loadEqParams();
    }
  }

  void _setBandGain(int bandIndex, double gain) {
    settingsBox.put('equalizerBand$bandIndex', gain);
    audioHandler.customAction(
      'setBandGain',
      {'band': bandIndex, 'gain': gain},
    );
    if (eqParams != null) {
      final bands = eqParams!['bands'] as List;
      for (final b in bands) {
        if (b['index'] == bandIndex) {
          b['gain'] = gain;
        }
      }
    }
  }

  void _applyPreset(String name) {
    final normalized = _presets[name];
    if (normalized == null || eqParams == null) return;
    final minDb = (eqParams!['minDecibels'] as num).toDouble();
    final maxDb = (eqParams!['maxDecibels'] as num).toDouble();
    final bands = eqParams!['bands'] as List;
    setState(() {
      activePreset = name;
      settingsBox.put('eqPreset', name);
      for (int i = 0; i < bands.length; i++) {
        final factor = i < normalized.length ? normalized[i] : 0.0;
        final target = factor >= 0 ? factor * maxDb : factor * (-minDb);
        final clamped = target.clamp(minDb, maxDb);
        final bandIndex = bands[i]['index'] as int;
        _setBandGain(bandIndex, clamped);
      }
    });
  }

  String _formatFreq(num hz) {
    if (hz >= 1000) {
      final khz = hz / 1000.0;
      return khz == khz.roundToDouble()
          ? '${khz.round()}kHz'
          : '${khz.toStringAsFixed(1)}kHz';
    }
    return '${hz.round()}Hz';
  }

  String _formatDb(double db) {
    final rounded = db.round();
    if (rounded > 0) return '+${rounded}dB';
    return '${rounded}dB';
  }

  @override
  Widget build(BuildContext context) {
    final streamQuality = settingsBox.get(
      'streamingQuality',
      defaultValue: '320 kbps',
    ) as String;
    final List bands = (eqParams?['bands'] as List?) ?? [];
    final double minDb = (eqParams?['minDecibels'] as num?)?.toDouble() ?? -15;
    final double maxDb = (eqParams?['maxDecibels'] as num?)?.toDouble() ?? 15;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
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
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: enabled
                            ? EclipseColors.primaryCta(context)
                            : EclipseColors.cardElevated(context),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: enabled
                              ? EclipseColors.primaryCta(context)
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
                                ? EclipseColors.onPrimaryCta(context)
                                : EclipseColors.textSecondary(context),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            enabled ? 'ON' : 'OFF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: enabled
                                  ? EclipseColors.onPrimaryCta(context)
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Presets row
                  EclipseSectionLabel(
                    'Presets',
                    trailing: InkWell(
                      onTap: () => _applyPreset('Flat'),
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
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        ..._presets.keys.map((preset) {
                          final selected = activePreset == preset;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(preset),
                              selected: selected,
                              onSelected: enabled
                                  ? (_) => _applyPreset(preset)
                                  : null,
                              selectedColor: EclipseColors.primaryCta(context),
                              backgroundColor:
                                  EclipseColors.cardElevated(context),
                              side: BorderSide(
                                color: selected
                                    ? EclipseColors.primaryCta(context)
                                    : EclipseColors.border(context),
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? EclipseColors.onPrimaryCta(context)
                                    : EclipseColors.textSecondary(context),
                              ),
                            ),
                          );
                        }),
                        ChoiceChip(
                          label: const Text('Custom'),
                          selected: activePreset == 'Custom',
                          onSelected: null,
                          selectedColor: EclipseColors.accentBg(context),
                          backgroundColor: EclipseColors.cardElevated(context),
                          side: BorderSide(
                            color: activePreset == 'Custom'
                                ? EclipseColors.accent(context)
                                : EclipseColors.border(context),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: activePreset == 'Custom'
                                ? EclipseColors.accent(context)
                                : EclipseColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Frequency Bands card
                  EclipseSectionLabel(
                    'Frequency Bands',
                    trailing: Text(
                      '${minDb.round()} / +${maxDb.round()} dB',
                      style: TextStyle(
                        fontSize: 11,
                        color: EclipseColors.textSecondary(context),
                      ),
                    ),
                  ),
                  EclipseCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 20,
                    ),
                    children: [
                      if (loading)
                        const SizedBox(
                          height: 220,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (bands.isEmpty)
                        SizedBox(
                          height: 180,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 36,
                                  color: EclipseColors.accent(context),
                                ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    errorMsg ??
                                        'Start playing a track to adjust the equalizer bands.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: EclipseColors.textSecondary(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: _loadEqParams,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Opacity(
                          opacity: enabled ? 1.0 : 0.45,
                          child: SizedBox(
                            height: 230,
                            child: Row(
                              children: [
                                for (final band in bands)
                                  Expanded(
                                    child: _BandColumn(
                                      label: _formatFreq(
                                        band['centerFrequency'] as num,
                                      ),
                                      dbLabel: _formatDb(
                                        (band['gain'] as num).toDouble(),
                                      ),
                                      value: (band['gain'] as num)
                                          .toDouble()
                                          .clamp(minDb, maxDb),
                                      min: minDb,
                                      max: maxDb,
                                      enabled: enabled,
                                      onChanged: (newVal) {
                                        setState(() {
                                          activePreset = 'Custom';
                                          settingsBox.put('eqPreset', 'Custom');
                                          _setBandGain(
                                            band['index'] as int,
                                            newVal,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Output status card (real quality info)
                  EclipseCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: EclipseColors.accentBg(context),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.headphones_rounded,
                              size: 20,
                              color: EclipseColors.accent(context),
                            ),
                          ),
                          const SizedBox(width: 12),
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
                              streamQuality,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: EclipseColors.accent(context),
                              ),
                            ),
                          ),
                        ],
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

class _BandColumn extends StatelessWidget {
  final String label;
  final String dbLabel;
  final double value;
  final double min;
  final double max;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _BandColumn({
    required this.label,
    required this.dbLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          dbLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: EclipseColors.accent(context),
          ),
        ),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: EclipseColors.primary,
                inactiveTrackColor: EclipseColors.border(context),
                thumbColor: EclipseColors.secondary,
              ),
              child: Slider(
                value: value,
                min: min,
                max: max,
                onChanged: enabled ? onChanged : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: EclipseColors.textSecondary(context),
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
