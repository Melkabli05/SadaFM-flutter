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
    this.actions = const [],
    this.includeBottomInset = true,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget status;
  final VoidCallback onReturn;
  final List<Widget> actions;
  final bool includeBottomInset;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: includeBottomInset,
    minimum: const EdgeInsets.fromLTRB(Space.sm, Space.xs, Space.sm, Space.xs),
    child: Material(
      color: context.colors.surfaceContainer,
      shape: SadaShapes.surface,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: Space.xs),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                hint: context.l.returnRoom,
                child: InkWell(
                  onTap: onReturn,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      Space.sm,
                      Space.xs,
                      Space.xs,
                      Space.xs,
                    ),
                    child: Row(
                      children: [
                        SadaAccentIcon(icon: icon, accent: SadaAccent.ocean),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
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
            ...actions,
          ],
        ),
      ),
    ),
  );
}
