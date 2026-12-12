import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class RoomHostLeaveSheet extends StatelessWidget {
  const RoomHostLeaveSheet({
    required this.successors,
    required this.onSelect,
    super.key,
  });

  final List<RoomSpeaker> successors;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    children: [
      ListTile(
        title: Text(
          successors.isEmpty ? context.l.leaveConfirm : context.l.chooseHost,
        ),
      ),
      for (final successor in successors)
        ListTile(
          title: Text(successor.name ?? context.l.participant),
          onTap: () => onSelect(successor.id),
        ),
      if (successors.isEmpty)
        ListTile(title: Text(context.l.leave), onTap: () => onSelect('')),
    ],
  );
}
