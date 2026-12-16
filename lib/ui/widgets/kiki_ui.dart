import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../theme/kikizik_theme.dart';

/// Matrice « tirage argentique » inspirée du traitement d'image de KikiFlix :
/// désaturation forte, léger virage sépia et contraste rehaussé.
const ColorFilter kSepiaPrint = ColorFilter.matrix(<double>[
  0.46, 0.52, 0.12, 0, 4, //
  0.38, 0.50, 0.10, 0, 2, //
  0.28, 0.40, 0.10, 0, -2, //
  0, 0, 0, 1, 0, //
]);

/// Logo KikiZik : pastille dorée à coin biseauté + mot-symbole condensé.
class KikiBrand extends StatelessWidget {
  const KikiBrand({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Semantics(
      label: 'KikiZik',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipPath(
            clipper: const _TicketCornerClipper(),
            child: Container(
              width: size * 0.9,
              height: size * 1.04,
              color: k.gold,
              alignment: Alignment.center,
              padding: EdgeInsets.only(right: size * 0.08),
              child: Text(
                'K',
                style: KikiText.display(
                  size * 0.86,
                  color: KikiZikColors.onGold,
                ).copyWith(fontStyle: FontStyle.italic, height: 1),
              ),
            ),
          ),
          SizedBox(width: size * 0.36),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'KIKI'),
                TextSpan(
                  text: 'ZIK',
                  style: TextStyle(color: k.accent),
                ),
              ],
            ),
            style: KikiText.display(
              size * 1.05,
              color: k.text,
            ).copyWith(letterSpacing: -size * 0.04, height: 1),
          ),
        ],
      ),
    );
  }
}

class _TicketCornerClipper extends CustomClipper<Path> {
  const _TicketCornerClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(size.width * 0.72, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Sur-titre monospace précédé d'un filet, comme sur KikiFlix.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color, this.showLine = true});

  final String text;
  final Color? color;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.kiki.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLine) ...[
          Container(width: 26, height: 1, color: c),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KikiText.eyebrow(color: c),
          ),
        ),
      ],
    );
  }
}

/// En-tête d'écran : sur-titre, grand titre condensé, accroche serif.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.tagline,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(28, 30, 28, 18),
  });

  final String eyebrow;
  final String title;
  final String? tagline;
  final List<Widget> actions;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final width = MediaQuery.sizeOf(context).width;
    final titleSize = width < 600 ? 44.0 : 60.0;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            title.toUpperCase(),
            style: KikiText.display(titleSize, color: k.text),
          ),
        ),
        if (tagline != null) ...[
          const SizedBox(height: 6),
          Text(
            tagline!,
            style: KikiText.serif(
              width < 600 ? 19 : 23,
              color: k.isDark ? KikiZikColors.goldPale : k.textSoft,
            ),
          ),
        ],
      ],
    );
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (_, constraints) {
          if (actions.isEmpty) return heading;
          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: heading),
              ...actions,
            ],
          );
        },
      ),
    );
  }
}

/// Titre de section : numéro monospace + titre condensé.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.index,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(28, 26, 28, 14),
  });

  final String title;
  final int? index;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (index != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                index!.toString().padLeft(2, '0'),
                style: KikiText.eyebrow(color: k.accent),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KikiText.display(28, color: k.text),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Barres d'égaliseur animées, pour signaler la lecture en cours.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({
    super.key,
    required this.playing,
    this.color,
    this.size = 16,
    this.bars = 4,
  });

  final bool playing;
  final Color? color;
  final double size;
  final int bars;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.kiki.accent;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _EqualizerPainter(
              t: _controller.value,
              color: color,
              bars: widget.bars,
              active: widget.playing,
            ),
          ),
        ),
      ),
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  _EqualizerPainter({
    required this.t,
    required this.color,
    required this.bars,
    required this.active,
  });

  final double t;
  final Color color;
  final int bars;
  final bool active;

  static const _phases = [0.0, 0.37, 0.71, 0.18, 0.55];
  static const _speeds = [1.0, 2.0, 1.0, 3.0, 2.0];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final gap = size.width * 0.12;
    final barWidth = (size.width - gap * (bars - 1)) / bars;
    for (var i = 0; i < bars; i++) {
      final phase = _phases[i % _phases.length];
      final speed = _speeds[i % _speeds.length];
      final wave = active
          ? 0.5 + 0.5 * math.sin((t * speed + phase) * 2 * math.pi)
          : 0.25 + 0.1 * i % 0.3;
      final h = size.height * (0.22 + 0.78 * wave);
      final x = i * (barWidth + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - h, barWidth, h),
          Radius.circular(barWidth / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerPainter old) =>
      old.t != t || old.color != color || old.active != active;
}

/// Texture de grain argentique, très discrète, posée sur les fonds.
class FilmGrain extends StatelessWidget {
  const FilmGrain({super.key, this.opacity});

  final double? opacity;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _GrainPainter(
            color: k.isDark ? Colors.white : Colors.black,
            opacity: opacity ?? k.grainOpacity,
          ),
        ),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter({required this.color, required this.opacity});

  final Color color;
  final double opacity;

  static const _tileSize = 256.0;
  static final _grain = _createGrain();

  static Float32List _createGrain() {
    final random = math.Random(7);
    return Float32List.fromList(
      List.generate(1872, (_) => random.nextDouble() * _tileSize),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = color.withValues(alpha: opacity * 0.78)
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (double y = 0; y < size.height; y += _tileSize) {
      canvas.save();
      for (double x = 0; x < size.width; x += _tileSize) {
        canvas.drawRawPoints(PointMode.points, _grain, paint);
        canvas.translate(_tileSize, 0);
      }
      canvas.restore();
      canvas.translate(0, _tileSize);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) =>
      old.color != color || old.opacity != opacity;
}

/// Fond d'écran principal : halo chaud en haut à gauche + grain.
class KikiBackdrop extends StatelessWidget {
  const KikiBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: k.background,
        gradient: RadialGradient(
          center: const Alignment(-0.9, -1.1),
          radius: 1.3,
          colors: [
            k.gold.withValues(alpha: k.isDark ? 0.075 : 0.16),
            k.background.withValues(alpha: 0),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: FilmGrain()),
          child,
        ],
      ),
    );
  }
}

/// Fournit l'état de survol à un builder (desktop) avec curseur cliquable.
class Hoverable extends StatefulWidget {
  const Hoverable({super.key, required this.builder, this.cursor});

  final Widget Function(BuildContext context, bool hovered) builder;
  final MouseCursor? cursor;

  @override
  State<Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<Hoverable> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.cursor ?? MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.builder(context, _hovered),
    );
  }
}

/// Bouton de lecture rond et doré.
class GoldPlayButton extends StatelessWidget {
  const GoldPlayButton({
    super.key,
    required this.onPressed,
    this.isPlaying = false,
    this.isBuffering = false,
    this.size = 48,
    this.tooltip,
    this.elevated = true,
  });

  final VoidCallback? onPressed;
  final bool isPlaying;
  final bool isBuffering;
  final double size;
  final String? tooltip;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    final enabled = onPressed != null;
    final label = tooltip ?? (isPlaying ? 'Pause' : 'Lire');
    return Tooltip(
      message: label,
      child: Hoverable(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        builder: (context, hovered) => AnimatedScale(
          scale: hovered && enabled ? 1.06 : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          child: Material(
            color: enabled
                ? (hovered ? KikiZikColors.goldBright : k.gold)
                : k.elevated,
            shape: const CircleBorder(),
            elevation: 0,
            shadowColor: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: elevated && enabled
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      )
                    : null,
                child: isBuffering
                    ? SizedBox.square(
                        dimension: size * 0.36,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: KikiZikColors.onGold,
                        ),
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          key: ValueKey(isPlaying),
                          size: size * 0.56,
                          semanticLabel: label,
                          color: enabled ? KikiZikColors.onGold : k.textFaint,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Touche de clavier stylisée pour les raccourcis.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: k.elevated,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [BoxShadow(color: k.line, offset: const Offset(0, 1.5))],
      ),
      child: Text(label, style: KikiText.mono(color: k.textSoft, size: 10.5)),
    );
  }
}

/// Mini-badge « E » pour les titres explicites.
class ExplicitBadge extends StatelessWidget {
  const ExplicitBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.kiki;
    return Tooltip(
      message: 'Explicite',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: k.textSoft.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          'E',
          style: KikiText.mono(
            color: k.text,
            size: 9,
          ).copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

/// Bouton icône rond translucide posé sur une image (retour, etc.).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: KikiZikColors.cream, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
