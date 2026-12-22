import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_host_name.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_speaking_ring.dart';

/// The same compact stage presentation for live participants and preview
/// fixtures. Only live callers supply a participant action.
class RoomStageSpeakerTile extends StatelessWidget {
  const RoomStageSpeakerTile({
    required this.name,
    required this.radius,
    required this.host,
    required this.moderator,
    required this.speaking,
    required this.muted,
    this.hostMuted = false,
    this.imageUrl,
    this.imageOrigin,
    this.seconds,
    this.turnLabel,
    this.turnMark,
    this.ringKey,
    this.profileKey,
    this.onTap,
    super.key,
  });

  final String name;
  final double radius;
  final bool host, moderator, speaking, hostMuted;
  final bool? muted;
  final String? imageUrl, turnLabel;
  final Uri? imageOrigin;
  final int? seconds;
  final Widget? turnMark;
  final Key? ringKey, profileKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final microphoneMuted = hostMuted ? true : muted;
    final active = speaking && microphoneMuted != true;
    final largeText = SadaLayout.stacksForLargeText(context);
    final role = host
        ? context.l.host
        : moderator
        ? context.l.moderatorRole
        : null;
    final status = hostMuted
        ? context.l.roomBannerMutedByHost
        : microphoneMuted == true
        ? context.l.micOff
        : active
        ? context.l.speaking
        : microphoneMuted == false
        ? context.l.micOn
        : null;
    final timer = seconds == null
        ? null
        : context.l.microMicSecondsLeft(seconds!);
    final content = ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(Space.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RoomSpeakerAvatar(
              ringKey: ringKey,
              speaking: active,
              muted: microphoneMuted,
              // Enlarged system text must not overlap neighbouring avatars.
              seconds: largeText ? null : seconds,
              turnMark: turnMark,
              avatar: PersonAvatar(
                name,
                radius: radius,
                imageUrl: imageUrl,
                imageOrigin: imageOrigin,
              ),
            ),
            const SizedBox(height: Space.xs),
            if (host)
              RoomHostName(name)
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Space.xxs,
                children: [
                  if (moderator)
                    Tooltip(
                      message: context.l.moderatorRole,
                      child: Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: context.colors.primary,
                      ),
                    ),
                  Flexible(
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: largeText ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.roomPersonName,
                    ),
                  ),
                ],
              ),
            if (largeText && timer != null)
              Text(
                timer,
                textAlign: TextAlign.center,
                style: context.text.labelSmall,
              ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: [name, ?role, ?status, ?turnLabel, ?timer].join(', '),
      child: onTap == null
          ? content
          : InkWell(
              key: profileKey,
              borderRadius: BorderRadius.circular(radius + Space.sm),
              onTap: onTap,
              excludeFromSemantics: true,
              child: content,
            ),
    );
  }
}
