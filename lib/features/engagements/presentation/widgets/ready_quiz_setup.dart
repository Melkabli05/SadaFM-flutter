import 'package:sadafm_mobile/features/rooms/presentation/widgets/room_session_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/engagements/models/ready_quiz_pack.dart';

class ReadyQuizSetup extends StatelessWidget {
  const ReadyQuizSetup({
    required this.pack,
    required this.count,
    required this.difficulty,
    required this.shuffled,
    required this.onBrowse,
    required this.onCount,
    required this.onDifficulty,
    required this.onShuffle,
    required this.busy,
    super.key,
  });

  final ReadyQuizPack pack;
  final int count;
  final QuizPackDifficulty difficulty;
  final VoidCallback onBrowse, onShuffle;
  final ValueChanged<int> onCount;
  final ValueChanged<QuizPackDifficulty> onDifficulty;
  final bool busy, shuffled;

  String _difficultyLabel(BuildContext c, QuizPackDifficulty value) =>
      switch (value) {
        QuizPackDifficulty.all => c.l.all,
        QuizPackDifficulty.easy => c.l.quizDifficultyEasy,
        QuizPackDifficulty.medium => c.l.quizDifficultyMedium,
        QuizPackDifficulty.hard => c.l.quizDifficultyHard,
      };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Card.filled(
        margin: EdgeInsets.zero,
        color: context.colors.tertiaryContainer,
        shape: SadaShapes.medium,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
          enabled: !busy,
          onTap: busy ? null : onBrowse,
          leading: const SadaAccentIcon(
            icon: Icons.quiz_outlined,
            accent: SadaAccent.lavender,
          ),
          textColor: context.colors.onTertiaryContainer,
          iconColor: context.colors.onTertiaryContainer,
          title: Text(pack.title),
          titleTextStyle: context.text.bodyMedium,
          subtitleTextStyle: context.text.bodySmall,
          subtitle: Text(context.l.quizPackQuestionCount(count)),
          trailing: const Icon(Icons.keyboard_arrow_down),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: busy ? null : onShuffle,
          icon: const Icon(Icons.shuffle),
          label: Text(
            shuffled ? context.l.quizShuffleAgain : context.l.quizShuffle,
          ),
        ),
      ),
      if (shuffled) Text(context.l.quizShuffled, style: context.text.bodySmall),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: Space.sm),
        title: Text(context.l.quizPackOptions),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(context.l.quizLength, style: context.text.titleSmall),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: Space.xs,
              children: [
                for (final length in ReadyQuizPack.lengths)
                  ChoiceChip(
                    label: Text(
                      MaterialLocalizations.of(context).formatDecimal(length),
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    selected: length == count,
                    onSelected: busy ? null : (_) => onCount(length),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              context.l.quizDifficulty,
              style: context.text.titleSmall,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: Space.xs,
              children: [
                for (final value in QuizPackDifficulty.values)
                  ChoiceChip(
                    label: Text(_difficultyLabel(context, value)),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    selected: value == difficulty,
                    onSelected: busy ? null : (_) => onDifficulty(value),
                  ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

/// Browse only public metadata; never ship question text or answer keys.
class QuizPackPicker extends StatefulWidget {
  const QuizPackPicker({
    required this.packs,
    required this.selected,
    super.key,
  });

  final List<ReadyQuizPack> packs;
  final ReadyQuizPack selected;

  @override
  State<QuizPackPicker> createState() => _QuizPackPickerState();
}

class _QuizPackPickerState extends State<QuizPackPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final filtered = widget.packs.where(
      (pack) =>
          pack.title.toLowerCase().contains(query) ||
          pack.category.toLowerCase().contains(query),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .76,
          ),
          child: ListView(
            controller: roomSheetScrollController(context),
            shrinkWrap: true,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.sm,
              Space.lg,
              Space.lg,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l.quizBrowsePacks,
                      style: context.text.roomSheetTitle,
                    ),
                  ),
                  if (roomSheetScrollController(context) == null)
                    IconButton(
                      tooltip: context.l.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              TextField(
                style: context.text.bodyMedium,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: context.l.quizSearchPacks,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: Space.sm),
              for (final pack in filtered)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(pack.title),
                  titleTextStyle: context.text.bodyMedium,
                  subtitleTextStyle: context.text.bodySmall,
                  subtitle: Text(pack.category),
                  trailing: pack == widget.selected
                      ? const Icon(Icons.check)
                      : null,
                  selected: pack == widget.selected,
                  onTap: () => Navigator.pop(context, pack),
                ),
              if (filtered.isEmpty)
                EmptyContent(icon: Icons.search_off, text: context.l.empty),
            ],
          ),
        ),
      ),
    );
  }
}
