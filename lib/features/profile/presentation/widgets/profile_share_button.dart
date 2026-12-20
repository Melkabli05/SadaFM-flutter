import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

const _profileSharing = MethodChannel('sadafm/profile_sharing');
final _publicId = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

bool canShareProfile(String memberId) => _publicId.hasMatch(memberId);

Future<void> copyProfileLink(BuildContext context, String memberId) async {
  if (!canShareProfile(memberId)) return;
  final link = Uri.https('sadafm.com', '/people/$memberId').toString();
  var copied = false;
  try {
    await Clipboard.setData(ClipboardData(text: link));
    copied = true;
  } on PlatformException {
    // Surface clipboard errors instead of claiming the link was copied.
  } on MissingPluginException {
    // Some preview hosts have no clipboard support.
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        copied
            ? context.l.publicResourceCopied
            : context.l.profileLinkCopyFailed,
      ),
    ),
  );
}

class ProfileShareButton extends StatefulWidget {
  const ProfileShareButton(this.memberId, {super.key});

  final String memberId;

  @override
  State<ProfileShareButton> createState() => _ProfileShareButtonState();
}

class _ProfileShareButtonState extends State<ProfileShareButton> {
  final _anchor = GlobalKey();
  bool _opening = false;

  Future<void> _share() async {
    final memberId = widget.memberId;
    if (_opening || !canShareProfile(memberId)) return;
    setState(() => _opening = true);
    final box = _anchor.currentContext?.findRenderObject();
    final center = box is RenderBox && box.attached && box.hasSize
        ? box.localToGlobal(box.size.center(Offset.zero))
        : null;
    var opened = false;
    try {
      opened =
          await _profileSharing.invokeMethod<bool>('share', {
            'profileId': memberId,
            if (center != null && center.isFinite) ...{
              'anchorX': center.dx,
              'anchorY': center.dy,
            },
          }) ??
          false;
    } on PlatformException {
      // The chooser may not be available on this device.
    } on MissingPluginException {
      // The system share bridge is only present in the native app.
    }
    if (!mounted) return;
    if (!opened && widget.memberId == memberId) {
      await copyProfileLink(context, memberId);
    }
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) => IconButton(
    key: _anchor,
    tooltip: context.l.shareProfile,
    icon: const Icon(Icons.share_outlined),
    onPressed: _opening ? null : _share,
  );
}
