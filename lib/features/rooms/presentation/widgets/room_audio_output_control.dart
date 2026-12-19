import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class RoomAudioOutputControl extends StatelessWidget {
  const RoomAudioOutputControl({
    super.key,
    required this.available,
    required this.speakerPreferred,
    required this.busy,
    required this.onPressed,
  });

  final bool available;
  final bool speakerPreferred;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (!available) return const SizedBox.shrink();

    return IconButton.filledTonal(
      style: context.tonalActionStyle,
      constraints: const BoxConstraints.tightFor(
        width: Space.xxxxl,
        height: Space.xxxxl,
      ),
      tooltip: speakerPreferred
          ? context.l.usePhoneEarpiece
          : context.l.useSpeaker,
      isSelected: speakerPreferred,
      selectedIcon: const Icon(Icons.volume_up),
      icon: const Icon(Icons.hearing),
      onPressed: busy ? null : onPressed,
    );
  }
}
