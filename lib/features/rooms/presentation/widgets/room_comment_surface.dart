import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// A quiet reading surface. The avatar and accessible More action stay outside.
class RoomCommentBubble extends StatelessWidget {
  const RoomCommentBubble({
    required this.child,
    this.continued = false,
    this.onTap,
    super.key,
  });

  final Widget child;
  final bool continued;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(SadaRadii.messageBubble);
    const inner = Radius.circular(SadaRadii.joinedBubble);
    final corners = BorderRadiusDirectional.only(
      topStart: continued ? inner : const Radius.circular(SadaRadii.medium),
      topEnd: outer,
      bottomStart: outer,
      bottomEnd: outer,
    ).resolve(Directionality.of(context));
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xs,
      ),
      child: child,
    );
    return Material(
      color: context.colors.surfaceContainer,
      borderRadius: corners,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              canRequestFocus: false,
              excludeFromSemantics: true,
              borderRadius: corners,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: Space.xxxxl,
                  minHeight: Space.xxxxl,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: content,
                ),
              ),
            ),
    );
  }
}

/// Reuse the reply treatment across the live feed and the offline demo.
class RoomCommentQuoteButton extends StatelessWidget {
  const RoomCommentQuoteButton({
    required this.preview,
    required this.onPressed,
    super.key,
  });

  final String preview;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final largeText = SadaLayout.stacksForLargeText(context, at: 12);
    return Tooltip(
      message: context.l.roomJumpToOriginal,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size.square(Space.xxxxl),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: Space.sm),
          alignment: AlignmentDirectional.centerStart,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          animationDuration: SadaMotion.duration(context, SadaMotion.fast),
        ).copyWith(shape: SadaShapes.press(context, rest: SadaShapes.large)),
        icon: const ExcludeSemantics(
          child: Icon(Icons.reply_rounded, size: 18),
        ),
        label: Text(
          preview,
          maxLines: largeText ? null : 2,
          overflow: largeText ? null : TextOverflow.ellipsis,
          style: context.text.bodySmallEmphasized,
        ),
      ),
    );
  }
}
