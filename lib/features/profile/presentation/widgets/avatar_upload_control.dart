import 'dart:async';
import 'dart:io';

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/theme.dart';

typedef AvatarUpload = Future<void> Function(
  List<int> bytes,
  String contentType,
);

class AvatarUploadControl extends StatefulWidget {
  const AvatarUploadControl({
    required this.upload,
    this.createPicker = ImagePicker.new,
    this.stageOnly = false,
    this.onboardingAvatar,
    this.ownerAvatar,
    this.enabled = true,
    super.key,
  });
  final AvatarUpload upload;
  final ImagePicker Function() createPicker;
  final bool stageOnly;
  final Widget? onboardingAvatar;
  final Widget? ownerAvatar;
  final bool enabled;

  @override
  State<AvatarUploadControl> createState() => _AvatarUploadControlState();
}

class _AvatarUploadControlState extends State<AvatarUploadControl> {
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid && !widget.stageOnly) {
      unawaited(_recoverInterruptedPick());
    }
  }

  Future<void> _recoverInterruptedPick() async {
    try {
      setState(() => busy = true);
      final result = await widget.createPicker().retrieveLostData();
      final file = result.file;
      if (!result.isEmpty && file != null && mounted) await _upload(file);
    } on UnimplementedError {
      return;
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _choose() async {
    if (busy || !widget.enabled) return;
    final picker = widget.createPicker();
    setState(() => busy = true);
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 88,
        requestFullMetadata: false,
      );
      if (image != null && mounted) await _upload(image);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _upload(XFile image) async {
    final strings = context.l;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    final type = _imageContentType(bytes);
    if (type == null) {
      _showMessage(strings.avatarUnsupported);
      return;
    }
    if (bytes.length > 5 * 1024 * 1024) {
      _showMessage(strings.avatarTooLarge);
      return;
    }
    await widget.upload(bytes, type);
    if (mounted && !widget.stageOnly) _showMessage(context.l.avatarUpdated);
  }

  void _showError(Object error) => _showMessage(requestMessage(context, error));

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = busy || !widget.enabled ? null : _choose;
    final progress = busy
        ? const SizedBox.square(
            dimension: 18,
            child: SadaLoadingIndicator(strokeWidth: 2),
          )
        : null;
    if (widget.ownerAvatar case final avatar?) {
      final label = busy ? context.l.uploadingAvatar : context.l.changeAvatar;
      return Tooltip(
        message: label,
        child: TextButton(
          style: TextButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
          ),
          onPressed: onPressed,
          child: ExcludeSemantics(child: _avatarMark(avatar, progress)),
        ),
      );
    }
    if (widget.onboardingAvatar case final avatar?) {
      return TextButton.icon(
        style: TextButton.styleFrom(
          padding: const EdgeInsetsDirectional.only(end: Space.sm),
          alignment: AlignmentDirectional.centerStart,
        ),
        onPressed: onPressed,
        icon: ExcludeSemantics(child: _avatarMark(avatar, progress)),
        label: Text(context.l.onboardingPhoto),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: progress ?? const Icon(Icons.photo_library_outlined),
      label: Text(
        widget.stageOnly
            ? context.l.onboardingPhoto
            : busy
            ? context.l.uploadingAvatar
            : context.l.changeAvatar,
      ),
    );
  }

  Widget _avatarMark(Widget avatar, Widget? progress) => Stack(
    children: [
      avatar,
      PositionedDirectional(
        bottom: 0,
        end: 0,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: context.colors.surfaceContainerHigh,
            shape: const CircleBorder(),
          ),
          child: SizedBox.square(
            dimension: Space.xxl,
            child: Center(
              child:
                  progress ??
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 16,
                    color: context.colors.onSurface,
                  ),
            ),
          ),
        ),
      ),
    ],
  );
}

String? _imageContentType(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  const pngSignature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (bytes.length >= pngSignature.length &&
      List.generate(
        pngSignature.length,
        (index) => index,
      ).every((index) => bytes[index] == pngSignature[index])) {
    return 'image/png';
  }
  return null;
}
