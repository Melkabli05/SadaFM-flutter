import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_game_pack.dart';

class ReadyGamePicker extends StatelessWidget {
  const ReadyGamePicker({
    required this.packs,
    required this.wordClues,
    super.key,
  });

  final Future<List<ReadyGamePack>> packs;
  final bool wordClues;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .75,
      ),
      child: FutureBuilder<List<ReadyGamePack>>(
        future: packs,
        builder: (context, snapshot) => ListView(
          controller: roomSheetScrollController(context),
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          children: [
            Text(
              context.l.browseActivityPacks,
              style: context.text.roomSheetTitle,
            ),
            const SizedBox(height: Space.md),
            if (snapshot.connectionState != ConnectionState.done)
              const Center(child: SadaLoadingIndicator(showLabel: true))
            else if (snapshot.hasError)
              Text(context.l.activityPacksUnavailable)
            else if (snapshot.data?.isEmpty ?? true)
              Text(context.l.noActivityPacks)
            else
              for (final pack in snapshot.requireData)
                _PackTile(pack: pack, wordClues: wordClues),
          ],
        ),
      ),
    ),
  );
}

class _PackTile extends StatelessWidget {
  const _PackTile({required this.pack, required this.wordClues});

  final ReadyGamePack pack;
  final bool wordClues;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: PageStorageKey(pack.id),
    tilePadding: EdgeInsets.zero,
    title: Text(pack.title),
    subtitle: Text(pack.description),
    children: [
      if (wordClues && pack.items.length >= 5)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.pop<GamePackSelection>(context, (
              pack: pack,
              items: pack.items.take(5).toList(),
            )),
            icon: const Icon(Icons.playlist_add),
            label: Text(context.l.useFiveClues),
          ),
        ),
      for (final item in pack.items)
        ListTile(
          title: Text(item.label ?? item.fields.first),
          titleTextStyle: context.text.bodyMedium,
          subtitleTextStyle: context.text.bodySmall,
          subtitle: Text(switch (item.difficulty) {
            GamePackDifficulty.easy => context.l.quizDifficultyEasy,
            GamePackDifficulty.medium => context.l.quizDifficultyMedium,
            GamePackDifficulty.hard => context.l.quizDifficultyHard,
          }),
          onTap: () => Navigator.pop<GamePackSelection>(context, (
            pack: pack,
            items: [item],
          )),
        ),
    ],
  );
}
