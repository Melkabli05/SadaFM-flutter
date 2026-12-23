import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

/// The same two destinations in the owner profile and the isolated preview.
class ProfileConnections extends StatelessWidget {
  const ProfileConnections({
    required this.followers,
    required this.following,
    required this.onFollowers,
    required this.onFollowing,
    this.hasNewFollowers = false,
    super.key,
  });

  final int followers, following;
  final VoidCallback onFollowers, onFollowing;
  final bool hasNewFollowers;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final stacked =
          bounds.maxWidth < 268 ||
          SadaLayout.stacksForLargeText(context, at: 14);
      final links = [
        _link(
          context,
          'followers',
          context.l.followers,
          followers,
          onFollowers,
          shape: stacked
              ? SadaShapes.connectedTop
              : SadaShapes.actionGroupStart,
          showNew: hasNewFollowers,
        ),
        _link(
          context,
          'following',
          context.l.following,
          following,
          onFollowing,
          shape: stacked
              ? SadaShapes.connectedBottom
              : SadaShapes.actionGroupEnd,
        ),
      ];
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xxs,
          children: links,
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.xs,
          children: [for (final link in links) Expanded(child: link)],
        ),
      );
    },
  );

  Widget _link(
    BuildContext context,
    String id,
    String label,
    int count,
    VoidCallback onTap, {
    required OutlinedBorder shape,
    bool showNew = false,
  }) {
    final colors = context.colors;
    return FilledButton.tonal(
      key: ValueKey('profile-$id'),
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, Space.xxxxl),
        foregroundColor: colors.onSurface,
        backgroundColor: colors.surfaceContainerLowest,
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        animationDuration: SadaMotion.duration(context, SadaMotion.fast),
      ).copyWith(shape: SadaShapes.press(context, rest: shape)),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.xs,
        children: [
          Text(
            MaterialLocalizations.of(context).formatDecimal(count),
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, textAlign: TextAlign.center),
          if (showNew)
            SadaStatusCue(
              icon: Icons.trending_up,
              label: context.l.profileNewFollowers,
              color: SadaAccent.coral.colors(colors).ink,
            ),
        ],
      ),
    );
  }
}
