import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/language_correction_card.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

class RoomCorrectionDraft {
  const RoomCorrectionDraft(this.corrected, this.explanation);
  final String corrected;
  final String? explanation;
}

class RoomCorrectionComposer extends StatefulWidget {
  const RoomCorrectionComposer({
    required this.original,
    required this.canSubmit,
    required this.onSubmit,
    super.key,
  });
  final String original;
  final bool canSubmit;
  final Future<bool> Function(RoomCorrectionDraft draft) onSubmit;

  @override
  State<RoomCorrectionComposer> createState() => _RoomCorrectionComposerState();
}

class _RoomCorrectionComposerState extends State<RoomCorrectionComposer> {
  late final _corrected = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.original,
      selection: TextSelection.collapsed(offset: widget.original.length),
    ),
  );
  late final _explanation = TextEditingController();
  bool _submitting = false;
  bool _failed = false;

  String get _draft => _corrected.text.trim();

  bool get _hasChange => _draft.isNotEmpty && _draft != widget.original.trim();

  bool get _canSend => _hasChange && widget.canSubmit && !_submitting;

  @override
  void dispose() {
    _corrected.dispose();
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_canSend) return;
    setState(() {
      _submitting = true;
      _failed = false;
    });
    final submitted = await widget.onSubmit(
      RoomCorrectionDraft(
        _draft,
        _explanation.text.trim().isEmpty ? null : _explanation.text.trim(),
      ),
    );
    if (!mounted) return;
    if (submitted) {
      Navigator.pop(context);
    } else {
      setState(() {
        _submitting = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.sm,
          Space.lg,
          Space.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: Space.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l.suggestCorrection,
                      style: context.text.titleLarge,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.l.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            TextField(
              key: const ValueKey('room-correction-text'),
              controller: _corrected,
              autofocus: true,
              readOnly: _submitting,
              maxLength: 500,
              buildCounter: _nearLimitCounter,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textDirection: _direction(_draft),
              onChanged: (_) => setState(() => _failed = false),
              decoration: InputDecoration(
                labelText: context.l.correctedSentence,
              ),
            ),
            TextField(
              key: const ValueKey('room-correction-tip'),
              controller: _explanation,
              readOnly: _submitting,
              maxLength: 200,
              buildCounter: _nearLimitCounter,
              minLines: 1,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _failed = false),
              decoration: InputDecoration(
                labelText: context.l.correctionExplanation,
              ),
            ),
            if (_hasChange)
              LanguageCorrectionCard(
                title: context.l.correctionPreview,
                original: widget.original,
                corrected: _draft,
                tip: _explanation.text,
              ),
            if (_failed)
              Semantics(
                liveRegion: true,
                child: Text(
                  context.l.requestFailed,
                  style: TextStyle(color: context.colors.error),
                ),
              ),
            FilledButton(
              onPressed: _canSend ? _submit : null,
              child: _submitting
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: context.l.sendCorrection,
                      ),
                    )
                  : Text(context.l.sendCorrection),
            ),
          ],
        ),
      ),
    ),
  );

  Widget? _nearLimitCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) => maxLength != null && currentLength >= maxLength - 30
      ? Text('$currentLength/$maxLength')
      : null;

  TextDirection? _direction(String text) => text.isEmpty
      ? null
      : Bidi.detectRtlDirectionality(text)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
