import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../services/media_scanner.dart';
import '../theme/pulse_colors.dart';

/// Loads album artwork once per album and keeps it in memory.
class ArtworkCache {
  ArtworkCache._();

  static final Map<int, Future<Uint8List?>> _futures =
      <int, Future<Uint8List?>>{};

  static Future<Uint8List?> of(Song song) {
    final int key = song.albumId ?? -song.id;
    return _futures.putIfAbsent(
      key,
      () => MediaScanner.queryArtwork(song.id, size: 400),
    );
  }
}

/// The 8 gradient pairs used when a song has no artwork of its own.
const List<List<Color>> pulseThumbGradients = <List<Color>>[
  <Color>[Color(0xFF8E2DE2), Color(0xFFE9408A)], // purple - pink
  <Color>[Color(0xFF2193B0), Color(0xFF6DD5ED)], // blue - cyan
  <Color>[Color(0xFF11998E), Color(0xFF38EF7D)], // teal - green
  <Color>[Color(0xFFF7971E), Color(0xFFFFD200)], // orange - yellow
  <Color>[Color(0xFFCB2D3E), Color(0xFFF4773B)], // red - orange
  <Color>[Color(0xFF4B3F9E), Color(0xFF3B82F6)], // indigo - blue
  <Color>[Color(0xFFC33764), Color(0xFF7B2FF7)], // magenta - violet
  <Color>[Color(0xFF0BA360), Color(0xFFA8E063)], // emerald - lime
];

/// The gradient pair for a song id. Same song always gets the same colour.
List<Color> pulseThumbGradientFor(int seed) {
  final int index = seed.abs() % pulseThumbGradients.length;
  return pulseThumbGradients[index];
}

/// Fallback artwork: a colourful gradient with a white music note.
/// The colour comes from [seed], so every song keeps its own colour.
class PulseThumb extends StatelessWidget {
  const PulseThumb({
    super.key,
    required this.seed,
    required this.size,
    this.radius = 12,
    this.circle = false,
  });

  final int seed;
  final double size;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = pulseThumbGradientFor(seed);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          color: Colors.white,
          size: size * 0.42,
        ),
      ),
    );
  }
}

/// Song artwork. Shows the real cover when there is one, otherwise the
/// colourful gradient with a white music note.
class PulseArtwork extends StatelessWidget {
  const PulseArtwork({
    super.key,
    required this.song,
    this.size = 48,
    this.radius = 12,
    this.circle = false,
  });

  final Song song;
  final double size;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape =
        BorderRadius.circular(circle ? size / 2 : radius);
    return ClipRRect(
      borderRadius: shape,
      child: FutureBuilder<Uint8List?>(
        future: ArtworkCache.of(song),
        builder: (BuildContext context, AsyncSnapshot<Uint8List?> snapshot) {
          final Uint8List? data = snapshot.data;
          if (data == null) {
            return PulseThumb(
              seed: song.id,
              size: size,
              radius: radius,
              circle: circle,
            );
          }
          return Image.memory(
            data,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          );
        },
      ),
    );
  }
}

/// Flat pill button: solid fill, thin border, no shadow.
class PulsePillButton extends StatelessWidget {
  const PulsePillButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.expand = false,
    this.height = 46,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool expand;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 15, color: c.onSolid),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: c.onSolid,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: c.solid,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(height / 2),
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(horizontal: expand ? 16 : 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height / 2),
              border: Border.all(color: c.solidBorder, width: 1.2),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Small rounded filter chip. Selected chips go solid with a red edge.
class PulseChip extends StatelessWidget {
  const PulseChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Material(
      color: selected ? c.solid : Colors.transparent,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: selected ? c.solidBorder : c.border,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? c.onSolid : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class PulseSectionTitle extends StatelessWidget {
  const PulseSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class PulseEmptyState extends StatelessWidget {
  const PulseEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: c.border),
              ),
              child: Icon(icon, size: 26, color: c.textSecondary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 12.5,
                height: 1.5,
                color: c.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 20),
              PulsePillButton(label: actionLabel!, onTap: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Round flat icon button with an optional thin border.
class PulseIconButton extends StatelessWidget {
  const PulseIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 40,
    this.iconSize = 20,
    this.color,
    this.bordered = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final Color? color;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    return Material(
      color: Colors.transparent,
      shape: CircleBorder(
        side: bordered ? BorderSide(color: c.border) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: color ?? c.textPrimary),
        ),
      ),
    );
  }
}
