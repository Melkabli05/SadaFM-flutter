import 'dart:async';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

typedef AvatarUpload = Future<void> Function(
  List<int> bytes,
  String contentType,
);

class AvatarUploadControl extends StatefulWidget {
  const AvatarUploadControl({
    required this.upload,
    this.createPicker = ImagePicker.new,
    this.stageOnly = false,
    this.enabled = true,
    super.key,
  });
  final AvatarUpload upload;
  final ImagePicker Function() createPicker;
  final bool stageOnly;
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
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: busy || !widget.enabled ? null : _choose,
    icon: busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.photo_library_outlined),
    label: Text(
      widget.stageOnly
          ? context.l.onboardingPhoto
          : busy
          ? context.l.uploadingAvatar
          : context.l.changeAvatar,
    ),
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
