import 'package:flutter/material.dart';

import '../theme.dart';

/// One item on the canvas. x, y = centre as 0..1 of the canvas size.
class CanvasPiece {
  CanvasPiece({
    required this.itemId,
    required this.imageUrl,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.z = 0,
  });

  final String itemId;
  final String? imageUrl;
  double x;
  double y;
  double scale;
  double rotation; // radians
  int z;

  Map<String, dynamic> toJson() =>
      {'item_id': itemId, 'x': x, 'y': y, 'scale': scale, 'rotation': rotation, 'z': z};

  /// From the API's outfit: its "canvas" list + "items" (for the image URLs).
  static List<CanvasPiece> fromOutfit(Map<String, dynamic> outfit) {
    final urls = {
      for (final it in (outfit['items'] as List? ?? []))
        (it as Map)['id'] as String: it['image_url'] as String?,
    };
    return [
      for (final p in (outfit['canvas'] as List? ?? []))
        if (urls.containsKey((p as Map)['item_id']))
          CanvasPiece(
            itemId: p['item_id'] as String,
            imageUrl: urls[p['item_id']],
            x: (p['x'] as num).toDouble(),
            y: (p['y'] as num).toDouble(),
            scale: (p['scale'] as num? ?? 1).toDouble(),
            rotation: (p['rotation'] as num? ?? 0).toDouble(),
            z: p['z'] as int? ?? 0,
          ),
    ];
  }
}

/// Canvas proportions (width : height).
const canvasAspect = 3 / 4;

/// An item's base width as a share of the canvas width (before its own scale).
const pieceBaseWidth = 0.42;

/// Shows a saved canvas layout. Read-only; scales to any size.
class OutfitCanvasView extends StatelessWidget {
  const OutfitCanvasView({super.key, required this.pieces, this.background = AppColors.card});
  final List<CanvasPiece> pieces;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: canvasAspect,
      child: LayoutBuilder(builder: (_, box) {
        final sorted = [...pieces]..sort((a, b) => a.z.compareTo(b.z));
        return ClipRect(
          child: Container(
            color: background,
            child: Stack(children: [for (final p in sorted) placePiece(p, box.biggest)]),
          ),
        );
      }),
    );
  }
}

/// Positions one piece inside a canvas of [size].
Widget placePiece(CanvasPiece p, Size size, {Widget Function(Widget child)? wrap}) {
  final w = size.width * pieceBaseWidth * p.scale;
  Widget image = p.imageUrl == null
      ? const Icon(Icons.checkroom, color: AppColors.muted)
      : Image.network(p.imageUrl!, fit: BoxFit.contain);
  image = Transform.rotate(angle: p.rotation, child: SizedBox(width: w, height: w, child: image));
  return Positioned(
    left: p.x * size.width - w / 2,
    top: p.y * size.height - w / 2,
    child: wrap == null ? image : wrap(image),
  );
}
