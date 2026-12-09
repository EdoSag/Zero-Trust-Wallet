import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/scan_image.dart';
import '../l10n/l10n.dart';

/// The shape of the frame the photo is cropped to.
enum CropShape {
  /// A bank, ID or membership card (ISO 7810 ID-1, 85.6 x 54 mm).
  card(1.586),

  /// A passport page or an A4 sheet, upright.
  page(0.707),

  /// The whole photo, not cropped.
  whole(0);

  const CropShape(this.aspect);

  /// Width over height; 0 for [whole].
  final double aspect;
}

/// Where the frame sits in a [viewport]: centred, as large as fits with a
/// margin, in the shape's proportions.
Rect cropFrame(Size viewport, double aspect, {double margin = 24}) {
  final maxW = math.max(1.0, viewport.width - 2 * margin);
  final maxH = math.max(1.0, viewport.height - 2 * margin);
  var w = maxW;
  var h = w / aspect;
  if (h > maxH) {
    h = maxH;
    w = h * aspect;
  }
  return Rect.fromCenter(
    center: viewport.center(Offset.zero),
    width: w,
    height: h,
  );
}

/// The pixels of the photo under [frame]. The photo is drawn to fit inside
/// [viewport] (centred, whole), then moved and zoomed by [transform] (the
/// [InteractiveViewer]'s). Clipped to the photo; the whole photo when the
/// frame is off it altogether.
CropPixels cropPixelsFor({
  required Size imageSize,
  required Size viewport,
  required Rect frame,
  required Matrix4 transform,
}) {
  final inverse = Matrix4.inverted(transform);
  final a = MatrixUtils.transformPoint(inverse, frame.topLeft);
  final b = MatrixUtils.transformPoint(inverse, frame.bottomRight);
  final scale = math.min(
    viewport.width / imageSize.width,
    viewport.height / imageSize.height,
  );
  final origin = Offset(
    (viewport.width - imageSize.width * scale) / 2,
    (viewport.height - imageSize.height * scale) / 2,
  );
  Offset toPixels(Offset p) => (p - origin) / scale;
  final r = Rect.fromPoints(
    toPixels(a),
    toPixels(b),
  ).intersect(Offset.zero & imageSize);
  if (r.width < 1 || r.height < 1) {
    return CropPixels(0, 0, imageSize.width.round(), imageSize.height.round());
  }
  return CropPixels(
    r.left.round(),
    r.top.round(),
    r.width.round(),
    r.height.round(),
  );
}

/// Crops a photo of a card or a page: the photo moves and zooms behind a
/// fixed frame. Pops the cropped [ScanImage], or null when cancelled.
class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.image, required this.shape});

  final ScanImage image;
  final CropShape shape;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  late ScanImage _image = widget.image;
  late CropShape _shape = widget.shape;
  final _transform = TransformationController();
  Size _viewport = Size.zero;
  bool _busy = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _rotate() async {
    setState(() => _busy = true);
    final turned = await _image.rotate();
    if (!mounted) return;
    setState(() {
      _image = turned;
      _transform.value = Matrix4.identity();
      _busy = false;
    });
  }

  Future<void> _done() async {
    if (_shape == CropShape.whole) {
      Navigator.of(context).pop(_image);
      return;
    }
    setState(() => _busy = true);
    final rect = cropPixelsFor(
      imageSize: Size(_image.width.toDouble(), _image.height.toDouble()),
      viewport: _viewport,
      frame: cropFrame(_viewport, _shape.aspect),
      transform: _transform.value,
    );
    final cropped = await _image.crop(rect);
    if (mounted) Navigator.of(context).pop(cropped);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Theme(
      data: ThemeData.dark(useMaterial3: true),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(l.cropTitle),
          actions: [
            IconButton(
              key: const Key('crop-rotate'),
              tooltip: l.rotate,
              icon: const Icon(Icons.rotate_right),
              onPressed: _busy ? null : _rotate,
            ),
            TextButton(
              key: const Key('crop-done'),
              onPressed: _busy ? null : _done,
              child: Text(l.done),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  _viewport = box.biggest;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      InteractiveViewer(
                        transformationController: _transform,
                        minScale: 0.5,
                        maxScale: 8,
                        boundaryMargin: const EdgeInsets.all(double.infinity),
                        child: SizedBox.fromSize(
                          size: box.biggest,
                          child: Image.memory(
                            _image.bytes,
                            key: ValueKey(_image),
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                        ),
                      ),
                      if (_shape != CropShape.whole)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _FramePainter(
                              cropFrame(box.biggest, _shape.aspect),
                            ),
                          ),
                        ),
                      if (_busy)
                        const Center(child: CircularProgressIndicator()),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                l.cropHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SegmentedButton<CropShape>(
                  key: const Key('crop-shape'),
                  segments: [
                    ButtonSegment(
                      value: CropShape.card,
                      icon: const Icon(Icons.credit_card),
                      label: Text(l.cropCard),
                    ),
                    ButtonSegment(
                      value: CropShape.page,
                      icon: const Icon(Icons.description_outlined),
                      label: Text(l.cropPage),
                    ),
                    ButtonSegment(
                      value: CropShape.whole,
                      icon: const Icon(Icons.crop_free),
                      label: Text(l.cropWhole),
                    ),
                  ],
                  selected: {_shape},
                  onSelectionChanged: (s) => setState(() => _shape = s.first),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Darkens everything outside the frame and outlines it.
class _FramePainter extends CustomPainter {
  _FramePainter(this.frame);
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final rounded = RRect.fromRectAndRadius(frame, const Radius.circular(12));
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(rounded);
    canvas.drawPath(outside, Paint()..color = const Color(0x99000000));
    canvas.drawRRect(
      rounded,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}
