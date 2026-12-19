import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/theme.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
import 'package:sadafm_mobile/design_system/public_resource_link.dart';
import 'package:sadafm_mobile/design_system/request_feedback.dart';
import 'package:sadafm_mobile/features/auth/presentation/providers/session_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/providers/member_profile_provider.dart';
import 'package:sadafm_mobile/features/profile/presentation/widgets/onboarding_form.dart';

class AccountGate extends ConsumerWidget {
  const AccountGate({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final config = ref.watch(configurationProvider);
    if (!config.configured ||
        session.hasError ||
        session.asData?.value == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(28),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Image.asset(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'assets/brand/mark_dark.png'
                          : 'assets/brand/mark.png',
                      width: 48,
                      height: 40,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Text('SadaFM', style: context.text.brandTitle),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.signInTitle,
                      style: context.text.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (config.configured)
                    Text(context.l.signInHint, style: context.text.bodyLarge)
                  else
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.info_outline),
                      title: Text(context.l.setupPending),
                    ),
                  if (session.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(requestMessage(context, session.error!)),
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (config.configured && session.isLoading)
                    const LinearProgressIndicator()
                  else if (config.configured)
                    FilledButton(
                      onPressed: ref.read(sessionProvider.notifier).signIn,
                      child: Text(context.l.signIn),
                    ),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.xs,
                    children: [
                      if (!config.configured)
                        const PublicResourceLink(
                          PublicResource.about,
                          asTextButton: true,
                        ),
                      const PublicResourceLink(
                        PublicResource.privacy,
                        asTextButton: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final profile = ref.watch(memberProfileProvider);
    return profile.when(
      skipLoadingOnRefresh: false,
      data: (member) => member == null
          ? OnboardingForm(key: ValueKey(session.asData!.value))
          : KeyedSubtree(key: ValueKey(member.id), child: child),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(
          title: const Text('SadaFM'),
          titleTextStyle: context.text.brandTitle,
          actions: [
            IconButton(
              onPressed: ref.read(sessionProvider.notifier).signOut,
              tooltip: context.l.signOut,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: Center(
          child: RequestFeedback(
            error,
            () => ref.invalidate(memberProfileProvider),
          ),
        ),
      ),
    );
  }
}
