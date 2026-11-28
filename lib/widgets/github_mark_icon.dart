import 'package:material_ui/material_ui.dart';

/// 24×24 矢量 GitHub Octocat 图标，支持浅/深色自适应着色。
class GitHubMarkIcon extends StatelessWidget {
  const GitHubMarkIcon({
    super.key,
    this.size = 22,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GitHubMarkPainter(effectiveColor),
      ),
    );
  }
}

class _GitHubMarkPainter extends CustomPainter {
  const _GitHubMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 24.0;
    final path = Path()
      ..moveTo(12.000 * s, 0.297 * s)
      ..cubicTo(5.370 * s, 0.297 * s, 0.000 * s, 5.670 * s, 0.000 * s, 12.297 * s)
      ..cubicTo(0.000 * s, 17.600 * s, 3.438 * s, 22.097 * s, 8.205 * s, 23.682 * s)
      ..cubicTo(8.805 * s, 23.795 * s, 9.025 * s, 23.424 * s, 9.025 * s, 23.105 * s)
      ..cubicTo(9.025 * s, 22.820 * s, 9.015 * s, 22.065 * s, 9.010 * s, 21.065 * s)
      ..cubicTo(5.672 * s, 21.789 * s, 4.968 * s, 19.455 * s, 4.968 * s, 19.455 * s)
      ..cubicTo(4.422 * s, 18.070 * s, 3.633 * s, 17.700 * s, 3.633 * s, 17.700 * s)
      ..cubicTo(2.546 * s, 16.956 * s, 3.717 * s, 16.971 * s, 3.717 * s, 16.971 * s)
      ..cubicTo(4.922 * s, 17.055 * s, 5.555 * s, 18.207 * s, 5.555 * s, 18.207 * s)
      ..cubicTo(6.625 * s, 20.042 * s, 8.364 * s, 19.512 * s, 9.050 * s, 19.205 * s)
      ..cubicTo(9.158 * s, 18.429 * s, 9.467 * s, 17.900 * s, 9.810 * s, 17.600 * s)
      ..cubicTo(7.145 * s, 17.300 * s, 4.344 * s, 16.268 * s, 4.344 * s, 11.670 * s)
      ..cubicTo(4.344 * s, 10.360 * s, 4.809 * s, 9.290 * s, 5.579 * s, 8.450 * s)
      ..cubicTo(5.444 * s, 8.147 * s, 5.039 * s, 6.927 * s, 5.684 * s, 5.274 * s)
      ..cubicTo(5.684 * s, 5.274 * s, 6.689 * s, 4.952 * s, 8.984 * s, 6.504 * s)
      ..cubicTo(9.944 * s, 6.237 * s, 10.964 * s, 6.105 * s, 11.984 * s, 6.099 * s)
      ..cubicTo(13.004 * s, 6.105 * s, 14.024 * s, 6.237 * s, 14.984 * s, 6.504 * s)
      ..cubicTo(17.264 * s, 4.952 * s, 18.269 * s, 5.274 * s, 18.269 * s, 5.274 * s)
      ..cubicTo(18.914 * s, 6.927 * s, 18.509 * s, 8.147 * s, 18.389 * s, 8.450 * s)
      ..cubicTo(19.154 * s, 9.290 * s, 19.619 * s, 10.360 * s, 19.619 * s, 11.670 * s)
      ..cubicTo(19.619 * s, 16.280 * s, 16.814 * s, 17.295 * s, 14.144 * s, 17.590 * s)
      ..cubicTo(14.564 * s, 17.950 * s, 14.954 * s, 18.686 * s, 14.954 * s, 19.810 * s)
      ..cubicTo(14.954 * s, 21.416 * s, 14.939 * s, 22.706 * s, 14.939 * s, 23.096 * s)
      ..cubicTo(14.939 * s, 23.411 * s, 15.149 * s, 23.786 * s, 15.764 * s, 23.666 * s)
      ..cubicTo(20.565 * s, 22.092 * s, 24.000 * s, 17.592 * s, 24.000 * s, 12.297 * s)
      ..cubicTo(24.000 * s, 5.670 * s, 18.627 * s, 0.297 * s, 12.000 * s, 0.297 * s)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _GitHubMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
