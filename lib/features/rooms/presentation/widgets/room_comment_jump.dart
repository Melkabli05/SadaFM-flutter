import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

/// A local jump inside the current, bounded room snapshot. No history fetch.
class RoomCommentJump {
  RoomCommentJump(this.onChanged);

  final VoidCallback onChanged;
  final _keys = <String, GlobalKey>{};
  Timer? _resetHighlight;
  int _operation = 0;
  bool _preparing = false;
  int _snapshotSize = 0;
  String? highlighted;

  Key anchor(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  void retain(Iterable<String> ids) {
    final current = ids.toSet();
    _snapshotSize = current.length;
    _keys.removeWhere((id, _) => !current.contains(id));
  }

  // Variable-height comments have no reliable pixel index. Mount the bounded
  // snapshot for one jump, then return to the normal lazy viewport.
  ScrollCacheExtent? get scrollCacheExtent =>
      _preparing ? ScrollCacheExtent.pixels(2048.0 * _snapshotSize) : null;

  Future<void> reveal(
    BuildContext context,
    ScrollController scroll,
    String id, {
    VoidCallback? openFeed,
  }) async {
    final operation = ++_operation;
    final target = _keys.putIfAbsent(id, GlobalKey.new);
    final duration = SadaMotion.duration(context, SadaMotion.standard);
    if (target.currentContext == null || openFeed != null) {
      _preparing = true;
      openFeed?.call();
      onChanged();
      await WidgetsBinding.instance.endOfFrame;
    }
    if (operation != _operation || !context.mounted) return;
    final destination = target.currentContext;
    final render = destination?.findRenderObject();
    if (destination == null || render == null || !render.attached) {
      _preparing = false;
      onChanged();
      return;
    }

    _resetHighlight?.cancel();
    highlighted = id;
    onChanged();
    if (scroll.hasClients) {
      await scroll.position.ensureVisible(
        render,
        alignment: .24,
        duration: duration,
        curve: SadaMotion.spatialCurve,
      );
    } else {
      await Scrollable.ensureVisible(
        destination,
        alignment: .24,
        duration: duration,
        curve: SadaMotion.spatialCurve,
      );
    }
    if (operation != _operation || !context.mounted) return;
    _preparing = false;
    onChanged();
    _resetHighlight = Timer(const Duration(milliseconds: 1400), () {
      highlighted = null;
      onChanged();
    });
  }

  void dispose() {
    _operation++;
    _resetHighlight?.cancel();
    _keys.clear();
    _preparing = false;
    highlighted = null;
  }
}
