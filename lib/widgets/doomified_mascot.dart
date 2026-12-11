import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../design_system/design_system.dart';

/// Poses taken from the 4x4 mascot sheet. Each value is the pose's crop box
/// (x, y, width, height) in the sheet's 2000x2000 coordinate space.
enum DoomifiedPose {
  welcome('58 120 480 440'),
  proud('1463 586 480 440'),
  detective('504 1500 480 400');

  const DoomifiedPose(this.viewBox);

  final String viewBox;
}

/// The Doomified mascot, cropped to one pose, with a gentle floating loop.
///
/// The source SVG animates with CSS, which flutter_svg cannot play, so the
/// pose renders static and the float is done in Flutter.
class DoomifiedMascot extends StatelessWidget {
  const DoomifiedMascot({super.key, required this.pose, this.size = 170});

  static const assetPath = 'assets/mascots/animated-doomified-mascot.svg';

  final DoomifiedPose pose;
  final double size;

  static Future<String>? _sheet;

  static Future<String> _loadSheet() => _sheet ??= rootBundle
      .loadString(assetPath)
      // CSS is unsupported by flutter_svg; pose captions and the sheet title
      // would bleed into neighbouring crops; the white page background would
      // show as a box in dark mode.
      .then((svg) => svg
          .replaceAll(RegExp(r'<style[\s\S]*?</style>'), '')
          .replaceAll(
            RegExp(r'<g id="(pose-\d+-label|title)">[\s\S]*?</g>'),
            '',
          )
          .replaceFirst(
            '<rect x="0" y="0" width="2000" height="2000" fill="#FFFFFF" />',
            '',
          ));

  @override
  Widget build(BuildContext context) {
    final picture = SizedBox.square(
      dimension: size,
      child: FutureBuilder<String>(
        future: _loadSheet(),
        builder: (context, snapshot) {
          final svg = snapshot.data;
          if (svg == null) return const SizedBox.shrink();
          return SvgPicture.string(
            svg.replaceFirst(
              'viewBox="0 0 2000 2000"',
              'viewBox="${pose.viewBox}"',
            ),
            fit: BoxFit.contain,
          );
        },
      ),
    );

    final mascot = Semantics(
      image: true,
      label: 'Doomified mascot',
      child: ExcludeSemantics(child: picture),
    );

    if (DuoMotion.isDisabled(context)) return mascot;
    return mascot
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: 0, end: -8, duration: 1600.ms, curve: Curves.easeInOut)
        .scaleXY(begin: 1, end: 1.03, duration: 1600.ms, curve: Curves.easeInOut);
  }
}
