import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/context_menu.dart';
import 'package:sadafm_mobile/design_system/swipe_action_reveal.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// Same visual grouping and unread cue for both fixture and service inboxes.
class ChatInboxRow extends StatefulWidget {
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
    this.menuItems = const [],
    this.menuEnabled = true,
    this.onMenuOpen,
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
  final List<SadaMenuAction> menuItems;
  final bool menuEnabled;
  final VoidCallback? onMenuOpen;

  @override
  State<ChatInboxRow> createState() => _ChatInboxRowState();
}

class _ChatInboxRowState extends State<ChatInboxRow> {
  final _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final hasMenu = widget.menuItems.isNotEmpty;
    final timestamp = widget.time?.toLocal();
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
      color: widget.request
          ? context.colors.onSecondaryContainer
          : context.colors.onSurfaceVariant,
    );
    final dateLabel = date == null ? null : Text(date, style: style);
    final nameLabel = Text(
      widget.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.text.bodyMedium?.copyWith(
        color: widget.request ? context.colors.onSecondaryContainer : null,
        fontWeight: widget.unread ? FontWeight.w700 : FontWeight.w500,
      ),
    );
    return Semantics(
      label: widget.unread ? context.l.unread : null,
      child: Material(
        color: widget.request
            ? context.colors.secondaryContainer
            : widget.unread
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
                onTap: widget.onTap,
                onLongPress: hasMenu && widget.menuEnabled ? _menu.open : null,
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
                          widget.name,
                          radius: 22,
                          imageUrl: widget.avatarUrl,
                          imageOrigin: widget.imageOrigin,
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
                                      widget.preview,
                                      style: style,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.pinned)
                                    Icon(
                                      Icons.push_pin,
                                      color: context.colors.primary,
                                      size: 18,
                                      semanticLabel: context.l.dmPinned,
                                    ),
                                  if (widget.muted)
                                    Icon(
                                      Icons.notifications_off_outlined,
                                      color: style?.color,
                                      size: 18,
                                      semanticLabel: context.l.muted,
                                    ),
                                  if (widget.unread)
                                    widget.unreadCount == null
                                        ? Icon(
                                            Icons.circle,
                                            size: 8,
                                            color: context.colors.primary,
                                          )
                                        : Badge.count(
                                            count: widget.unreadCount!,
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
            if (hasMenu)
              SadaContextMenu(
                controller: _menu,
                items: widget.menuItems,
                enabled: widget.menuEnabled,
                onOpen: widget.onMenuOpen,
              ),
          ],
        ),
      ),
    );
  }
}

/// Reuse the same labels and callbacks for menu and swipe actions.
List<SwipeActionRevealAction> chatSwipeActions(
  Iterable<SadaMenuAction> items,
) => [
  for (final item in items)
    if (item.onPressed case final callback?)
      (label: item.label, icon: item.icon, onPressed: callback),
];
