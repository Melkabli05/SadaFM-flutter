import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/rooms/presentation/providers/live_voice_provider.dart';
import 'package:sadafm_mobile/l10n/language_labels.dart';

class OpenRoomSheet extends ConsumerStatefulWidget {
  const OpenRoomSheet({super.key, this.initialTitle, this.initialLanguage});

  final String? initialTitle;
  final String? initialLanguage;

  @override
  ConsumerState<OpenRoomSheet> createState() => _CreateState();
}

class _CreateState extends ConsumerState<OpenRoomSheet> {
  final title = TextEditingController();
  String? selected;
  bool busy = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    title.text = widget.initialTitle ?? '';
    selected = widget.initialLanguage;
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(memberProfileProvider).requireValue!;
    final options = {
      ...profile.learning,
      profile.nativeLanguage,
      if (widget.initialLanguage != null) widget.initialLanguage!,
      'ar',
      'en',
      'fr',
    };
    final language = options.contains(selected) ? selected! : options.first;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l.createRoom, style: context.text.headlineSmall),
            const SizedBox(height: 16),
            TextField(
              autofocus: true,
              controller: title,
              maxLength: 80,
              enabled: !busy,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: context.l.roomTitle),
            ),
            DropdownButtonFormField<String>(
              initialValue: language,
              items: [
                for (final v in options)
                  DropdownMenuItem(
                    value: v,
                    child: Text(languageLabel(context, v)),
                  ),
              ],
              decoration: InputDecoration(
                labelText: context.l.practiceLanguage,
              ),
              onChanged: busy ? null : (v) => setState(() => selected = v),
            ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(requestMessage(context, error!)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy || title.text.trim().isEmpty
                  ? null
                  : () async {
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final id = await ref
                            .read(liveVoiceProvider)
                            .create(
                              title.text.trim(),
                              language,
                              profile.nativeLanguage,
                            );
                        if (context.mounted && id != null) {
                          Navigator.pop(context, id);
                        }
                      } catch (e) {
                        if (mounted) setState(() => error = e);
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(context.l.createRoom),
            ),
          ],
        ),
      ),
    );
  }
}
