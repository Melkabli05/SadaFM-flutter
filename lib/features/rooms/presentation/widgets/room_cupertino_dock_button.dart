import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

bool usesCupertinoRoomControls(BuildContext context) =>
    !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;

/// Native-style pressed feedback without shrinking the hit target to the
/// painted 36dp circle. Labels remain available to VoiceOver and on long press.
class RoomCupertinoDockButton extends StatelessWidget {
  const RoomCupertinoDockButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.foreground,
    this.background,
    this.toggled,
    this.iconSize = 18,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color foreground;
  final Color? background;
  final bool? toggled;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: Semantics(
      toggled: toggled,
      child: CupertinoButton(
        minimumSize: const Size.square(Space.xxxxl),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 36,
              child: Icon(
                icon,
                size: iconSize,
                color: onPressed == null
                    ? context.colors.onSurfaceVariant
                    : foreground,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
