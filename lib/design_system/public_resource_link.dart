import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';

enum PublicResource {
  privacy('https://sadafm.com/privacy'),
  about('https://sadafm.com/about');

  const PublicResource(this.url);
  final String url;
}

const _publicResources = MethodChannel('sadafm/public_resources');

/// Visits only SadaFM's public pages without sharing app session data.
class PublicResourceLink extends StatelessWidget {
  const PublicResourceLink(
    this.resource, {
    this.asTextButton = false,
    super.key,
  });

  final PublicResource resource;
  final bool asTextButton;

  Future<void> _open(BuildContext context) async {
    var opened = false;
    try {
      opened =
          await _publicResources.invokeMethod<bool>('open', resource.name) ??
          false;
    } on PlatformException {
      // The OS may have no browser available.
    } on MissingPluginException {
      // The browser bridge is only present in the native app.
    }
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l.publicResourceOpenFailed),
        action: SnackBarAction(
          label: context.l.publicResourceCopy,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: resource.url));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l.publicResourceCopied)),
              );
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (resource) {
      PublicResource.privacy => (
        context.l.publicPrivacyPolicy,
        Icons.policy_outlined,
      ),
      PublicResource.about => (context.l.publicAboutSada, Icons.info_outline),
    };
    return asTextButton
        ? TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => _open(context),
            child: Text(label),
          )
        : ListTile(
            leading: Icon(icon),
            title: Text(label),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => _open(context),
          );
  }
}
