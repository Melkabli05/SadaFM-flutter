import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_game_pack.dart';

class ReadyGamePicker extends StatefulWidget {
  const ReadyGamePicker({
    required this.packs,
    required this.wordClues,
    super.key,
  });

  final Future<List<ReadyGamePack>> packs;
  final bool wordClues;

  @override
  State<ReadyGamePicker> createState() => _ReadyGamePickerState();
}

class _ReadyGamePickerState extends State<ReadyGamePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .75,
        ),
        child: FutureBuilder<List<ReadyGamePack>>(
          future: widget.packs,
          builder: (context, snapshot) {
            final query = _query.trim().toLowerCase();
            final packs = snapshot.data ?? const <ReadyGamePack>[];
            final filtered = packs.where(
              (pack) =>
                  pack.title.toLowerCase().contains(query) ||
                  pack.description.toLowerCase().contains(query) ||
                  pack.category.toLowerCase().contains(query),
            );
            return ListView(
              controller: roomSheetScrollController(context),
              shrinkWrap: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                Space.sm,
                Space.md,
                Space.lg,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.l.browseActivityPacks,
                    style: context.text.roomSheetTitle,
                  ),
                ),
                const SizedBox(height: Space.sm),
                if (snapshot.connectionState != ConnectionState.done)
                  const Center(
                    child: SadaLoadingIndicator(
                      showLabel: true,
                      expressive: true,
                    ),
                  )
                else if (snapshot.hasError)
                  Text(context.l.activityPacksUnavailable)
                else if (packs.isEmpty)
                  Text(context.l.noActivityPacks)
                else ...[
                  TextField(
                    key: const ValueKey('activity-pack-search'),
                    style: context.text.bodyMedium,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: context.l.activitySearchPacks,
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: Space.sm),
                  if (filtered.isEmpty)
                    EmptyContent(icon: Icons.search_off, text: context.l.empty)
                  else
                    for (final pack in filtered)
                      _PackTile(pack: pack, wordClues: widget.wordClues),
                ],
              ],
            );
          },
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
    title: Text(pack.title, style: context.text.roomSectionTitle),
    subtitle: Text(pack.description, style: context.text.bodySmall),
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
