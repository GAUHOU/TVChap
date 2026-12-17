import 'package:flutter/material.dart';

/// Identifiants des icônes vectorielles professionnelles de TVChap.
enum TvChapIcons {
  arrowBack,
  arrowForward,
  chevronRight,
  chevronDown,
  chevronUp,
  close,
  check,
  refresh,
  user,
  userFilled,
  userX,
  lock,
  lockClock,
  mail,
  phone,
  eye,
  eyeOff,
  logOut,
  home,
  homeFilled,
  grid,
  gridFilled,
  heart,
  heartFilled,
  history,
  search,
  bell,
  globe,
  share,
  wifiOff,
  tv,
  liveTv,
  trophy,
  film,
  music,
  newspaper,
  bookOpen,
  graduationCap,
  trendingUp,
  smile,
  palette,
  utensils,
  sun,
  sparkles,
  play,
  playFilled,
  playCircleFilled,
  pause,
  volumeUp,
  volumeOff,
  cast,
  settings,
  maximize,
  equalizer,
  clock,
  info,
  infoFilled,
  signal,
  hd,
  crown,
  creditCard,
  wallet,
  calendar,
  barChart,
  smartphone,
  cloudOff,
  radioOff,
  radioChecked,
  liveDot,
}

/// Widget d'icône vectorielle homogène (grille 24×24, trait arrondi).
class TvChapIcon extends StatelessWidget {
  const TvChapIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2.0,
  });

  final TvChapIcons icon;
  final double? size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final resolvedSize = size ?? theme.size ?? 24.0;
    final resolvedColor = color ?? theme.color ?? const Color(0xFF17202B);
    return SizedBox(
      width: resolvedSize,
      height: resolvedSize,
      child: CustomPaint(
        painter: _TvChapIconPainter(
          icon: icon,
          color: resolvedColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _TvChapIconPainter extends CustomPainter {
  const _TvChapIconPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
  });

  final TvChapIcons icon;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 24.0;
    final scaleY = size.height / 24.0;
    final scale = scaleX < scaleY ? scaleX : scaleY;

    canvas.save();
    canvas.scale(scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (icon) {
      case TvChapIcons.arrowBack:
        canvas.drawLine(const Offset(19, 12), const Offset(5, 12), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(12, 19)
            ..lineTo(5, 12)
            ..lineTo(12, 5),
          stroke,
        );

      case TvChapIcons.arrowForward:
        canvas.drawLine(const Offset(5, 12), const Offset(19, 12), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(12, 5)
            ..lineTo(19, 12)
            ..lineTo(12, 19),
          stroke,
        );

      case TvChapIcons.chevronRight:
        canvas.drawPath(
          Path()
            ..moveTo(9, 18)
            ..lineTo(15, 12)
            ..lineTo(9, 6),
          stroke,
        );

      case TvChapIcons.chevronDown:
        canvas.drawPath(
          Path()
            ..moveTo(6, 9)
            ..lineTo(12, 15)
            ..lineTo(18, 9),
          stroke,
        );

      case TvChapIcons.chevronUp:
        canvas.drawPath(
          Path()
            ..moveTo(18, 15)
            ..lineTo(12, 9)
            ..lineTo(6, 15),
          stroke,
        );

      case TvChapIcons.close:
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), stroke);
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke);

      case TvChapIcons.check:
        canvas.drawPath(
          Path()
            ..moveTo(20, 6)
            ..lineTo(9, 17)
            ..lineTo(4, 12),
          stroke,
        );

      case TvChapIcons.refresh:
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 8.5),
          -0.4,
          4.9,
          false,
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(20.5, 4.5)
            ..lineTo(20.5, 9.5)
            ..lineTo(15.5, 9.5),
          stroke,
        );

      case TvChapIcons.user:
        canvas.drawCircle(const Offset(12, 7.5), 3.8, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(5, 20.5)
            ..lineTo(5, 18.5)
            ..arcToPoint(
              const Offset(9, 14.5),
              radius: const Radius.circular(4),
            )
            ..lineTo(15, 14.5)
            ..arcToPoint(
              const Offset(19, 18.5),
              radius: const Radius.circular(4),
            )
            ..lineTo(19, 20.5),
          stroke,
        );

      case TvChapIcons.userFilled:
        canvas.drawCircle(const Offset(12, 7.5), 4, fill);
        canvas.drawPath(
          Path()
            ..moveTo(4.5, 20.5)
            ..lineTo(4.5, 18.5)
            ..arcToPoint(
              const Offset(8.5, 14.5),
              radius: const Radius.circular(4),
            )
            ..lineTo(15.5, 14.5)
            ..arcToPoint(
              const Offset(19.5, 18.5),
              radius: const Radius.circular(4),
            )
            ..lineTo(19.5, 20.5)
            ..close(),
          fill,
        );

      case TvChapIcons.userX:
        canvas.drawCircle(const Offset(9, 8), 3.8, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(3, 20)
            ..cubicTo(3, 16.6, 5.7, 14.6, 9, 14.6)
            ..cubicTo(11.3, 14.6, 13.4, 15.6, 14.4, 17.4),
          stroke,
        );
        canvas.drawLine(const Offset(16.5, 9.5), const Offset(21, 14), stroke);
        canvas.drawLine(const Offset(21, 9.5), const Offset(16.5, 14), stroke);

      case TvChapIcons.lock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 11, 16, 10),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8, 11)
            ..lineTo(8, 7.5)
            ..arcToPoint(
              const Offset(16, 7.5),
              radius: const Radius.circular(4),
            )
            ..lineTo(16, 11),
          stroke,
        );

      case TvChapIcons.lockClock:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 11, 13, 9),
            const Radius.circular(2),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7.5, 11)
            ..lineTo(7.5, 7.5)
            ..arcToPoint(
              const Offset(13.5, 7.5),
              radius: const Radius.circular(3),
            )
            ..lineTo(13.5, 11),
          stroke,
        );
        canvas.drawCircle(const Offset(17.5, 17.5), 4, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(17.5, 15.8)
            ..lineTo(17.5, 17.5)
            ..lineTo(18.8, 18.2),
          stroke,
        );

      case TvChapIcons.mail:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5, 18, 14),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3.5, 6.5)
            ..lineTo(12, 13)
            ..lineTo(20.5, 6.5),
          stroke,
        );

      case TvChapIcons.phone:
        canvas.drawPath(
          Path()
            ..moveTo(21, 16.5)
            ..lineTo(21, 19.2)
            ..arcToPoint(
              const Offset(19, 21),
              radius: const Radius.circular(2),
            )
            ..cubicTo(10.5, 20.5, 3.5, 13.5, 3, 5)
            ..arcToPoint(
              const Offset(4.8, 3),
              radius: const Radius.circular(2),
            )
            ..lineTo(7.5, 3)
            ..arcToPoint(
              const Offset(9.4, 4.7),
              radius: const Radius.circular(2),
            )
            ..lineTo(10.1, 7.5)
            ..arcToPoint(
              const Offset(9.5, 9.6),
              radius: const Radius.circular(2),
            )
            ..lineTo(8.1, 11)
            ..cubicTo(9.4, 13.3, 10.7, 14.6, 13, 15.9)
            ..lineTo(14.4, 14.5)
            ..arcToPoint(
              const Offset(16.5, 13.9),
              radius: const Radius.circular(2),
            )
            ..lineTo(19.3, 14.6)
            ..arcToPoint(
              const Offset(21, 16.5),
              radius: const Radius.circular(2),
            ),
          stroke,
        );

      case TvChapIcons.eye:
        canvas.drawPath(
          Path()
            ..moveTo(2.5, 12)
            ..cubicTo(5, 6.8, 8.5, 5, 12, 5)
            ..cubicTo(15.5, 5, 19, 6.8, 21.5, 12)
            ..cubicTo(19, 17.2, 15.5, 19, 12, 19)
            ..cubicTo(8.5, 19, 5, 17.2, 2.5, 12),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 12), 2.8, stroke);

      case TvChapIcons.eyeOff:
        canvas.drawPath(
          Path()
            ..moveTo(3, 12)
            ..cubicTo(5.3, 7.2, 8.6, 5.2, 12, 5.2)
            ..cubicTo(15.4, 5.2, 18.7, 7.2, 21, 12),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(6.5, 16.5)
            ..cubicTo(8.2, 18, 10, 18.8, 12, 18.8)
            ..cubicTo(15.4, 18.8, 18.7, 16.8, 21, 12),
          stroke,
        );
        canvas.drawLine(const Offset(3.5, 3.5), const Offset(20.5, 20.5), stroke);

      case TvChapIcons.logOut:
        canvas.drawPath(
          Path()
            ..moveTo(9, 21)
            ..lineTo(5, 21)
            ..arcToPoint(
              const Offset(3, 19),
              radius: const Radius.circular(2),
            )
            ..lineTo(3, 5)
            ..arcToPoint(
              const Offset(5, 3),
              radius: const Radius.circular(2),
            )
            ..lineTo(9, 3),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 17)
            ..lineTo(21, 12)
            ..lineTo(16, 7),
          stroke,
        );
        canvas.drawLine(const Offset(21, 12), const Offset(9, 12), stroke);

      case TvChapIcons.home:
        canvas.drawPath(
          Path()
            ..moveTo(3, 10.5)
            ..lineTo(12, 3)
            ..lineTo(21, 10.5)
            ..lineTo(21, 19.5)
            ..arcToPoint(
              const Offset(19, 21),
              radius: const Radius.circular(1.8),
            )
            ..lineTo(5, 21)
            ..arcToPoint(
              const Offset(3, 19.5),
              radius: const Radius.circular(1.8),
            )
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 21)
            ..lineTo(9.5, 13.5)
            ..lineTo(14.5, 13.5)
            ..lineTo(14.5, 21),
          stroke,
        );

      case TvChapIcons.homeFilled:
        canvas.drawPath(
          Path()
            ..moveTo(3, 10.2)
            ..lineTo(12, 3)
            ..lineTo(21, 10.2)
            ..lineTo(21, 19.5)
            ..arcToPoint(
              const Offset(19, 21),
              radius: const Radius.circular(2),
            )
            ..lineTo(14.5, 21)
            ..lineTo(14.5, 14)
            ..lineTo(9.5, 14)
            ..lineTo(9.5, 21)
            ..lineTo(5, 21)
            ..arcToPoint(
              const Offset(3, 19.5),
              radius: const Radius.circular(2),
            )
            ..close(),
          fill,
        );

      case TvChapIcons.grid:
        for (final rect in const [
          Rect.fromLTWH(3.5, 3.5, 7, 7),
          Rect.fromLTWH(13.5, 3.5, 7, 7),
          Rect.fromLTWH(3.5, 13.5, 7, 7),
          Rect.fromLTWH(13.5, 13.5, 7, 7),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(1.8)),
            stroke,
          );
        }

      case TvChapIcons.gridFilled:
        for (final rect in const [
          Rect.fromLTWH(3.5, 3.5, 7, 7),
          Rect.fromLTWH(13.5, 3.5, 7, 7),
          Rect.fromLTWH(3.5, 13.5, 7, 7),
          Rect.fromLTWH(13.5, 13.5, 7, 7),
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            fill,
          );
        }

      case TvChapIcons.heart:
        canvas.drawPath(_heartPath(), stroke);

      case TvChapIcons.heartFilled:
        canvas.drawPath(_heartPath(), fill);

      case TvChapIcons.history:
        canvas.drawPath(
          Path()
            ..moveTo(3, 12)
            ..arcToPoint(
              const Offset(12, 3),
              radius: const Radius.circular(9),
            )
            ..arcToPoint(
              const Offset(21, 12),
              radius: const Radius.circular(9),
            )
            ..arcToPoint(
              const Offset(12, 21),
              radius: const Radius.circular(9),
            )
            ..arcToPoint(
              const Offset(5.6, 18.4),
              radius: const Radius.circular(9),
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 6.5)
            ..lineTo(3, 12)
            ..lineTo(8.5, 12),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 7.5)
            ..lineTo(12, 12.2)
            ..lineTo(15.5, 14),
          stroke,
        );

      case TvChapIcons.search:
        canvas.drawCircle(const Offset(10.8, 10.8), 7.2, stroke);
        canvas.drawLine(
          const Offset(16.2, 16.2),
          const Offset(20.5, 20.5),
          stroke,
        );

      case TvChapIcons.bell:
        canvas.drawPath(
          Path()
            ..moveTo(6, 9)
            ..arcToPoint(
              const Offset(18, 9),
              radius: const Radius.circular(6),
            )
            ..cubicTo(18, 14.5, 20.5, 16.5, 21, 17.2)
            ..lineTo(3, 17.2)
            ..cubicTo(3.5, 16.5, 6, 14.5, 6, 9)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10.2, 20.4)
            ..cubicTo(11.1, 21.7, 12.9, 21.7, 13.8, 20.4),
          stroke,
        );

      case TvChapIcons.globe:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(12, 12), width: 8.5, height: 18),
          stroke,
        );
        canvas.drawLine(const Offset(3, 12), const Offset(21, 12), stroke);

      case TvChapIcons.share:
        canvas.drawCircle(const Offset(18, 5.5), 2.5, stroke);
        canvas.drawCircle(const Offset(6, 12), 2.5, stroke);
        canvas.drawCircle(const Offset(18, 18.5), 2.5, stroke);
        canvas.drawLine(
          const Offset(8.2, 10.8),
          const Offset(15.8, 6.7),
          stroke,
        );
        canvas.drawLine(
          const Offset(8.2, 13.2),
          const Offset(15.8, 17.3),
          stroke,
        );

      case TvChapIcons.wifiOff:
        canvas.drawPath(
          Path()
            ..moveTo(8.5, 16.2)
            ..arcToPoint(
              const Offset(15.5, 16.2),
              radius: const Radius.circular(5),
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.2, 12.6)
            ..arcToPoint(
              const Offset(10, 10.2),
              radius: const Radius.circular(9.5),
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(14.8, 10.5)
            ..arcToPoint(
              const Offset(18.8, 12.6),
              radius: const Radius.circular(9.5),
            ),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 19.5), 1.1, fill);
        canvas.drawLine(const Offset(3.5, 3.5), const Offset(20.5, 20.5), stroke);

      case TvChapIcons.tv:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 4.5, 19, 13),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(8, 20.5), const Offset(16, 20.5), stroke);
        canvas.drawLine(const Offset(12, 17.5), const Offset(12, 20.5), stroke);

      case TvChapIcons.liveTv:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 6.5, 19, 13.5),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16.5, 3)
            ..lineTo(12, 6.5)
            ..lineTo(7.5, 3),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10.2, 10.5)
            ..lineTo(15, 13.25)
            ..lineTo(10.2, 16)
            ..close(),
          fill,
        );

      case TvChapIcons.trophy:
        canvas.drawPath(
          Path()
            ..moveTo(7, 4)
            ..lineTo(17, 4)
            ..lineTo(16.3, 11)
            ..arcToPoint(
              const Offset(7.7, 11),
              radius: const Radius.circular(4.5),
            )
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(7, 6)
            ..lineTo(4.5, 6)
            ..arcToPoint(
              const Offset(4.5, 10.5),
              radius: const Radius.circular(2.2),
              clockwise: false,
            )
            ..lineTo(7.3, 10.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(17, 6)
            ..lineTo(19.5, 6)
            ..arcToPoint(
              const Offset(19.5, 10.5),
              radius: const Radius.circular(2.2),
            )
            ..lineTo(16.7, 10.5),
          stroke,
        );
        canvas.drawLine(const Offset(12, 15.2), const Offset(12, 19.5), stroke);
        canvas.drawLine(const Offset(8, 20), const Offset(16, 20), stroke);

      case TvChapIcons.film:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4, 18, 16),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(7.5, 4), const Offset(7.5, 20), stroke);
        canvas.drawLine(const Offset(16.5, 4), const Offset(16.5, 20), stroke);
        canvas.drawLine(const Offset(3, 12), const Offset(21, 12), stroke);
        canvas.drawLine(const Offset(3, 8), const Offset(7.5, 8), stroke);
        canvas.drawLine(const Offset(3, 16), const Offset(7.5, 16), stroke);
        canvas.drawLine(const Offset(16.5, 8), const Offset(21, 8), stroke);
        canvas.drawLine(const Offset(16.5, 16), const Offset(21, 16), stroke);

      case TvChapIcons.music:
        canvas.drawPath(
          Path()
            ..moveTo(9, 17.5)
            ..lineTo(9, 5.5)
            ..lineTo(19.5, 4)
            ..lineTo(19.5, 15.5),
          stroke,
        );
        canvas.drawCircle(const Offset(6.8, 17.5), 2.3, stroke);
        canvas.drawCircle(const Offset(17.2, 15.5), 2.3, stroke);

      case TvChapIcons.newspaper:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 4, 16, 16),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(8, 8.5), const Offset(16, 8.5), stroke);
        canvas.drawLine(const Offset(8, 12.5), const Offset(16, 12.5), stroke);
        canvas.drawLine(const Offset(8, 16), const Offset(13, 16), stroke);

      case TvChapIcons.bookOpen:
        canvas.drawPath(
          Path()
            ..moveTo(2.5, 5.5)
            ..lineTo(9, 5.5)
            ..arcToPoint(
              const Offset(12, 8.5),
              radius: const Radius.circular(3),
            )
            ..lineTo(12, 19.5)
            ..arcToPoint(
              const Offset(9, 17),
              radius: const Radius.circular(2.5),
              clockwise: false,
            )
            ..lineTo(2.5, 17)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(21.5, 5.5)
            ..lineTo(15, 5.5)
            ..arcToPoint(
              const Offset(12, 8.5),
              radius: const Radius.circular(3),
              clockwise: false,
            )
            ..lineTo(12, 19.5)
            ..arcToPoint(
              const Offset(15, 17),
              radius: const Radius.circular(2.5),
            )
            ..lineTo(21.5, 17)
            ..close(),
          stroke,
        );

      case TvChapIcons.graduationCap:
        canvas.drawPath(
          Path()
            ..moveTo(22, 10)
            ..lineTo(12, 5)
            ..lineTo(2, 10)
            ..lineTo(12, 15)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(22, 10), const Offset(22, 16), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(6, 12)
            ..lineTo(6, 17)
            ..cubicTo(6, 18.8, 8.7, 20, 12, 20)
            ..cubicTo(15.3, 20, 18, 18.8, 18, 17)
            ..lineTo(18, 12),
          stroke,
        );

      case TvChapIcons.trendingUp:
        canvas.drawPath(
          Path()
            ..moveTo(22, 7)
            ..lineTo(13.5, 15.5)
            ..lineTo(8.5, 10.5)
            ..lineTo(2, 17),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 7)
            ..lineTo(22, 7)
            ..lineTo(22, 13),
          stroke,
        );

      case TvChapIcons.smile:
        canvas.drawCircle(const Offset(12, 12), 9.5, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(8, 14.2)
            ..cubicTo(9.2, 16, 10.5, 16.8, 12, 16.8)
            ..cubicTo(13.5, 16.8, 14.8, 16, 16, 14.2),
          stroke,
        );
        canvas.drawCircle(const Offset(9, 9.5), 1.0, fill);
        canvas.drawCircle(const Offset(15, 9.5), 1.0, fill);

      case TvChapIcons.palette:
        canvas.drawPath(
          Path()
            ..moveTo(12, 2.5)
            ..cubicTo(6.7, 2.5, 2.5, 6.7, 2.5, 12)
            ..cubicTo(2.5, 17.3, 6.7, 21.5, 12, 21.5)
            ..cubicTo(13.3, 21.5, 14.2, 20.6, 14.2, 19.4)
            ..cubicTo(14.2, 18.8, 14.0, 18.3, 13.7, 17.9)
            ..cubicTo(13.3, 17.4, 13.6, 16.7, 14.3, 16.7)
            ..lineTo(16.5, 16.7)
            ..cubicTo(19.3, 16.7, 21.5, 14.5, 21.5, 11.8)
            ..cubicTo(21.5, 6.6, 17.3, 2.5, 12, 2.5)
            ..close(),
          stroke,
        );
        canvas.drawCircle(const Offset(7.5, 10.5), 1.1, fill);
        canvas.drawCircle(const Offset(10.5, 7.2), 1.1, fill);
        canvas.drawCircle(const Offset(14.8, 7.5), 1.1, fill);
        canvas.drawCircle(const Offset(17.2, 11.0), 1.1, fill);

      case TvChapIcons.utensils:
        // Fork (left)
        canvas.drawLine(const Offset(6, 3), const Offset(6, 9), stroke);
        canvas.drawLine(const Offset(9, 3), const Offset(9, 9), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(4.5, 3)
            ..lineTo(4.5, 8.5)
            ..arcToPoint(
              const Offset(10.5, 8.5),
              radius: const Radius.circular(3),
              clockwise: false,
            )
            ..lineTo(10.5, 3),
          stroke,
        );
        canvas.drawLine(const Offset(7.5, 11.5), const Offset(7.5, 21), stroke);
        // Knife (right)
        canvas.drawPath(
          Path()
            ..moveTo(17, 21)
            ..lineTo(17, 3)
            ..cubicTo(19.8, 4.5, 20.5, 8.5, 19.5, 13.5)
            ..lineTo(17, 13.5),
          stroke,
        );

      case TvChapIcons.sun:
        canvas.drawCircle(const Offset(12, 12), 4.2, stroke);
        for (final seg in const [
          [Offset(12, 2.5), Offset(12, 4.8)],
          [Offset(12, 19.2), Offset(12, 21.5)],
          [Offset(2.5, 12), Offset(4.8, 12)],
          [Offset(19.2, 12), Offset(21.5, 12)],
          [Offset(5.3, 5.3), Offset(7.0, 7.0)],
          [Offset(17.0, 17.0), Offset(18.7, 18.7)],
          [Offset(18.7, 5.3), Offset(17.0, 7.0)],
          [Offset(7.0, 17.0), Offset(5.3, 18.7)],
        ]) {
          canvas.drawLine(seg[0], seg[1], stroke);
        }

      case TvChapIcons.sparkles:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..lineTo(14.1, 9.2)
            ..lineTo(20.2, 11.3)
            ..lineTo(14.1, 13.4)
            ..lineTo(12, 19.5)
            ..lineTo(9.9, 13.4)
            ..lineTo(3.8, 11.3)
            ..lineTo(9.9, 9.2)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(19, 3.5), const Offset(19, 6.5), stroke);
        canvas.drawLine(const Offset(17.5, 5), const Offset(20.5, 5), stroke);

      case TvChapIcons.play:
        canvas.drawPath(
          Path()
            ..moveTo(6.5, 4.5)
            ..lineTo(19, 12)
            ..lineTo(6.5, 19.5)
            ..close(),
          stroke,
        );

      case TvChapIcons.playFilled:
        canvas.drawPath(
          Path()
            ..moveTo(6.5, 4.5)
            ..lineTo(19, 12)
            ..lineTo(6.5, 19.5)
            ..close(),
          fill,
        );

      case TvChapIcons.playCircleFilled:
        canvas.drawCircle(const Offset(12, 12), 10, fill);
        final cutout = Paint()
          ..color = const Color(0xFF101723)
          ..style = PaintingStyle.fill;
        canvas.drawPath(
          Path()
            ..moveTo(9.8, 8)
            ..lineTo(16.5, 12)
            ..lineTo(9.8, 16)
            ..close(),
          cutout,
        );

      case TvChapIcons.pause:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 5, 4, 14),
            const Radius.circular(1.2),
          ),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(14, 5, 4, 14),
            const Radius.circular(1.2),
          ),
          fill,
        );

      case TvChapIcons.volumeUp:
        canvas.drawPath(
          Path()
            ..moveTo(11, 5)
            ..lineTo(6.5, 9)
            ..lineTo(3, 9)
            ..lineTo(3, 15)
            ..lineTo(6.5, 15)
            ..lineTo(11, 19)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(15.2, 8.8)
            ..arcToPoint(
              const Offset(15.2, 15.2),
              radius: const Radius.circular(4.5),
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(18.2, 6.2)
            ..arcToPoint(
              const Offset(18.2, 17.8),
              radius: const Radius.circular(8.2),
            ),
          stroke,
        );

      case TvChapIcons.volumeOff:
        canvas.drawPath(
          Path()
            ..moveTo(11, 5)
            ..lineTo(6.5, 9)
            ..lineTo(3, 9)
            ..lineTo(3, 15)
            ..lineTo(6.5, 15)
            ..lineTo(11, 19)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(16, 9.5), const Offset(21, 14.5), stroke);
        canvas.drawLine(const Offset(21, 9.5), const Offset(16, 14.5), stroke);

      case TvChapIcons.cast:
        canvas.drawPath(
          Path()
            ..moveTo(3, 8.5)
            ..lineTo(3, 6.2)
            ..arcToPoint(
              const Offset(5, 4.2),
              radius: const Radius.circular(2),
            )
            ..lineTo(19, 4.2)
            ..arcToPoint(
              const Offset(21, 6.2),
              radius: const Radius.circular(2),
            )
            ..lineTo(21, 17.8)
            ..arcToPoint(
              const Offset(19, 19.8),
              radius: const Radius.circular(2),
            )
            ..lineTo(14.5, 19.8),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 16)
            ..arcToPoint(
              const Offset(7, 20),
              radius: const Radius.circular(4),
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(3, 12.2)
            ..arcToPoint(
              const Offset(10.8, 20),
              radius: const Radius.circular(7.8),
            ),
          stroke,
        );
        canvas.drawCircle(const Offset(3.5, 19.5), 1, fill);

      case TvChapIcons.settings:
        canvas.drawCircle(const Offset(12, 12), 3.2, stroke);
        canvas.drawCircle(const Offset(12, 12), 7.4, stroke);
        for (final angleOffset in const [
          [Offset(12, 2.5), Offset(12, 4.6)],
          [Offset(12, 19.4), Offset(12, 21.5)],
          [Offset(2.5, 12), Offset(4.6, 12)],
          [Offset(19.4, 12), Offset(21.5, 12)],
          [Offset(5.3, 5.3), Offset(6.8, 6.8)],
          [Offset(17.2, 17.2), Offset(18.7, 18.7)],
          [Offset(18.7, 5.3), Offset(17.2, 6.8)],
          [Offset(6.8, 17.2), Offset(5.3, 18.7)],
        ]) {
          canvas.drawLine(angleOffset[0], angleOffset[1], stroke);
        }

      case TvChapIcons.maximize:
        canvas.drawPath(
          Path()
            ..moveTo(8.5, 4)
            ..lineTo(4, 4)
            ..lineTo(4, 8.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(15.5, 4)
            ..lineTo(20, 4)
            ..lineTo(20, 8.5),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(20, 15.5)
            ..lineTo(20, 20)
            ..lineTo(15.5, 20),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(4, 15.5)
            ..lineTo(4, 20)
            ..lineTo(8.5, 20),
          stroke,
        );

      case TvChapIcons.equalizer:
        canvas.drawLine(const Offset(6, 20), const Offset(6, 10), stroke);
        canvas.drawLine(const Offset(12, 20), const Offset(12, 4), stroke);
        canvas.drawLine(const Offset(18, 20), const Offset(18, 13), stroke);

      case TvChapIcons.clock:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(12, 7)
            ..lineTo(12, 12)
            ..lineTo(15.5, 13.8),
          stroke,
        );

      case TvChapIcons.info:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawLine(const Offset(12, 11.5), const Offset(12, 16.5), stroke);
        canvas.drawCircle(const Offset(12, 8.2), 0.9, fill);

      case TvChapIcons.infoFilled:
        canvas.drawCircle(const Offset(12, 12), 9.5, fill);
        final inner = Paint()
          ..color = const Color(0xFF101723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(12, 11.5), const Offset(12, 16.2), inner);
        canvas.drawCircle(
          const Offset(12, 8.2),
          1.0,
          Paint()..color = const Color(0xFF101723),
        );

      case TvChapIcons.signal:
        canvas.drawLine(const Offset(5, 19), const Offset(5, 16), stroke);
        canvas.drawLine(const Offset(9.5, 19), const Offset(9.5, 13), stroke);
        canvas.drawLine(const Offset(14, 19), const Offset(14, 9.5), stroke);
        canvas.drawLine(const Offset(18.5, 19), const Offset(18.5, 6), stroke);

      case TvChapIcons.hd:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 5.5, 19, 13),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        // H
        canvas.drawLine(const Offset(6.5, 9), const Offset(6.5, 15), stroke);
        canvas.drawLine(const Offset(10, 9), const Offset(10, 15), stroke);
        canvas.drawLine(const Offset(6.5, 12), const Offset(10, 12), stroke);
        // D
        canvas.drawPath(
          Path()
            ..moveTo(13.2, 9)
            ..lineTo(13.2, 15)
            ..lineTo(15.2, 15)
            ..arcToPoint(
              const Offset(15.2, 9),
              radius: const Radius.circular(3),
              clockwise: false,
            )
            ..close(),
          stroke,
        );

      case TvChapIcons.crown:
        canvas.drawPath(
          Path()
            ..moveTo(3.5, 17.5)
            ..lineTo(2.5, 7)
            ..lineTo(8, 11)
            ..lineTo(12, 5)
            ..lineTo(16, 11)
            ..lineTo(21.5, 7)
            ..lineTo(20.5, 17.5)
            ..close(),
          stroke,
        );
        canvas.drawLine(const Offset(4.5, 20.5), const Offset(19.5, 20.5), stroke);

      case TvChapIcons.creditCard:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 5, 19, 14),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(2.5, 10), const Offset(21.5, 10), stroke);
        canvas.drawLine(const Offset(6, 15), const Offset(10, 15), stroke);

      case TvChapIcons.wallet:
        canvas.drawPath(
          Path()
            ..moveTo(19, 7)
            ..lineTo(19, 5)
            ..arcToPoint(
              const Offset(17, 3),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(5, 3)
            ..arcToPoint(
              const Offset(3, 5),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(3, 19)
            ..arcToPoint(
              const Offset(5, 21),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(19, 21)
            ..arcToPoint(
              const Offset(21, 19),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(21, 9)
            ..arcToPoint(
              const Offset(19, 7),
              radius: const Radius.circular(2),
              clockwise: false,
            )
            ..lineTo(5, 7),
          stroke,
        );
        canvas.drawCircle(const Offset(17, 14), 1.3, fill);

      case TvChapIcons.calendar:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4.5, 18, 16.5),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(8, 2.5), const Offset(8, 6.5), stroke);
        canvas.drawLine(const Offset(16, 2.5), const Offset(16, 6.5), stroke);
        canvas.drawLine(const Offset(3, 9.5), const Offset(21, 9.5), stroke);

      case TvChapIcons.barChart:
        canvas.drawLine(const Offset(6, 20), const Offset(6, 14), stroke);
        canvas.drawLine(const Offset(12, 20), const Offset(12, 6), stroke);
        canvas.drawLine(const Offset(18, 20), const Offset(18, 10), stroke);

      case TvChapIcons.smartphone:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 2.5, 12, 19),
            const Radius.circular(2.2),
          ),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 18), 0.9, fill);

      case TvChapIcons.cloudOff:
        canvas.drawPath(
          Path()
            ..moveTo(20, 16.5)
            ..arcToPoint(
              const Offset(17.5, 10),
              radius: const Radius.circular(4),
              clockwise: false,
            )
            ..arcToPoint(
              const Offset(10, 6.2),
              radius: const Radius.circular(5.5),
              clockwise: false,
            ),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.8, 10.8)
            ..arcToPoint(
              const Offset(7, 19),
              radius: const Radius.circular(4.2),
              clockwise: false,
            )
            ..lineTo(17, 19),
          stroke,
        );
        canvas.drawLine(const Offset(3, 3), const Offset(21, 21), stroke);

      case TvChapIcons.radioOff:
        canvas.drawCircle(const Offset(12, 12), 8.5, stroke);

      case TvChapIcons.radioChecked:
        canvas.drawCircle(const Offset(12, 12), 8.5, stroke);
        canvas.drawCircle(const Offset(12, 12), 4.3, fill);

      case TvChapIcons.liveDot:
        canvas.drawCircle(const Offset(12, 12), 6, fill);
    }

    canvas.restore();
  }

  Path _heartPath() => Path()
    ..moveTo(19, 14)
    ..cubicTo(20.49, 12.54, 22, 10.79, 22, 8.5)
    ..cubicTo(22, 5.42, 19.58, 3, 16.5, 3)
    ..cubicTo(14.74, 3, 13.5, 3.5, 12, 5)
    ..cubicTo(10.5, 3.5, 9.26, 3, 7.5, 3)
    ..cubicTo(4.42, 3, 2, 5.42, 2, 8.5)
    ..cubicTo(2, 10.8, 3.5, 12.55, 5, 14)
    ..lineTo(12, 21)
    ..close();

  @override
  bool shouldRepaint(covariant _TvChapIconPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
