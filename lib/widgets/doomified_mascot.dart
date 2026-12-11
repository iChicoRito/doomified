import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../design_system/design_system.dart';

/// Poses taken from the 4x4 mascot sheet. Each value is the pose's crop box
/// (x, y, width, height) in the sheet's 2000x2000 coordinate space, and the
/// id prefix of its group in the sheet.
enum DoomifiedPose {
  welcome('58 120 480 440', 'pose-01'),
  shock('995 140 445 445', 'pose-03'),
  proud('1463 586 480 440', 'pose-08'),
  streak('565 1065 430 430', 'pose-10'),
  flying('50 1480 500 460', 'pose-13'),
  detective('504 1500 480 400', 'pose-14');

  const DoomifiedPose(this.viewBox, this.groupId);

  final String viewBox;
  final String groupId;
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
      // CSS is unsupported by flutter_svg.
      .then(
        (svg) =>
            _stripSheet(svg).replaceAll(RegExp(r'<style[\s\S]*?</style>'), ''),
      );

  /// Pose captions and the sheet title would bleed into neighbouring crops;
  /// the white page background would show as a box in dark mode.
  static String _stripSheet(String svg) => svg
      .replaceAll(RegExp(r'<g id="(pose-\d+-label|title)">[\s\S]*?</g>'), '')
      .replaceFirst(
        '<rect x="0" y="0" width="2000" height="2000" fill="#FFFFFF" />',
        '',
      );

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
        .scaleXY(
          begin: 1,
          end: 1.03,
          duration: 1600.ms,
          curve: Curves.easeInOut,
        );
  }
}

/// One pose with its real CSS animation (for example the welcome wave or the
/// flying swoop), played in a transparent local WebView.
///
/// Falls back to the static [DoomifiedMascot] when animations are off or no
/// WebView exists (widget tests). The page is loaded from a string with
/// JavaScript off, so it never touches the network.
class DoomifiedAnimatedMascot extends StatefulWidget {
  const DoomifiedAnimatedMascot({
    super.key,
    required this.pose,
    this.size = 170,
  });

  final DoomifiedPose pose;
  final double size;

  static final _html = <DoomifiedPose, Future<String>>{};

  static Future<String> _loadHtml(
    DoomifiedPose pose,
  ) => _html[pose] ??= rootBundle
      .loadString(DoomifiedMascot.assetPath)
      .then(
        (svg) =>
            '<!DOCTYPE html><html><head>'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            '<style>html,body{margin:0;background:transparent;overflow:hidden}'
            'svg{display:block;width:100vw;height:100vh}'
            // Only this pose is in view; stop the other 15 animating.
            'g[id^="pose-"]:not([id^="${pose.groupId}"]){display:none}</style>'
            '</head><body>'
            '${DoomifiedMascot._stripSheet(svg).replaceFirst('viewBox="0 0 2000 2000"', 'viewBox="${pose.viewBox}"')}'
            '</body></html>',
      );

  @override
  State<DoomifiedAnimatedMascot> createState() =>
      _DoomifiedAnimatedMascotState();
}

class _DoomifiedAnimatedMascotState extends State<DoomifiedAnimatedMascot> {
  WebViewController? _controller;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance == null) return;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(Colors.transparent);
    DoomifiedAnimatedMascot._loadHtml(widget.pose).then((html) {
      if (mounted) controller.loadHtmlString(html);
    });
    _controller = controller;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || DuoMotion.isDisabled(context)) {
      return DoomifiedMascot(pose: widget.pose, size: widget.size);
    }
    return Semantics(
      image: true,
      label: 'Doomified mascot',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: IgnorePointer(child: WebViewWidget(controller: controller)),
        ),
      ),
    );
  }
}
