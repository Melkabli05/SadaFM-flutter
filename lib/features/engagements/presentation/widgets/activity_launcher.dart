import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/features/engagements/models/activity.dart';
import 'package:sadafm_mobile/features/engagements/models/activity_topics.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/activity_appearance.dart';
import 'package:sadafm_mobile/features/engagements/presentation/widgets/demo_activity_workspace.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/room_session_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';

Future<DemoActivity?> showActivityLauncher(
  BuildContext context, {
  required String roomId,
  String? language,
  String? topic,
}) => showPreviewRoomContentSheet<DemoActivity>(
  context: context,
  roomId: roomId,
  available: (session) => session.startableActivities.isNotEmpty,
  wideDialog: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final session = ref.watch(roomSessionProvider);
      final choices = session.startableActivities;
      final gutter =
          MediaQuery.sizeOf(context).width < SadaBreakpoints.extraCompact
          ? Space.sm
          : Space.md;
      const ordered = [
        DemoActivity.hotSeat,
        DemoActivity.quiz,
        DemoActivity.wordClue,
        DemoActivity.twoTruths,
        DemoActivity.storyChain,
        DemoActivity.poll,
      ];
      final recommended = ordered
          .where(
            (choice) =>
                choice.code ==
                    recommendedActivityCode(
                      topic ?? '',
                      speakers: session.speakers.length,
                      listeners:
                          ((session.room?.count ?? 0) - session.speakers.length)
                              .clamp(0, 100000),
                    ) &&
                choices.contains(choice),
          )
          .firstOrNull;
      final visible = [
        ?recommended,
        ...ordered.where(
          (choice) => choices.contains(choice) && choice != recommended,
        ),
      ];
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: roomSheetScrollController(context),
          padding: EdgeInsets.fromLTRB(gutter, Space.sm, gutter, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SectionHeading(context.l.startActivity),
              const SizedBox(height: Space.xs),
              Text(context.l.activityDemo, style: context.text.bodySmall),
              if (language != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  languageLabel(context, language),
                  style: context.text.bodySmall,
                ),
              ],
              const SizedBox(height: Space.sm),
              if (recommended != null && visible.length > 1)
                Card.filled(
                  margin: const EdgeInsets.only(bottom: Space.sm),
                  color: activityAccent(recommended.code)
                      .colors(context.colors)
                      .container,
                  shape: SadaShapes.medium,
                  child: ListTile(
                    minTileHeight: 72,
                    leading: SadaAccentIcon(
                      icon: activityIcon(recommended.code),
                      accent: activityAccent(recommended.code),
                    ),
                    title: Text(
                      recommended.label(context),
                      style: context.text.roomSectionTitle,
                    ),
                    subtitle: Text(
                      recommended.prompt(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Tooltip(
                      message: context.l.activityQuickStart,
                      child: const Icon(Icons.play_arrow_rounded),
                    ),
                    onTap: () => Navigator.pop(context, recommended),
                  ),
                ),
              for (final choice in visible.where(
                (choice) => visible.length == 1 || choice != recommended,
              ))
                ListTile(
                  minTileHeight: 56,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: Space.xs,
                  ),
                  leading: SadaAccentIcon(
                    icon: activityIcon(choice.code),
                    accent: activityAccent(choice.code),
                    extent: Space.xxxl,
                  ),
                  title: Text(
                    choice.label(context),
                    style: context.text.roomSectionTitle,
                  ),
                  subtitle: Text(
                    activityRule(context, choice.code),
                    style: context.text.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(context, choice),
                ),
            ],
          ),
        ),
      );
    },
  ),
);
