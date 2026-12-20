import 'package:flutter/material.dart';

import '../theme.dart';
import 'outfit_canvas.dart';

/// Canvas mode: drag an item from the strip onto the canvas (or tap it), then
/// drag to move, pinch to resize/rotate, tap to bring to front, long-press to remove.
class CanvasEditor extends StatefulWidget {
  const CanvasEditor({super.key, required this.items, required this.pieces, required this.onChanged});
  final List<Map<String, dynamic>> items; // her wardrobe
  final List<CanvasPiece> pieces; // owned by the parent
  final VoidCallback onChanged;

  @override
  State<CanvasEditor> createState() => _CanvasEditorState();
}

class _CanvasEditorState extends State<CanvasEditor> {
  // values at the start of a pinch
  double _startScale = 1;
  double _startRotation = 0;
  final _canvasKey = GlobalKey();
  static const _thumb = 80.0;

  int get _topZ => widget.pieces.fold(0, (m, p) => p.z > m ? p.z : m);

  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  /// Adds an item. [at] = where it was dropped (0..1); null = tapped, so spread it out.
  void _add(Map<String, dynamic> item, {Offset? at}) {
    final id = item['id'] as String;
    final existing = widget.pieces.where((p) => p.itemId == id).firstOrNull;
    if (existing != null) {
      // dragged again: just move it there
      if (at != null) {
        existing
          ..x = at.dx
          ..y = at.dy
          ..z = _topZ + 1;
        _changed();
      }
      return;
    }
    if (widget.pieces.length >= 12) return;
    final n = widget.pieces.length;
    widget.pieces.add(CanvasPiece(
      itemId: id,
      imageUrl: item['image_url'] as String?,
      x: at?.dx ?? 0.35 + (n % 3) * 0.15,
      y: at?.dy ?? 0.3 + ((n ~/ 3) % 3) * 0.2,
      z: _topZ + 1,
    ));
    _changed();
  }

  void _drop(DragTargetDetails<Map<String, dynamic>> d) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    // d.offset is the top-left of the dragged thumbnail; use its centre
    final local = box.globalToLocal(d.offset + const Offset(_thumb / 2, _thumb / 2));
    _add(d.data, at: Offset(
      (local.dx / box.size.width).clamp(0.0, 1.0),
      (local.dy / box.size.height).clamp(0.0, 1.0),
    ));
  }

  void _toFront(CanvasPiece p) {
    p.z = _topZ + 1;
    _changed();
  }

  void _remove(CanvasPiece p) {
    widget.pieces.remove(p);
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final onCanvas = {for (final p in widget.pieces) p.itemId};
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: AspectRatio(
                aspectRatio: canvasAspect,
                child: LayoutBuilder(builder: (_, box) {
                  final size = box.biggest;
                  final sorted = [...widget.pieces]..sort((a, b) => a.z.compareTo(b.z));
                  return DragTarget<Map<String, dynamic>>(
                    onAcceptWithDetails: _drop,
                    builder: (context, hovering, _) => ClipRRect(
                    key: _canvasKey,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        border: hovering.isNotEmpty ? Border.all(color: AppColors.accent, width: 2) : null,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Stack(children: [
                        if (widget.pieces.isEmpty)
                          const Center(
                            child: Text('Tap items below to place them here',
                                style: TextStyle(color: AppColors.muted)),
                          ),
                        for (final p in sorted)
                          placePiece(p, size, wrap: (child) => GestureDetector(
                                onTap: () => _toFront(p),
                                onLongPress: () => _remove(p),
                                onScaleStart: (_) {
                                  _startScale = p.scale;
                                  _startRotation = p.rotation;
                                  _toFront(p);
                                },
                                onScaleUpdate: (d) {
                                  p.x = (p.x + d.focalPointDelta.dx / size.width).clamp(0.0, 1.0);
                                  p.y = (p.y + d.focalPointDelta.dy / size.height).clamp(0.0, 1.0);
                                  p.scale = (_startScale * d.scale).clamp(0.3, 3.0);
                                  p.rotation = _startRotation + d.rotation;
                                  setState(() {});
                                },
                                onScaleEnd: (_) => widget.onChanged(),
                                child: child,
                              )),
                      ]),
                    ),
                  ),
                  );
                }),
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text('Drag to move · pinch to resize and rotate · long-press to remove',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ),
        SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            children: [
              for (final it in widget.items)
                Draggable<Map<String, dynamic>>(
                  data: it,
                  affinity: Axis.vertical, // sideways = scroll the strip, upwards = drag
                  feedback: Material(
                    color: Colors.transparent,
                    child: SizedBox(
                      width: _thumb,
                      height: _thumb,
                      child: it['image_url'] == null
                          ? const Icon(Icons.checkroom)
                          : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                    ),
                  ),
                  child: GestureDetector(
                  onTap: () => _add(it),
                  child: Opacity(
                    opacity: onCanvas.contains(it['id']) ? 0.35 : 1,
                    child: Container(
                      width: _thumb,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: it['image_url'] == null
                          ? const Icon(Icons.checkroom)
                          : Image.network(it['image_url'] as String, fit: BoxFit.contain),
                    ),
                  ),
                ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
