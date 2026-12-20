import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/profile/models/profile_details.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/profile_detail_labels.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class MatchReasonLabel extends StatelessWidget {
  const MatchReasonLabel(this.reason, {super.key});

  final MatchReason? reason;

  @override
  Widget build(BuildContext context) {
    final text = reason == null ? '' : matchReasonText(context, reason!);
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: Space.xs),
          Expanded(child: Text(text, style: context.text.bodySmall)),
        ],
      ),
    );
  }
}
