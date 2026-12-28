import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pulse_colors.dart';
import '../../core/widgets/pulse_widgets.dart';
import '../../services/equalizer_controller.dart';
import '../../services/providers.dart';

class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key});

  String _frequencyLabel(double hz) {
    if (hz >= 1000) {
      final double value = hz / 1000;
      return value >= 10
          ? '${value.round()}k'
          : '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)}k';
    }
    return '${hz.round()}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PulseColors c = context.colors;
    final EqualizerController eq = ref.watch(equalizerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Equalizer'),
        actions: <Widget>[
          PulseIconButton(
            icon: Icons.restart_alt_rounded,
            color: c.textSecondary,
            onTap: () {
              eq.setPreset('Custom');
              eq.setBassBoost(0);
              eq.setVirtualizer(0);
              eq.setLoudnessGain(0);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: !eq.available
          ? const PulseEmptyState(
              icon: Icons.equalizer_rounded,
              title: 'Equalizer not available',
              message:
                  'This phone did not report any equalizer bands. Start a song and open this screen again.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: EqualizerController.presetNames
                            .map(
                              (String name) => PulseChip(
                                label: name,
                                selected: eq.preset == name,
                                onTap: () => eq.setPreset(name),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    Switch(
                      value: eq.enabled,
                      onChanged: eq.setEnabled,
                      thumbColor: WidgetStateProperty.resolveWith<Color>(
                        (Set<WidgetState> states) => states
                                .contains(WidgetState.selected)
                            ? Colors.white
                            : c.textSecondary,
                      ),
                      trackColor: WidgetStateProperty.resolveWith<Color>(
                        (Set<WidgetState> states) =>
                            states.contains(WidgetState.selected)
                                ? c.accent
                                : c.border,
                      ),
                      trackOutlineColor:
                          WidgetStateProperty.all<Color>(Colors.transparent),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 250,
                  child: Row(
                    children: <Widget>[
                      for (int i = 0; i < eq.bands.length; i++)
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              Expanded(
                                child: RotatedBox(
                                  quarterTurns: 3,
                                  child: Slider(
                                    value: i < eq.gains.length
                                        ? eq.gains[i]
                                            .clamp(eq.minDb, eq.maxDb)
                                        : 0,
                                    min: eq.minDb,
                                    max: eq.maxDb,
                                    onChanged: eq.enabled
                                        ? (double value) =>
                                            eq.setBandGain(i, value)
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _frequencyLabel(
                                    eq.bands[i].centerFrequency),
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 11,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _EffectSlider(
                  title: 'Bass boost',
                  value: eq.bassBoost,
                  max: 1,
                  enabled: eq.enabled,
                  onChanged: eq.setBassBoost,
                ),
                _EffectSlider(
                  title: 'Virtualizer',
                  value: eq.virtualizer,
                  max: 1,
                  enabled: eq.enabled,
                  onChanged: eq.setVirtualizer,
                ),
                _EffectSlider(
                  title: 'Loudness',
                  value: eq.loudnessGain,
                  max: 6,
                  enabled: eq.enabled,
                  onChanged: eq.setLoudnessGain,
                ),
              ],
            ),
    );
  }
}

class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.title,
    required this.value,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final double value;
  final double max;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
          Slider(
            value: value.clamp(0, max),
            max: max,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}
