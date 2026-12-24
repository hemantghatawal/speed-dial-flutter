import 'package:flutter/material.dart';

/// A stationary hold opens the actions sheet on release. Once the finger
/// moves, the gesture belongs only to reordering, even if the drop is cancelled.
class DraggableContact extends StatefulWidget {
  const DraggableContact({
    super.key,
    required this.id,
    required this.onMove,
    required this.onOptions,
    required this.child,
  });

  final String id;
  final void Function(String from, String to) onMove;
  final VoidCallback onOptions;
  final Widget child;

  @override
  State<DraggableContact> createState() => _DraggableContactState();
}

class _DraggableContactState extends State<DraggableContact>
    with AutomaticKeepAliveClientMixin {
  EdgeDraggingAutoScroller? _scroller;
  Offset _distance = Offset.zero;
  bool _moved = false;

  @override
  bool get wantKeepAlive => _scroller != null;

  void _start() {
    _moved = false;
    _distance = Offset.zero;
    _scroller = EdgeDraggingAutoScroller(
      Scrollable.of(context),
      velocityScalar: 14,
    );
    updateKeepAlive();
  }

  void _update(DragUpdateDetails details) {
    _distance += details.delta;
    if (_distance.distance > 8) _moved = true;
    if (_moved) {
      _scroller?.startAutoScrollIfNecessary(
        Rect.fromCenter(center: details.globalPosition, width: 2, height: 96),
      );
    }
  }

  void _end(DraggableDetails details) {
    _scroller?.stopAutoScroll();
    _scroller = null;
    updateKeepAlive();
    if (!_moved && !details.wasAccepted) widget.onOptions();
  }

  @override
  void dispose() {
    _scroller?.stopAutoScroll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != widget.id,
      onAcceptWithDetails: (details) => widget.onMove(details.data, widget.id),
      builder: (context, incoming, _) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest.shortestSide.clamp(64.0, 112.0);
          return LongPressDraggable<String>(
            data: widget.id,
            maxSimultaneousDrags: 1,
            hapticFeedbackOnStart: false,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            onDragStarted: _start,
            onDragUpdate: _update,
            onDragEnd: _end,
            feedback: FractionalTranslation(
              translation: const Offset(-0.5, -0.85),
              child: Material(
                elevation: 10,
                borderRadius: BorderRadius.circular(18),
                child: SizedBox.square(dimension: size, child: widget.child),
              ),
            ),
            childWhenDragging: Opacity(opacity: 0.22, child: widget.child),
            child: incoming.isEmpty
                ? widget.child
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: widget.child,
                    ),
                  ),
          );
        },
      ),
    );
  }
}
