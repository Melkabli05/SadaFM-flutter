import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/notifications/presentation/providers/live_inbox.dart';

class LiveAlertRow extends StatelessWidget {
  const LiveAlertRow({
    required this.item,
    required this.title,
    required this.imageOrigin,
    required this.busy,
    required this.onOpen,
    required this.onOpenProfile,
    required this.onMarkRead,
    required this.onRemove,
    super.key,
  });

  final InboxItem item;
  final String title;
  final Uri imageOrigin;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onOpenProfile;
  final VoidCallback onMarkRead;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final avatar = item.actor?.trim().isNotEmpty == true
        ? PersonAvatar(
            item.actor!,
            imageUrl: item.actorAvatarUrl,
            imageOrigin: imageOrigin,
          )
        : CircleAvatar(
            backgroundColor: context.colors.secondaryContainer,
            foregroundColor: context.colors.onSecondaryContainer,
            child: Icon(_typeIcon(item.type)),
          );
    final createdAt = DateTime.tryParse(item.createdAt)?.toLocal();
    final time = createdAt == null
        ? ''
        : DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag())
              .format(createdAt);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      isThreeLine: item.body?.trim().isNotEmpty == true,
      leading: Semantics(
        button: item.actorId != null,
        label: item.actorId == null ? null : context.l.profile,
        child: InkWell(
          borderRadius: BorderRadius.circular(Space.xxl),
          onTap: busy || item.actorId == null ? null : onOpenProfile,
          child: avatar,
        ),
      ),
      title: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: item.read ? null : context.text.titleMedium,
      ),
      subtitle: item.body?.trim().isNotEmpty == true || time.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.body?.trim().isNotEmpty == true)
                  Text(
                    item.body!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (time.isNotEmpty) Text(time, style: context.text.bodySmall),
              ],
            )
          : null,
      onTap: busy || (item.destination == null && item.read) ? null : onOpen,
      trailing: PopupMenuButton<String>(
        tooltip: context.l.moreActions,
        enabled: !busy,
        onSelected: (action) {
          if (action == 'read') onMarkRead();
          if (action == 'remove') onRemove();
        },
        itemBuilder: (context) => [
          if (!item.read)
            PopupMenuItem(value: 'read', child: Text(context.l.markOneRead)),
          PopupMenuItem(value: 'remove', child: Text(context.l.remove)),
        ],
      ),
    );
  }

  IconData _typeIcon(String type) => switch (type) {
    'NEW_FOLLOWER' => Icons.person_add_alt_outlined,
    'HOST_WENT_LIVE' => Icons.graphic_eq,
    'ROOM_DIRECT_INVITE' => Icons.headphones_outlined,
    'COMMENT_MENTION' => Icons.alternate_email,
    'COMMENT_REPLY' => Icons.reply_outlined,
    _ => Icons.notifications_none,
  };
}
