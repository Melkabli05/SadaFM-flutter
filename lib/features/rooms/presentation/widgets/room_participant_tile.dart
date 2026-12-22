import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class RoomParticipantTile extends StatelessWidget {
  const RoomParticipantTile({
    required this.participant,
    required this.imageOrigin,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.contentPadding,
    super.key,
  });

  final RoomSpeaker participant;
  final Uri? imageOrigin;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    final name = participant.name ?? context.l.participant;
    return ListTile(
      contentPadding: contentPadding,
      leading: ExcludeSemantics(
        child: PersonAvatar(
          name,
          imageUrl: participant.avatarUrl,
          imageOrigin: imageOrigin,
        ),
      ),
      title: Text(name),
      titleTextStyle: context.text.bodyMedium,
      subtitleTextStyle: context.text.bodySmall,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
    );
  }
}
