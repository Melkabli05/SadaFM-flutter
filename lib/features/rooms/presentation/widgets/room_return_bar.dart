import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A compact way back to the current room, separate from audio and leave controls.
class RoomReturnBar extends StatelessWidget {
  const RoomReturnBar({
    required this.title,
    required this.icon,
    required this.status,
    required this.onReturn,
    this.hostAction,
    this.actions = const [],
    this.compact = false,
    this.includeBottomInset = true,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget status;
  final VoidCallback onReturn;
  final Widget? hostAction;
  final List<Widget> actions;
  final bool compact, includeBottomInset;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: includeBottomInset,
    minimum: const EdgeInsets.fromLTRB(Space.sm, Space.xs, Space.sm, Space.xs),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SadaBreakpoints.contentMaxWidth,
        ),
        child: Material(
          color: context.colors.surfaceContainer,
          shape: SadaShapes.surface,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: Space.xs),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final dense =
                    compact ||
                    bounds.maxWidth < 352 ||
                    SadaLayout.stacksForLargeText(context, at: 14);
                return Row(
                  children: [
                    if (!dense && hostAction != null)
                      SizedBox.square(
                        dimension: Space.xxxxl,
                        child: hostAction,
                      ),
                    Expanded(
                      child: Semantics(
                        button: true,
                        hint: context.l.returnRoom,
                        child: InkWell(
                          key: const ValueKey('mini-room-return'),
                          onTap: onReturn,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: Space.xxxxl,
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                Space.sm,
                                Space.xs,
                                Space.xs,
                                Space.xs,
                              ),
                              child: Row(
                                children: [
                                  if (!dense) ...[
                                    SadaAccentIcon(
                                      icon: icon,
                                      accent: SadaAccent.ocean,
                                    ),
                                    const SizedBox(width: Space.sm),
                                  ],
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.titleMedium,
                                        ),
                                        status,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final action in actions)
                      SizedBox.square(dimension: Space.xxxxl, child: action),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
