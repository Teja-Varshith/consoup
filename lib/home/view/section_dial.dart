import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The section selector, as a dial.
///
/// The sections sit on one large circle whose centre is far *above* the screen,
/// so the arc they travel opens upward: the ends rise toward the banner's left
/// and right edges and the low point sits under the CTA. Whichever section
/// settles at that low point is the selected one, and it is drawn as a
/// parchment placard rather than a medallion.
///
/// Drag sideways to turn the dial, or tap a medallion to bring it down.
class SectionDial extends ConsumerStatefulWidget {
  const SectionDial({super.key});

  static const height = 140.0;

  /// How far the dial reaches up past its own slot, into the strip the
  /// carousel reserves below the banner for the overhanging CTA.
  ///
  /// Without this the arc could only start 35 below the banner's edge and its
  /// ends stopped in mid-air. It overflows rather than being laid out there so
  /// the carousel keeps its own geometry untouched. Matches the carousel's
  /// `_ctaOverhang + _bottomGap`.
  static const overlap = 50.0;

  /// How long the panel below takes to change colour. Shared so the sheet and
  /// the dial settle together.
  /// +
  static const transition = Duration(milliseconds: 300);
  static const curve = Curves.easeOutCubic;

  /// Circle radius.
  ///
  /// Solved rather than picked: with the low point at [_anchorY], this is the
  /// radius whose arc reaches the screen's edges exactly as it reaches the
  /// banner, so the track meets the banner at both ends instead of stopping
  /// short of it.
  static const _radius = 205.0;

  /// Angle between neighbouring sections.
  ///
  /// The floor on this is the placard: its neighbours have to clear the ends
  /// of it, labels included, or they sit on top of the name. At this radius
  /// one section out lands ~106 from the centre, which does.
  static const _step = 31 * math.pi / 180;

  /// Beyond this many sections out, a medallion has climbed far enough up the
  /// arc to leave the dial's box, so it is faded out rather than clipped.
  static const _fadeBy = 1.75;

  /// Where the low point of the arc sits, measured from the banner's bottom
  /// edge — which is the dial's own top once [overlap] is taken into account.
  static const _anchorY = 107.0;

  /// Drag distance that advances the dial by one section.
  static const _dragPerSection = 78.0;

  @override
  ConsumerState<SectionDial> createState() => _SectionDialState();
}

class _SectionDialState extends ConsumerState<SectionDial>
    with SingleTickerProviderStateMixin {
  /// Continuous position along the dial, in section units. Whole numbers are
  /// settled states; a drag moves this between them.
  late double _position;

  late final AnimationController _settle;
  Animation<double>? _settleTween;

  static final _count = ConstitutionSection.values.length;

  /// The dial runs end to end rather than looping: turning past the last
  /// section stops there instead of bringing the first one round again.
  int _sectionAt(double position) => position.round().clamp(0, _count - 1);

  /// How far section [i] sits from the low point of the arc.
  double _unitsFor(int i) => i - _position;

  @override
  void initState() {
    super.initState();
    _position = ConstitutionSection.values
        .indexOf(ref.read(selectedSectionProvider))
        .toDouble();

    _settle = AnimationController(vsync: this, duration: SectionDial.transition)
      ..addListener(() {
        final tween = _settleTween;
        if (tween == null) return;
        setState(() => _position = tween.value);
        // Publish from here rather than when the turn is ordered: the tween has
        // not moved yet at that point, so committing there published the
        // section being left instead of the one being turned to.
        _publish();
      });
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _settleOn(double target) {
    _settleTween = Tween<double>(
      begin: _position,
      end: target,
    ).animate(CurvedAnimation(parent: _settle, curve: SectionDial.curve));
    _settle.forward(from: 0);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _settle.stop();
    setState(() {
      // Dragging right brings earlier sections down, so the dial follows the
      // finger rather than running against it.
      _position = (_position - details.delta.dx / SectionDial._dragPerSection)
          .clamp(0.0, (_count - 1).toDouble());
    });
    _publish();
  }

  /// Publishes whichever section is now at the low point, and ticks once as it
  /// passes each one — the detent you feel on a real dial, so a turn registers
  /// in the hand and not only on screen.
  ///
  /// Driven off the live position, so it reports the same thing whether the
  /// dial is being dragged or settling on its own.
  void _publish() {
    final section = ConstitutionSection.values[_sectionAt(_position)];
    if (section == ref.read(selectedSectionProvider)) return;

    // mediumImpact, not selectionClick: the light tick is close to
    // imperceptible on a lot of Android hardware, and this is the only
    // confirmation that the turn registered.
    HapticFeedback.mediumImpact();
    ref.read(selectedSectionProvider.notifier).select(section);
  }

  /// Where a section sits, given how many units it is from the low point.
  ///
  /// The centre is [SectionDial._radius] above the anchor, so cos falls away
  /// from 1 as a section moves off the low point and lifts it up the screen.
  Offset _offsetFor(double units, double width) {
    final theta = units * SectionDial._step;
    return Offset(
      width / 2 + SectionDial._radius * math.sin(theta),
      SectionDial._anchorY - SectionDial._radius * (1 - math.cos(theta)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep in step when something other than a drag changes the section —
    // turning to the nearest copy of it, since the dial loops.
    ref.listen<ConstitutionSection>(selectedSectionProvider, (_, next) {
      if (_settle.isAnimating) return;
      final index = ConstitutionSection.values.indexOf(next);
      if (index == _sectionAt(_position)) return;
      _settleOn(_position + _unitsFor(index));
    });

    final width = MediaQuery.sizeOf(context).width;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: _onDragUpdate,
      // A drag can be taken away mid-turn — the drawer's own horizontal drag
      // competes for it. Without this the dial is left frozen between two
      // sections, showing half a placard over half a medallion.
      onHorizontalDragCancel: () => _settleOn(
        _position.roundToDouble().clamp(0.0, (_count - 1).toDouble()),
      ),
      onHorizontalDragEnd: (details) {
        // Let a flick carry to the next section rather than snapping back.
        final velocity = details.primaryVelocity ?? 0;
        final bias = velocity.abs() > 300 ? (velocity > 0 ? -0.5 : 0.5) : 0.0;
        _settleOn(
          (_position + bias).roundToDouble().clamp(
            0.0,
            (_count - 1).toDouble(),
          ),
        );
      },
      // Takes less room than it draws in: the extra reaches up into the strip
      // the carousel keeps below the banner, so the track can meet the banner
      // at both ends. Deliberately unpainted — the page behind already carries
      // the section's wash, and a background here would cover the CTA pill
      // that overhangs into the same strip.
      child: SizedBox(
        height: SectionDial.height - SectionDial.overlap,
        child: OverflowBox(
          maxHeight: SectionDial.height,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: SectionDial.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // The track the sections travel on, drawn so the arc is
                // legible even where no section currently sits on it.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ChakraTrackPainter(
                      color: ConstitutionSection
                          .values[_sectionAt(_position)]
                          .mark
                          .withValues(alpha: 0.34),
                      position: _position,
                      count: _count,
                    ),
                  ),
                ),
                for (var i = 0; i < _count; i++) ..._buildSection(i, width),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSection(int i, double width) {
    final section = ConstitutionSection.values[i];
    final units = _unitsFor(i);
    final distance = units.abs();
    final at = _offsetFor(units, width);

    // Crossfade rather than switch: mid-drag the placard is part way into
    // being the medallion, which is what makes the dial feel physical.
    final asBoard = (1 - (distance * 2.2)).clamp(0.0, 1.0);

    return [
      if (asBoard < 1)
        Positioned(
          left: at.dx,
          top: at.dy,
          child: FractionalTranslation(
            translation: const Offset(-0.5, -0.5),
            child: Opacity(
              opacity:
                  (1 - asBoard) *
                  ((SectionDial._fadeBy - distance) / 0.75).clamp(0.0, 1.0),
              child: Transform.scale(
                scale: (1 - distance * 0.12).clamp(0.72, 1.0),
                child: _Medallion(
                  section: section,
                  // Turn the short way round, not back through the middle.
                  onTap: () => _settleOn(_position + units),
                ),
              ),
            ),
          ),
        ),
      if (asBoard > 0)
        Positioned(
          left: at.dx,
          top: at.dy,
          child: IgnorePointer(
            ignoring: asBoard < 0.5,
            child: FractionalTranslation(
              translation: const Offset(-0.5, -0.5),
              child: Opacity(
                opacity: asBoard,
                child: Transform.scale(
                  scale: 0.9 + 0.1 * asBoard,
                  child: ParchmentPlacard(section: section),
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

/// The track the sections ride on, drawn as the wheel it actually is: the rim
/// is the arc itself, and a spoke runs out from the wheel's centre to each
/// section, so every pill reads as sitting on the end of its own spoke.
///
/// Both are swept from the same circle the sections are placed on, so the
/// drawing and the medallions cannot disagree about where the arc is. The
/// centre is a long way above the box ([SectionDial._radius] up from the
/// anchor), so only the outer half of each spoke is on screen — enough to see
/// them converging upward, which is what makes the arc read as a wheel.
///
/// Everything is clipped to the box and fades out as it approaches the top
/// edge: the spokes would otherwise run up over the banner, and at this radius
/// the rim climbs steeply near the ends and would be cut off mid-stroke.
class _ChakraTrackPainter extends CustomPainter {
  final Color color;

  /// Live dial position, in section units — the spokes turn with it.
  final double position;
  final int count;

  const _ChakraTrackPainter({
    required this.color,
    required this.position,
    required this.count,
  });

  /// Runs all the way to the top of the box, which is the banner's edge — the
  /// track is meant to meet the banner, not stop below it.
  static const _topPadding = 0.0;

  /// How far short of the rim a spoke stops, so it points *at* its pill
  /// instead of running out under the face of it.
  static const _pillGap = 27.0;

  /// Where the fade finishes, measured down from the top of the box.
  static const _fadeDepth = 38.0;

  /// A stroke that fades in as it comes down away from the banner's edge.
  ///
  /// One shader per stroke rather than one for the whole painter: each spoke
  /// carries its own weight, and a shader replaces a paint's colour outright
  /// so the alpha has to be baked into the gradient.
  Paint _stroke(Size size, double opacity, double width) {
    final shade = color.withValues(alpha: (color.a * opacity).clamp(0.0, 1.0));
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [shade.withValues(alpha: 0), shade],
        stops: const [0, 1],
      ).createShader(Rect.fromLTWH(0, 0, size.width, _fadeDepth));
  }

  @override
  void paint(Canvas canvas, Size size) {
    const r = SectionDial._radius;
    final cx = size.width / 2;
    final centre = Offset(cx, SectionDial._anchorY - r);

    // The spokes reach far past the top of the box on their way to the hub,
    // and the rim's ends climb out of it too.
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    _paintSpokes(canvas, size, centre);
    _paintRim(canvas, size, cx);

    canvas.restore();
  }

  void _paintSpokes(Canvas canvas, Size size, Offset centre) {
    const r = SectionDial._radius;

    for (var i = 0; i < count; i++) {
      final units = i - position;
      final distance = units.abs();
      // Past this the spoke has swung up out of the box entirely; skip the
      // work rather than lean on the clip.
      if (distance > 2.6) continue;

      final theta = units * SectionDial._step;
      final direction = Offset(math.sin(theta), math.cos(theta));

      // The spoke under the placard carries the most weight, and the ones
      // further round thin out as they climb — the same falloff the
      // medallions themselves use.
      final weight = (1 - distance * 0.3).clamp(0.3, 1.0);

      canvas.drawLine(
        centre,
        centre + direction * (r - _pillGap),
        _stroke(size, weight, 1.1 + 0.9 * weight),
      );
    }
  }

  void _paintRim(Canvas canvas, Size size, double cx) {
    const r = SectionDial._radius;

    // Two limits on how far round to sweep: the screen's edge, and the top of
    // the box. Take whichever bites first.
    final byWidth = math.asin((cx / r).clamp(0.0, 1.0));
    final rise = (SectionDial._anchorY - _topPadding) / r;
    final byHeight = rise >= 1 ? math.pi / 2 : math.acos(1 - rise);
    final sweep = math.min(byWidth, byHeight);

    final path = Path();
    const steps = 140;
    for (var i = 0; i <= steps; i++) {
      final theta = -sweep + 2 * sweep * (i / steps);
      final x = cx + r * math.sin(theta);
      final y = SectionDial._anchorY - r * (1 - math.cos(theta));
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }

    canvas.drawPath(path, _stroke(size, 1, 1.6));
  }

  @override
  bool shouldRepaint(_ChakraTrackPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.position != position ||
      oldDelegate.count != count;
}

/// A section waiting its turn on the arc.
class _Medallion extends StatelessWidget {
  final ConstitutionSection section;
  final VoidCallback onTap;

  const _Medallion({required this.section, required this.onTap});

  static const _size = 50.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.surface,
          shape: CircleBorder(
            side: BorderSide(color: AppColors.rule, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: _size,
              child: Center(
                child: SvgPicture.asset(
                  section.art,
                  height: 22,
                  width: 22,
                  colorFilter: const ColorFilter.mode(
                    AppColors.inkMuted,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          section.label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}

/// The selected section, named on a small unrolled sheet: rolled ends down
/// either side, the name cut into the face, and a wax seal at the corner.
///
/// Echoes the scroll in the banner artwork rather than introducing a new
/// object, and stays on paper and ink like every other surface in the app.
class ParchmentPlacard extends StatelessWidget {
  final ConstitutionSection section;

  const ParchmentPlacard({super.key, required this.section});

  static const _rollWidth = 9.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Rolled ends, drawn under the sheet so they read as the same
          // length of parchment continuing past it.
          Positioned(left: -4, top: 6, bottom: 6, child: _roll()),
          Positioned(right: -4, top: 6, bottom: 6, child: _roll()),

          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: AppColors.ruleStrong),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E5A4B32),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    section.label.toUpperCase(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      height: 1,
                      color: section.mark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // A rule in the section's own colour — the one place the
                  // hue appears at full strength.
                  Container(
                    height: 1.5,
                    width: 26,
                    color: section.mark.withValues(alpha: 0.45),
                  ),
                ],
              ),
            ),
          ),

          Positioned(right: -10, bottom: -2, child: const _WaxSeal()),
        ],
      ),
    );
  }

  Widget _roll() {
    return Container(
      width: _rollWidth,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_rollWidth / 2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.rule, AppColors.ruleStrong],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x335A4B32),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

class _WaxSeal extends StatelessWidget {
  const _WaxSeal();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 21,
      width: 21,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.danger,
        border: Border.all(color: const Color(0xFF8C2717), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.star_rounded,
        size: 12,
        color: Colors.white.withValues(alpha: 0.78),
      ),
    );
  }
}
