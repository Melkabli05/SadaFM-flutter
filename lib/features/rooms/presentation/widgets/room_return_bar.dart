import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_cupertino_dock_button.dart';

/// The mobile web player's split controls: tap the title to return, or act
/// on the audio session independently. The backing session stays elsewhere.
class RoomReturnBar extends StatelessWidget {
  const RoomReturnBar({
    required this.title,
    required this.icon,
    required this.status,
    required this.onReturn,
    this.hostAction,
    this.speakerActivity,
    this.isSomeoneSpeaking,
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
  final Listenable? speakerActivity;
  final bool Function()? isSomeoneSpeaking;
  final List<Widget> actions;
  final bool compact, includeBottomInset;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final highContrast = MediaQuery.highContrastOf(context);
    return SafeArea(
      top: false,
      bottom: includeBottomInset,
      minimum: const EdgeInsets.fromLTRB(
        Space.sm,
        Space.xs,
        Space.sm,
        Space.xs,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SadaBreakpoints.contentMaxWidth,
          ),
          child: Material(
            key: const ValueKey('room-player-surface'),
            color: compact
                ? colors.primaryContainer
                : colors.surfaceContainerLowest,
            shape: compact && !highContrast
                ? SadaShapes.large
                : SadaShapes.large.copyWith(
                    side: BorderSide(
                      color: highContrast
                          ? colors.outline
                          : colors.outlineVariant,
                    ),
                  ),
            elevation: compact ? 0 : 1,
            surfaceTintColor: Colors.transparent,
            shadowColor: colors.shadow.withValues(alpha: .16),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: compact ? Space.xs : Space.sm,
                vertical: Space.xs,
              ),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final largeText = SadaLayout.stacksForLargeText(
                    context,
                    at: 14,
                  );
                  final showHost =
                      hostAction != null &&
                      !compact &&
                      !largeText &&
                      bounds.maxWidth >= 344;
                  final showWave =
                      bounds.maxWidth >= 248 &&
                      !(largeText && bounds.maxWidth < 320);
                  return Row(
                    children: [
                      if (showWave) ...[
                        if (speakerActivity case final activity?)
                          ListenableBuilder(
                            listenable: activity,
                            builder: (context, _) => _RoomWaveform(
                              icon: icon,
                              compact: compact,
                              speaking: isSomeoneSpeaking?.call() == true,
                            ),
                          )
                        else
                          _RoomWaveform(
                            icon: icon,
                            compact: compact,
                            speaking: isSomeoneSpeaking?.call() == true,
                          ),
                        const SizedBox(width: Space.xs),
                      ],
                      if (showHost) ...[
                        SizedBox.square(
                          dimension: Space.xxxxl,
                          child: hostAction,
                        ),
                        const SizedBox(width: Space.xs),
                      ],
                      Expanded(
                        child: Semantics(
                          button: true,
                          hint: context.l.returnRoom,
                          child: InkWell(
                            key: const ValueKey('mini-room-return'),
                            borderRadius: SadaShapes.medium.borderRadius
                                .resolve(Directionality.of(context)),
                            onTap: onReturn,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: Space.xxxxl,
                              ),
                              child: Padding(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  Space.xs,
                                  Space.xs,
                                  Space.xs,
                                  Space.xs,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: largeText ? 2 : 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.titleSmall?.copyWith(
                                        color: compact
                                            ? colors.onPrimaryContainer
                                            : colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    status,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final action in actions) ...[
                        const SizedBox(width: Space.xs),
                        SizedBox.square(dimension: Space.xxxxl, child: action),
                      ],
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
}

class _RoomWaveform extends StatelessWidget {
  const _RoomWaveform({
    required this.icon,
    required this.compact,
    required this.speaking,
  });

  final IconData icon;
  final bool compact, speaking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: AnimatedContainer(
        key: const ValueKey('room-player-waveform'),
        duration: SadaMotion.duration(context, SadaMotion.standard),
        curve: SadaMotion.effectsCurve,
        width: Space.xxl + Space.xs,
        height: Space.xxl + Space.xs,
        decoration: BoxDecoration(
          borderRadius: SadaShapes.medium.borderRadius,
          color: compact ? colors.surfaceContainerLow : colors.primaryContainer,
        ),
        child: SadaEnergySweep(
          active: speaking,
          accent: SadaEnergy.electricAqua,
          radius: SadaShapes.medium.borderRadius,
          child: Center(
            child: Icon(
              icon,
              size: Space.page,
              color: speaking
                  ? SadaEnergy.speaking(context)
                  : compact
                  ? colors.primary
                  : colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

/// Stable 48 dp audio controls, with a web-like tonal round surface and
/// native pressed, focused and disabled states.
class RoomReturnAction extends StatelessWidget {
  const RoomReturnAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active,
    this.destructive = false,
    this.buttonKey,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool? active;
  final bool destructive;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = destructive
        ? colors.errorContainer
        : active == true
        ? colors.primaryContainer
        : colors.surfaceContainerHigh;
    final foreground = destructive
        ? colors.onErrorContainer
        : active == true
        ? colors.onPrimaryContainer
        : colors.onSurface;
    if (usesCupertinoRoomControls(context)) {
      return RoomCupertinoDockButton(
        key: buttonKey,
        label: tooltip,
        icon: icon,
        onPressed: onPressed,
        toggled: active,
        foreground: foreground,
        background: background,
        iconSize: Space.page,
      );
    }
    return IconButton.filledTonal(
      key: buttonKey,
      tooltip: tooltip,
      isSelected: active,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        sizeVariant: ButtonSizeVariant.small,
        shapeVariant: destructive
            ? ButtonShapeVariant.square
            : ButtonShapeVariant.round,
        minimumSize: const Size.square(Space.xxxxl),
        tapTargetSize: MaterialTapTargetSize.padded,
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
        backgroundColor: background,
        foregroundColor: foreground,
      ),
      icon: Icon(icon, size: Space.page),
    );
  }
}
