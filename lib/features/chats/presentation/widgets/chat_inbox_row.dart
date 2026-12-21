import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Same visual grouping and unread cue for both fixture and service inboxes.
class ChatInboxRow extends StatelessWidget {
  const ChatInboxRow({
    required this.name,
    required this.preview,
    required this.onTap,
    this.avatarUrl,
    this.imageOrigin,
    this.unread = false,
    this.unreadCount,
    this.muted = false,
    this.pinned = false,
    this.request = false,
    this.actions,
    this.time,
    super.key,
  });

  final String name, preview;
  final VoidCallback onTap;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final bool unread, muted, request, pinned;
  final int? unreadCount;
  final DateTime? time;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final timestamp = time?.toLocal();
    final now = DateTime.now();
    final sameDay = timestamp != null && DateUtils.isSameDay(timestamp, now);
    final date = timestamp == null
        ? null
        : sameDay
        ? MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(timestamp),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          )
        : MaterialLocalizations.of(context).formatCompactDate(timestamp);
    final style = context.text.bodySmall?.copyWith(
      color: request
          ? context.colors.onSecondaryContainer
          : context.colors.onSurfaceVariant,
    );
    final dateLabel = date == null ? null : Text(date, style: style);
    final nameLabel = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.text.bodyLarge?.copyWith(
        color: request ? context.colors.onSecondaryContainer : null,
        fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    return Semantics(
      label: unread ? context.l.unread : null,
      child: Material(
        color: request
            ? context.colors.secondaryContainer
            : unread
            ? Color.lerp(
                context.colors.surfaceContainerLow,
                context.colors.primaryContainer,
                .24,
              )
            : context.colors.surfaceContainerLow,
        shape: SadaShapes.large,
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.sm,
                      vertical: Space.xs,
                    ),
                    child: Row(
                      spacing: Space.sm,
                      children: [
                        PersonAvatar(
                          name,
                          radius: 22,
                          imageUrl: avatarUrl,
                          imageOrigin: imageOrigin,
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (SadaLayout.stacksForLargeText(
                                context,
                                at: 14,
                              )) ...[
                                nameLabel,
                                ?dateLabel,
                              ] else
                                Row(
                                  spacing: Space.xs,
                                  children: [
                                    Expanded(child: nameLabel),
                                    ?dateLabel,
                                  ],
                                ),
                              Row(
                                spacing: Space.xs,
                                children: [
                                  Expanded(
                                    child: Text(
                                      preview,
                                      style: style,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (pinned)
                                    Icon(
                                      Icons.push_pin,
                                      color: context.colors.primary,
                                      size: 18,
                                      semanticLabel: context.l.dmPinned,
                                    ),
                                  if (muted)
                                    Icon(
                                      Icons.notifications_off_outlined,
                                      color: style?.color,
                                      size: 18,
                                      semanticLabel: context.l.muted,
                                    ),
                                  if (unread)
                                    unreadCount == null
                                        ? Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: context.colors.primary,
                                          )
                                        : Badge.count(
                                            count: unreadCount!,
                                            maxCount: 99,
                                            backgroundColor:
                                                context.colors.primary,
                                            textColor: context.colors.onPrimary,
                                          ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ?actions,
          ],
        ),
      ),
    );
  }
}
