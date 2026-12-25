import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/game_models.dart';
import 'game_engine.dart';

/// Vibrant, clean, modern 2.5D perspective city renderer for Escape The City.
class CityPainter extends CustomPainter {
  CityPainter({
    required this.engine,
    required this.character,
  });

  final GameEngine engine;
  final CharacterDef character;

  static const _carColors = [
    Color(0xFF3FA9F5),
    Color(0xFFFF7A3D),
    Color(0xFF37D67A),
    Color(0xFF9775FA),
  ];

  // Perspective mapping helpers
  double _horizonY(Size s) => s.height * 0.34;
  double _groundY(Size s) => s.height * 0.84;

  /// Non-linear perspective depth mapping (`z=1` horizon -> `z=0` player).
  double _projScale(double z) {
    final t = (1.0 - z).clamp(-0.35, 1.45);
    return 0.14 + 0.86 * (t * t);
  }

  double _projY(Size s, double z) {
    final hy = _horizonY(s);
    final gy = _groundY(s);
    return hy + (gy - hy) * ((_projScale(z) - 0.14) / 0.86);
  }

  double _roadHalfWidth(Size s, double z) {
    return s.width * 0.48 * _projScale(z);
  }

  double _laneX(Size s, double lane, double z) {
    final half = _roadHalfWidth(s, z);
    final laneOffset = (lane - 1.0) * (2.0 / 3.0);
    return s.width * 0.5 + laneOffset * half;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    // Subtle screen shake on impact / shield break
    if (engine.shakeIntensity > 0.01) {
      final shake = engine.shakeIntensity * 11.0;
      final dx = sin(engine.worldTime * 95) * shake;
      final dy = cos(engine.worldTime * 82) * shake * 0.6;
      canvas.translate(dx, dy);
    }

    _drawSky(canvas, size);
    _drawClouds(canvas, size);
    _drawSkyline(canvas, size);
    _drawSideGroundAndRoad(canvas, size);
    _drawRoadsideProps(canvas, size);

    // Depth-sorted entities (far to near)
    _drawEntitiesSorted(canvas, size);

    // Draw player (if behind overhead gate, gate bar still draws nicely above!)
    _drawPlayer(canvas, size);

    // Overhead speed lines during Turbo boost
    if (engine.hasSpeedBoost) {
      _drawSpeedLines(canvas, size);
    }

    // Slow-motion tint vignette
    if (engine.hasSlowMotion) {
      final paint = Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [
            Colors.transparent,
            const Color(0xFF9775FA).withValues(alpha: 0.22),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, paint);
    }

    _drawParticles(canvas, size);
    _drawPopups(canvas, size);

    canvas.restore();
  }

  void _drawSky(Canvas canvas, Size size) {
    final hy = _horizonY(size);
    // Gentle sky palette cycle across distance (Sunset -> Teal Dusk -> Warm Morning)
    final cycle = (sin(engine.distance * 0.0022) + 1) * 0.5;
    final top = Color.lerp(const Color(0xFF1A2A6C), const Color(0xFF164E63), cycle)!;
    final mid = Color.lerp(const Color(0xFFB24592), const Color(0xFF38BDF8), cycle)!;
    final low = Color.lerp(const Color(0xFFFFB75E), const Color(0xFFFDE68A), cycle)!;

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, mid, low],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, hy + 20));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, hy + 20), skyPaint);

    // Sun glow
    final sunCenter = Offset(size.width * 0.5, hy * 0.80);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFF7D6).withValues(alpha: 0.95),
          const Color(0xFFFFC15E).withValues(alpha: 0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: size.width * 0.32));
    canvas.drawCircle(sunCenter, size.width * 0.32, haloPaint);
    canvas.drawCircle(
      sunCenter,
      size.width * 0.11,
      Paint()..color = const Color(0xFFFFF3C4),
    );
  }

  void _drawClouds(Canvas canvas, Size size) {
    final hy = _horizonY(size);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.24);
    for (var i = 0; i < 4; i++) {
      final drift = ((engine.worldTime * (6 + i * 2) + i * 110) % (size.width + 140)) - 70;
      final cy = hy * (0.24 + (i % 3) * 0.18);
      final w = 68.0 + (i % 2) * 32.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(drift, cy), width: w, height: 18),
          const Radius.circular(10),
        ),
        paint,
      );
      canvas.drawCircle(Offset(drift - w * 0.16, cy - 8), 14, paint);
      canvas.drawCircle(Offset(drift + w * 0.12, cy - 6), 11, paint);
    }
  }

  void _drawSkyline(Canvas canvas, Size size) {
    final hy = _horizonY(size);

    // Far skyline silhouette
    final farPaint = Paint()..color = const Color(0xFF28375A);
    final farCount = 12;
    final farW = size.width / farCount;
    for (var i = 0; i < farCount; i++) {
      final h = 38.0 + ((i * 53 + 17) % 62);
      final x = i * farW;
      canvas.drawRect(Rect.fromLTWH(x - 1, hy - h, farW + 2, h + 10), farPaint);
    }

    // Near vibrant buildings with lit windows
    final nearPaint = Paint()..color = const Color(0xFF17243D);
    final windowWarm = Paint()..color = const Color(0xFFFFD873).withValues(alpha: 0.72);
    final windowCool = Paint()..color = const Color(0xFF67E8F9).withValues(alpha: 0.45);
    final nearHeights = [66.0, 98.0, 52.0, 118.0, 74.0, 44.0, 90.0, 110.0, 58.0, 82.0];
    final nearW = size.width / nearHeights.length;
    for (var i = 0; i < nearHeights.length; i++) {
      final x = i * nearW;
      final h = nearHeights[i];
      // Leave central avenue gap subtly open toward sun
      final distFromCenter = (i - (nearHeights.length - 1) / 2).abs();
      final scaledH = distFromCenter < 1.2 ? h * 0.36 : h;
      canvas.drawRect(
        Rect.fromLTWH(x + 1, hy - scaledH, nearW - 2, scaledH + 10),
        nearPaint,
      );
      if (scaledH > 40) {
        final cols = 2;
        final rows = (scaledH / 16).floor().clamp(1, 6);
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            if ((i + r + c) % 3 == 0) continue;
            canvas.drawRect(
              Rect.fromLTWH(
                x + 6 + c * (nearW * 0.38),
                hy - scaledH + 8 + r * 14,
                5,
                7,
              ),
              (i + r) % 2 == 0 ? windowWarm : windowCool,
            );
          }
        }
      }
    }
  }

  void _drawSideGroundAndRoad(Canvas canvas, Size size) {
    final hy = _horizonY(size);
    final h = size.height;
    final w = size.width;

    // Lush modern city park / sidewalk base
    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0xFF1F5B5E), Color(0xFF10323B)],
      ).createShader(Rect.fromLTWH(0, hy, w, h - hy));
    canvas.drawRect(Rect.fromLTWH(0, hy, w, h - hy), groundPaint);

    // Sidewalk shoulder trapezoid
    final topHalf = _roadHalfWidth(size, 1.0);
    final botHalf = _roadHalfWidth(size, -0.35);
    final sidewalkPath = Path()
      ..moveTo(w * 0.5 - topHalf * 1.32, hy)
      ..lineTo(w * 0.5 + topHalf * 1.32, hy)
      ..lineTo(w * 0.5 + botHalf * 1.32, h)
      ..lineTo(w * 0.5 - botHalf * 1.32, h)
      ..close();
    canvas.drawPath(sidewalkPath, Paint()..color = const Color(0xFF334155));

    // Alternating curb stripes
    const curbSegs = 14;
    for (var i = 0; i < curbSegs; i++) {
      final z0 = ((i / curbSegs) - (engine.scrollOffset % (1 / curbSegs)))
          .clamp(0.0, 1.0);
      final z1 = (z0 + 1 / curbSegs).clamp(0.0, 1.0);
      final y0 = _projY(size, z0);
      final y1 = _projY(size, z1);
      final rh0 = _roadHalfWidth(size, z0);
      final rh1 = _roadHalfWidth(size, z1);
      final isLight = ((i + (engine.scrollOffset * curbSegs).floor()) % 2) == 0;
      final curbPaint = Paint()
        ..color = isLight ? const Color(0xFFE2E8F0) : const Color(0xFFFF7A3D);

      for (final sign in const [-1.0, 1.0]) {
        final curb = Path()
          ..moveTo(w * 0.5 + sign * rh0, y0)
          ..lineTo(w * 0.5 + sign * rh0 * 1.06, y0)
          ..lineTo(w * 0.5 + sign * rh1 * 1.06, y1)
          ..lineTo(w * 0.5 + sign * rh1, y1)
          ..close();
        canvas.drawPath(curb, curbPaint);
      }
    }

    // Main asphalt road
    final roadPath = Path()
      ..moveTo(w * 0.5 - topHalf, hy)
      ..lineTo(w * 0.5 + topHalf, hy)
      ..lineTo(w * 0.5 + botHalf, h)
      ..lineTo(w * 0.5 - botHalf, h)
      ..close();
    final roadPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0xFF283142), Color(0xFF1A202C)],
      ).createShader(Rect.fromLTWH(0, hy, w, h - hy));
    canvas.drawPath(roadPath, roadPaint);

    // Animated dashed lane dividers
    const dashCount = 10;
    final dashPhase = engine.scrollOffset * dashCount;
    final dashPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (var i = 0; i < dashCount; i++) {
      final frac = ((i - dashPhase) % dashCount + dashCount) % dashCount;
      final zStart = frac / dashCount;
      final zEnd = zStart + 0.048;
      if (zStart > 0.99 || zEnd < 0.0) continue;
      final y0 = _projY(size, zStart);
      final y1 = _projY(size, zEnd);
      final thick0 = 1.0 + _projScale(zStart) * 3.5;
      final thick1 = 1.0 + _projScale(zEnd) * 3.5;

      for (final divider in const [0.5, 1.5]) {
        final x0 = _laneX(size, divider, zStart);
        final x1 = _laneX(size, divider, zEnd);
        final p = Path()
          ..moveTo(x0 - thick0, y0)
          ..lineTo(x0 + thick0, y0)
          ..lineTo(x1 + thick1, y1)
          ..lineTo(x1 - thick1, y1)
          ..close();
        canvas.drawPath(p, dashPaint);
      }
    }
  }

  void _drawRoadsideProps(Canvas canvas, Size size) {
    const propCount = 6;
    final phase = engine.scrollOffset * 1.4;
    for (var i = 0; i < propCount; i++) {
      final raw = ((i / propCount) - phase) % 1.0;
      final z = raw < 0 ? raw + 1.0 : raw;
      if (z < 0.02 || z > 0.98) continue;

      final sc = _projScale(z);
      final y = _projY(size, z);
      final roadHalf = _roadHalfWidth(size, z);

      for (final sign in const [-1.0, 1.0]) {
        final px = size.width * 0.5 + sign * roadHalf * 1.24;
        if (i % 2 == 0) {
          // Modern streetlamp
          final poleH = 88 * sc;
          final polePaint = Paint()
            ..color = const Color(0xFF475569)
            ..strokeWidth = max(1.5, 3.8 * sc);
          canvas.drawLine(Offset(px, y), Offset(px, y - poleH), polePaint);
          canvas.drawLine(
            Offset(px, y - poleH),
            Offset(px - sign * 14 * sc, y - poleH),
            polePaint,
          );
          final lampCenter = Offset(px - sign * 14 * sc, y - poleH + 3 * sc);
          canvas.drawCircle(
            lampCenter,
            9 * sc,
            Paint()..color = const Color(0xFFFFE58F).withValues(alpha: 0.25),
          );
          canvas.drawCircle(
            lampCenter,
            3.5 * sc,
            Paint()..color = const Color(0xFFFFF3BF),
          );
        } else {
          // Stylized vibrant city tree
          final trunkH = 26 * sc;
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(px, y - trunkH * 0.5),
              width: max(2, 7 * sc),
              height: trunkH,
            ),
            Paint()..color = const Color(0xFF6B4423),
          );
          canvas.drawCircle(
            Offset(px, y - trunkH - 12 * sc),
            18 * sc,
            Paint()..color = const Color(0xFF14B8A6),
          );
          canvas.drawCircle(
            Offset(px - 6 * sc, y - trunkH - 18 * sc),
            10 * sc,
            Paint()..color = const Color(0xFF34D399),
          );
        }
      }
    }
  }

  void _drawEntitiesSorted(Canvas canvas, Size size) {
    final items = <_RenderItem>[];
    for (final obs in engine.obstacles) {
      if (obs.z >= -0.25 && obs.z <= 1.08) {
        items.add(_RenderItem(z: obs.z, kind: 0, ref: obs));
      }
    }
    for (final coin in engine.coinEntities) {
      if (!coin.collected && coin.z >= -0.15 && coin.z <= 1.05) {
        items.add(_RenderItem(z: coin.z, kind: 1, ref: coin));
      }
    }
    for (final pu in engine.powerUps) {
      if (!pu.collected && pu.z >= -0.15 && pu.z <= 1.05) {
        items.add(_RenderItem(z: pu.z, kind: 2, ref: pu));
      }
    }

    items.sort((a, b) => b.z.compareTo(a.z));

    for (final item in items) {
      switch (item.kind) {
        case 0:
          _drawObstacle(canvas, size, item.ref as ObstacleEntity);
        case 1:
          _drawCoin(canvas, size, item.ref as CoinEntity);
        case 2:
          _drawPowerUp(canvas, size, item.ref as PowerUpEntity);
      }
    }
  }

  void _drawObstacle(Canvas canvas, Size size, ObstacleEntity obs) {
    final sc = _projScale(obs.z);
    final cx = _laneX(size, obs.lane.toDouble(), obs.z);
    final gy = _projY(size, obs.z);
    final laneW = _roadHalfWidth(size, obs.z) * (2.0 / 3.0);

    // Soft grounded shadow
    if (obs.type != ObstacleType.brokenRoad) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, gy + 2 * sc),
          width: laneW * 0.82,
          height: max(4, 15 * sc),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.36),
      );
    }

    switch (obs.type) {
      case ObstacleType.barrier:
      case ObstacleType.construction:
        final w = laneW * 0.78;
        final h = 42 * sc;
        final rect = Rect.fromLTWH(cx - w / 2, gy - h, w, h * 0.62);
        // Legs
        final legPaint = Paint()..color = const Color(0xFF475569);
        canvas.drawRect(Rect.fromLTWH(cx - w * 0.38, gy - h * 0.42, 6 * sc, h * 0.42), legPaint);
        canvas.drawRect(Rect.fromLTWH(cx + w * 0.38 - 6 * sc, gy - h * 0.42, 6 * sc, h * 0.42), legPaint);
        // Main warning board
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(4 * sc)),
          Paint()..color = obs.type == ObstacleType.barrier ? const Color(0xFFFF7A3D) : const Color(0xFFFFD43B),
        );
        // Stripes
        final stripeColor = obs.type == ObstacleType.barrier ? Colors.white : const Color(0xFF1E293B);
        for (var i = 0; i < 3; i++) {
          final sx = rect.left + rect.width * (0.12 + i * 0.30);
          final sp = Path()
            ..moveTo(sx, rect.top)
            ..lineTo(sx + rect.width * 0.14, rect.top)
            ..lineTo(sx + rect.width * 0.04, rect.bottom)
            ..lineTo(sx - rect.width * 0.08, rect.bottom)
            ..close();
          canvas.save();
          canvas.clipRect(rect);
          canvas.drawPath(sp, Paint()..color = stripeColor);
          canvas.restore();
        }
        // Small warning beacon on construction barrier
        if (obs.type == ObstacleType.construction) {
          final pulse = (sin(engine.worldTime * 10) + 1) * 0.5;
          canvas.drawCircle(
            Offset(cx, rect.top - 5 * sc),
            6 * sc,
            Paint()..color = Color.lerp(const Color(0xFFFF7A3D), const Color(0xFFFFF3BF), pulse)!,
          );
        }

      case ObstacleType.brokenRoad:
        final w = laneW * 0.86;
        final h = 24 * sc;
        final crackRect = Rect.fromCenter(center: Offset(cx, gy - 2 * sc), width: w, height: h);
        canvas.drawOval(crackRect, Paint()..color = const Color(0xFF090D14));
        canvas.drawOval(
          crackRect.inflate(-3 * sc),
          Paint()..color = const Color(0xFF1C1917),
        );
        canvas.drawOval(
          crackRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = max(1, 2.2 * sc)
            ..color = const Color(0xFFFFA94D).withValues(alpha: 0.75),
        );

      case ObstacleType.overheadGate:
        final w = laneW * 0.90;
        final gateTop = gy - 102 * sc;
        final barH = 38 * sc;
        final pillarW = max(3.0, 9.0 * sc);
        final pillarPaint = Paint()..color = const Color(0xFF334155);
        canvas.drawRect(Rect.fromLTWH(cx - w / 2, gateTop, pillarW, 102 * sc), pillarPaint);
        canvas.drawRect(Rect.fromLTWH(cx + w / 2 - pillarW, gateTop, pillarW, 102 * sc), pillarPaint);
        final barRect = Rect.fromLTWH(cx - w / 2 - 2 * sc, gateTop, w + 4 * sc, barH);
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect, Radius.circular(5 * sc)),
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect.deflate(3 * sc), Radius.circular(3 * sc)),
          Paint()..color = const Color(0xFFFFD43B),
        );
        // Downward chevron hint ("SLIDE!")
        final arrowPaint = Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.5, 3.0 * sc)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final arrow = Path()
          ..moveTo(cx - 10 * sc, gateTop + barH * 0.36)
          ..lineTo(cx, gateTop + barH * 0.66)
          ..lineTo(cx + 10 * sc, gateTop + barH * 0.36);
        canvas.drawPath(arrow, arrowPaint);

      case ObstacleType.roadblock:
        final w = laneW * 0.86;
        final h = 68 * sc;
        final rect = Rect.fromLTWH(cx - w / 2, gy - h, w, h);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(8 * sc)),
          Paint()..color = const Color(0xFF64748B),
        );
        canvas.drawRect(
          Rect.fromLTWH(cx - w / 2, gy - h * 0.56, w, h * 0.18),
          Paint()..color = const Color(0xFFFF4D6D),
        );
        canvas.drawRect(
          Rect.fromLTWH(cx - w / 2, gy - h * 0.38, w, h * 0.10),
          Paint()..color = Colors.white,
        );

      case ObstacleType.car:
      case ObstacleType.police:
        final isPolice = obs.type == ObstacleType.police;
        final bodyColor = isPolice
            ? const Color(0xFF0F172A)
            : _carColors[obs.colorVariant % _carColors.length];
        final w = laneW * 0.82;
        final bodyH = 44 * sc;
        final roofH = 30 * sc;
        final bodyRect = Rect.fromLTWH(cx - w / 2, gy - bodyH - 6 * sc, w, bodyH);

        // Tires
        final tirePaint = Paint()..color = const Color(0xFF090D14);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - w * 0.48, gy - 16 * sc, 13 * sc, 16 * sc),
            Radius.circular(3 * sc),
          ),
          tirePaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx + w * 0.48 - 13 * sc, gy - 16 * sc, 13 * sc, 16 * sc),
            Radius.circular(3 * sc),
          ),
          tirePaint,
        );

        // Lower body
        canvas.drawRRect(
          RRect.fromRectAndRadius(bodyRect, Radius.circular(10 * sc)),
          Paint()..color = bodyColor,
        );

        // Roof & windshield
        final roofPath = Path()
          ..moveTo(cx - w * 0.40, bodyRect.top + 3 * sc)
          ..lineTo(cx - w * 0.28, bodyRect.top - roofH)
          ..lineTo(cx + w * 0.28, bodyRect.top - roofH)
          ..lineTo(cx + w * 0.40, bodyRect.top + 3 * sc)
          ..close();
        canvas.drawPath(
          roofPath,
          Paint()..color = isPolice ? Colors.white : bodyColor.withValues(alpha: 0.92),
        );
        final glassPath = Path()
          ..moveTo(cx - w * 0.34, bodyRect.top)
          ..lineTo(cx - w * 0.24, bodyRect.top - roofH + 5 * sc)
          ..lineTo(cx + w * 0.24, bodyRect.top - roofH + 5 * sc)
          ..lineTo(cx + w * 0.34, bodyRect.top)
          ..close();
        canvas.drawPath(glassPath, Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.85));

        // Headlights
        final lightPaint = Paint()..color = const Color(0xFFFFF3BF);
        canvas.drawCircle(Offset(cx - w * 0.31, bodyRect.bottom - 14 * sc), 5.5 * sc, lightPaint);
        canvas.drawCircle(Offset(cx + w * 0.31, bodyRect.bottom - 14 * sc), 5.5 * sc, lightPaint);

        // Front grille
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, bodyRect.bottom - 13 * sc), width: w * 0.32, height: 10 * sc),
            Radius.circular(2 * sc),
          ),
          Paint()..color = const Color(0xFF0F172A),
        );

        // Flashing police siren bar
        if (isPolice) {
          final redOn = ((engine.worldTime * 9).floor() % 2) == 0;
          final barY = bodyRect.top - roofH - 4 * sc;
          canvas.drawCircle(
            Offset(cx - w * 0.14, barY),
            (redOn ? 11 : 5) * sc,
            Paint()..color = const Color(0xFFFF4D6D).withValues(alpha: redOn ? 0.55 : 0.35),
          );
          canvas.drawCircle(
            Offset(cx + w * 0.14, barY),
            (!redOn ? 11 : 5) * sc,
            Paint()..color = const Color(0xFF3FA9F5).withValues(alpha: !redOn ? 0.55 : 0.35),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx - w * 0.12, barY), width: w * 0.2, height: 6 * sc),
              Radius.circular(2 * sc),
            ),
            Paint()..color = redOn ? const Color(0xFFFF4D6D) : const Color(0xFF7F1D1D),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx + w * 0.12, barY), width: w * 0.2, height: 6 * sc),
              Radius.circular(2 * sc),
            ),
            Paint()..color = !redOn ? const Color(0xFF38BDF8) : const Color(0xFF1E3A8A),
          );
        }
    }
  }

  void _drawCoin(Canvas canvas, Size size, CoinEntity coin) {
    final sc = _projScale(coin.z);
    final cx = _laneX(size, coin.lane, coin.z);
    final gy = _projY(size, coin.z);
    final hover = sin(engine.worldTime * 6 + coin.z * 8) * 5 * sc;
    final cy = gy - (24 + coin.y * 120) * sc + hover;
    final spin = cos(engine.worldTime * 6 + coin.z * 6).abs().clamp(0.28, 1.0);
    final r = max(3.0, 14.0 * sc);

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, gy), width: r * 1.4, height: r * 0.45),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );

    // Soft glow
    canvas.drawCircle(
      Offset(cx, cy),
      r * 1.45,
      Paint()..color = const Color(0xFFFFD43B).withValues(alpha: 0.22),
    );

    // Coin body
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: r * 2 * spin, height: r * 2),
      Paint()..color = const Color(0xFFFFD43B),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: r * 1.3 * spin,
        height: r * 1.3,
      ),
      Paint()..color = const Color(0xFFFFA94D),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - r * 0.2 * spin, cy - r * 0.25),
        width: r * 0.55 * spin,
        height: r * 0.55,
      ),
      Paint()..color = const Color(0xFFFFF9DB).withValues(alpha: 0.8),
    );
  }

  void _drawPowerUp(Canvas canvas, Size size, PowerUpEntity pu) {
    final sc = _projScale(pu.z);
    final cx = _laneX(size, pu.lane.toDouble(), pu.z);
    final gy = _projY(size, pu.z);
    final hover = sin(engine.worldTime * 5 + pu.z * 5) * 7 * sc;
    final cy = gy - 32 * sc + hover;
    final r = max(6.0, 21.0 * sc);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, gy), width: r * 1.5, height: r * 0.5),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    // Outer halo ring
    canvas.drawCircle(
      Offset(cx, cy),
      r * (1.28 + sin(engine.worldTime * 7) * 0.08),
      Paint()
        ..color = pu.type.color.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = pu.type.color,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.2, 2.5 * sc),
    );

    // Crisp symbol inside orb
    final sym = switch (pu.type) {
      PowerUpType.magnet => 'U',
      PowerUpType.shield => '◆',
      PowerUpType.speedBoost => '»',
      PowerUpType.doubleCoins => '2×',
      PowerUpType.slowMotion => '◔',
    };
    final tp = TextPainter(
      text: TextSpan(
        text: sym,
        style: TextStyle(
          color: const Color(0xFF0F172A),
          fontSize: max(8, 16 * sc),
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
  }

  void _drawPlayer(Canvas canvas, Size size) {
    final cx = _laneX(size, engine.playerLane, 0.0);
    final gy = _groundY(size);
    final jumpLift = engine.playerY * size.height * 0.25;
    final feetY = gy - jumpLift;
    final shadowScale = (1.0 - engine.playerY * 0.9).clamp(0.45, 1.0);

    // Grounded shadow stays on the road
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, gy + 4),
        width: 58 * shadowScale,
        height: 16 * shadowScale,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.42 * shadowScale),
    );

    // Magnet pulse rings
    if (engine.hasMagnet) {
      final pulse = (engine.worldTime * 2.2) % 1.0;
      canvas.drawCircle(
        Offset(cx, feetY - 46),
        28 + pulse * 58,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1 - pulse)
          ..color = const Color(0xFF14D4C4).withValues(alpha: 0.7 * (1 - pulse)),
      );
    }

    // Blink briefly during post-shield invulnerability
    if (engine.invulnerableTimer > 0 &&
        ((engine.worldTime * 18).floor() % 2 == 0)) {
      return;
    }

    drawRunnerFigure(
      canvas: canvas,
      center: Offset(cx, feetY),
      scale: 1.0,
      character: character,
      animPhase: engine.runAnimPhase,
      isJumping: engine.isJumping,
      isSliding: engine.isSliding,
      isCrashed: engine.phase == GamePhase.gameOver,
      laneLean: (engine.targetLane - engine.playerLane) * 0.26,
    );

    // Shield bubble
    if (engine.hasShield) {
      final r = 52 + sin(engine.worldTime * 8) * 3;
      final center = Offset(cx, feetY - (engine.isSliding ? 24 : 46));
      canvas.drawCircle(
        center,
        r,
        Paint()..color = const Color(0xFF37D67A).withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = const Color(0xFF37D67A).withValues(alpha: 0.85),
      );
    }
  }

  void _drawSpeedLines(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final x = size.width * 0.5 + side * (size.width * (0.28 + (i % 5) * 0.055));
      final yStart = ((engine.worldTime * 950 + i * 110) % (size.height + 120)) - 80;
      canvas.drawLine(Offset(x, yStart), Offset(x + side * 8, yStart + 64), p);
    }
  }

  void _drawParticles(Canvas canvas, Size size) {
    for (final pt in engine.particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x * size.width, pt.y * size.height),
        pt.size * alpha,
        Paint()..color = pt.color.withValues(alpha: alpha),
      );
    }
  }

  void _drawPopups(Canvas canvas, Size size) {
    for (final pop in engine.popups) {
      final alpha = (pop.life / pop.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            color: pop.color.withValues(alpha: alpha),
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: alpha * 0.8),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(pop.x * size.width - tp.width / 2, pop.y * size.height),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CityPainter oldDelegate) => true;
}

/// Shared articulated runner character renderer (used both in-game and in
/// the Character Selection preview cards).
void drawRunnerFigure({
  required Canvas canvas,
  required Offset center,
  required double scale,
  required CharacterDef character,
  required double animPhase,
  required bool isJumping,
  required bool isSliding,
  required bool isCrashed,
  double laneLean = 0,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  canvas.rotate(laneLean + (isCrashed ? -0.45 : 0));

  if (isSliding) {
    // Low dynamic slide pose
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, -26, 46, 20),
        const Radius.circular(10),
      ),
      Paint()..color = character.pantsColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-28, -38, 36, 24),
        const Radius.circular(11),
      ),
      Paint()..color = character.jacketColor,
    );
    canvas.drawCircle(
      const Offset(-16, -42),
      13,
      Paint()..color = character.skinColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, -24, 16, 12),
        const Radius.circular(6),
      ),
      Paint()..color = character.shoeColor,
    );
    _drawAccessory(canvas, const Offset(-16, -42), character);
    canvas.restore();
    return;
  }

  final swing = isJumping ? 0.55 : sin(animPhase);
  final bob = isJumping ? -4.0 : cos(animPhase * 2).abs() * 3.5;
  canvas.translate(0, bob);

  // Back leg
  final legPaint = Paint()
    ..color = character.pantsColor
    ..strokeWidth = 13
    ..strokeCap = StrokeCap.round;
  final shoePaint = Paint()..color = character.shoeColor;

  final backFoot = Offset(-10 - swing * 6, -6 + swing * 12);
  final frontFoot = Offset(10 + swing * 6, -6 - swing * 12);
  canvas.drawLine(const Offset(-9, -36), backFoot, legPaint);
  canvas.drawOval(Rect.fromCenter(center: backFoot + const Offset(0, 3), width: 17, height: 10), shoePaint);

  // Front leg
  canvas.drawLine(const Offset(9, -36), frontFoot, legPaint);
  canvas.drawOval(Rect.fromCenter(center: frontFoot + const Offset(0, 3), width: 17, height: 10), shoePaint);

  // Arms swinging behind/front
  final armPaint = Paint()
    ..color = character.jacketColor
    ..strokeWidth = 10
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(
    const Offset(-18, -62),
    Offset(-24 + swing * 4, -42 - swing * 10),
    armPaint,
  );
  canvas.drawLine(
    const Offset(18, -62),
    Offset(24 - swing * 4, -42 + swing * 10),
    armPaint,
  );

  // Torso jacket (back view running forward into city)
  final torsoRect = RRect.fromRectAndRadius(
    const Rect.fromLTWH(-19, -71, 38, 39),
    const Radius.circular(12),
  );
  canvas.drawRRect(torsoRect, Paint()..color = character.jacketColor);

  // Accent racing stripe on backpack/jacket
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, -67, 22, 26),
      const Radius.circular(7),
    ),
    Paint()..color = character.pantsColor,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7, -61, 14, 5),
      const Radius.circular(2.5),
    ),
    Paint()..color = character.accentColor,
  );

  // Head
  const headCenter = Offset(0, -84);
  canvas.drawCircle(headCenter, 14.5, Paint()..color = character.skinColor);

  _drawAccessory(canvas, headCenter, character);

  canvas.restore();
}

void _drawAccessory(Canvas canvas, Offset head, CharacterDef character) {
  switch (character.accessory) {
    case CharacterAccessory.cap:
      canvas.drawArc(
        Rect.fromCircle(center: head, radius: 15.2),
        pi,
        pi,
        true,
        Paint()..color = character.accentColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: head + const Offset(0, 1), width: 32, height: 5),
          const Radius.circular(2.5),
        ),
        Paint()..color = character.pantsColor,
      );
    case CharacterAccessory.headphones:
      canvas.drawArc(
        Rect.fromCircle(center: head, radius: 16.5),
        pi,
        pi,
        false,
        Paint()
          ..color = character.accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5,
      );
      canvas.drawCircle(head + const Offset(-15, 1), 6, Paint()..color = character.accentColor);
      canvas.drawCircle(head + const Offset(15, 1), 6, Paint()..color = character.accentColor);
    case CharacterAccessory.visor:
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: head + const Offset(0, -4), width: 30, height: 8),
          const Radius.circular(4),
        ),
        Paint()..color = character.accentColor,
      );
    case CharacterAccessory.bandana:
      canvas.drawRect(
        Rect.fromCenter(center: head + const Offset(0, -5), width: 29, height: 7),
        Paint()..color = character.accentColor,
      );
      final tail = Path()
        ..moveTo(head.dx + 12, head.dy - 5)
        ..lineTo(head.dx + 22, head.dy + 4)
        ..lineTo(head.dx + 15, head.dy + 6)
        ..close();
      canvas.drawPath(tail, Paint()..color = character.accentColor);
    case CharacterAccessory.crown:
      final crown = Path()
        ..moveTo(head.dx - 13, head.dy - 10)
        ..lineTo(head.dx - 14, head.dy - 24)
        ..lineTo(head.dx - 5, head.dy - 16)
        ..lineTo(head.dx, head.dy - 27)
        ..lineTo(head.dx + 5, head.dy - 16)
        ..lineTo(head.dx + 14, head.dy - 24)
        ..lineTo(head.dx + 13, head.dy - 10)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD43B));
  }
}

class _RenderItem {
  const _RenderItem({required this.z, required this.kind, required this.ref});
  final double z;
  final int kind;
  final Object ref;
}

class CharacterPreviewPainter extends CustomPainter {
  CharacterPreviewPainter({
    required this.character,
    required this.animPhase,
    this.scale = 1.0,
  });

  final CharacterDef character;
  final double animPhase;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.88);
    canvas.drawOval(
      Rect.fromCenter(center: center + const Offset(0, 2), width: 46 * scale, height: 12 * scale),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    drawRunnerFigure(
      canvas: canvas,
      center: center,
      scale: scale,
      character: character,
      animPhase: animPhase,
      isJumping: false,
      isSliding: false,
      isCrashed: false,
    );
  }

  @override
  bool shouldRepaint(covariant CharacterPreviewPainter oldDelegate) =>
      oldDelegate.animPhase != animPhase || oldDelegate.character.id != character.id;
}
