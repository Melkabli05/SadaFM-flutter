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
    this.time,
    super.key,
  });

  final String name, preview;
  final VoidCallback onTap;
  final String? avatarUrl;
  final Uri? imageOrigin;
  final bool unread, muted;
  final int? unreadCount;
  final DateTime? time;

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
    return Semantics(
      label: unread ? context.l.unread : null,
      child: Material(
        color: unread ? context.colors.surfaceContainer : Colors.transparent,
        shape: SadaShapes.large,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
          leading: ExcludeSemantics(
            child: PersonAvatar(
              name,
              imageUrl: avatarUrl,
              imageOrigin: imageOrigin,
            ),
          ),
          title: Text(
            name,
            style: unread ? context.text.titleMedium : context.text.bodyLarge,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (preview.isNotEmpty)
                Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (date != null)
                Text(
                  date,
                  style: context.text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          trailing: unread
              ? (unreadCount == null
                    ? Icon(
                        Icons.circle,
                        size: 10,
                        color: context.colors.primary,
                      )
                    : Badge.count(count: unreadCount!, maxCount: 99))
              : muted
              ? Icon(
                  Icons.notifications_off_outlined,
                  size: 18,
                  semanticLabel: context.l.muted,
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
