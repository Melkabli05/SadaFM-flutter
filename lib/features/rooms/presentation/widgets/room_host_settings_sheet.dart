import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/features/rooms/models/joined_room.dart';

class RoomHostSettingsSheet extends StatefulWidget {
  const RoomHostSettingsSheet({
    super.key,
    required this.room,
    required this.onSave,
    required this.onClose,
  });

  final JoinedRoom room;
  final Future<void> Function(String title, String topic, int maxStageSeats)
  onSave;
  final Future<void> Function() onClose;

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
    _title = TextEditingController(text: widget.room.room.title);
    _topic = TextEditingController(text: widget.room.room.topic);
    _maxStageSeats = widget.room.maxStageSeats;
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

  Future<void> _confirmClose() async {
    if (_busy) return;
    final close = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.meeting_room_outlined),
        title: Text(context.l.endRoomConfirmationTitle),
        content: Text(context.l.endRoomConfirmationMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: context.colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l.endRoom),
          ),
        ],
      ),
    );
    if (close != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onClose();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = context.l.roomCloseFailed;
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
              Text(context.l.roomSettings, style: context.text.headlineSmall),
              const SizedBox(height: 20),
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
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: const ValueKey('room-settings-seats'),
                initialValue: _maxStageSeats,
                decoration: InputDecoration(
                  labelText: context.l.stageSeats,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (var seats = 2; seats <= 12; seats++)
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
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(color: context.colors.error),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const ValueKey('room-settings-save'),
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.l.saveChanges),
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                key: const ValueKey('room-settings-close'),
                style: FilledButton.styleFrom(
                  backgroundColor: context.colors.errorContainer,
                  foregroundColor: context.colors.onErrorContainer,
                ),
                onPressed: _busy ? null : _confirmClose,
                icon: const Icon(Icons.meeting_room_outlined),
                label: Text(context.l.endRoomForEveryone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
