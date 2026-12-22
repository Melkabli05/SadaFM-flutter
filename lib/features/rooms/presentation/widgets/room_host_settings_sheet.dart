import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

class RoomHostSettingsSheet extends StatefulWidget {
  const RoomHostSettingsSheet({
    super.key,
    required this.title,
    required this.topic,
    required this.maxStageSeats,
    this.seatChoices = const [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    required this.onSave,
  });

  final String title;
  final String? topic;
  final int maxStageSeats;
  final List<int> seatChoices;
  final Future<void> Function(String title, String topic, int maxStageSeats)
  onSave;

  @override
  State<RoomHostSettingsSheet> createState() => _RoomHostSettingsSheetState();
}

class _RoomHostSettingsSheetState extends State<RoomHostSettingsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _topic;
  late int _maxStageSeats;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.title);
    _topic = TextEditingController(text: widget.topic);
    _maxStageSeats = widget.maxStageSeats;
  }

  @override
  void dispose() {
    _title.dispose();
    _topic.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
        _title.text.trim(),
        _topic.text.trim(),
        _maxStageSeats,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = context.l.roomSettingsFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l.roomSettings, style: context.text.roomSheetTitle),
              const SizedBox(height: Space.page),
              TextFormField(
                key: const ValueKey('room-settings-title'),
                controller: _title,
                enabled: !_busy,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.l.roomTitle,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? context.l.roomTitleRequired
                    : null,
              ),
              const SizedBox(height: Space.md),
              TextFormField(
                key: const ValueKey('room-settings-topic'),
                controller: _topic,
                enabled: !_busy,
                maxLength: 255,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.l.roomTopic,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Space.md),
              DropdownButtonFormField<int>(
                key: const ValueKey('room-settings-seats'),
                initialValue: _maxStageSeats,
                decoration: InputDecoration(
                  labelText: context.l.stageSeats,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final seats in widget.seatChoices)
                    DropdownMenuItem(value: seats, child: Text('$seats')),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _maxStageSeats = value);
                        }
                      },
              ),
              if (_error case final error?) ...[
                const SizedBox(height: Space.md),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(color: context.colors.error),
                  ),
                ),
              ],
              const SizedBox(height: Space.page),
              FilledButton(
                key: const ValueKey('room-settings-save'),
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: SadaLoadingIndicator(strokeWidth: 2),
                      )
                    : Text(context.l.saveChanges),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
