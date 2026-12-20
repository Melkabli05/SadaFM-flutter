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
      return _SignedOutPage(
        configured: config.configured,
        loading: config.configured && session.isLoading,
        error: session.error,
        onSignIn: ref.read(sessionProvider.notifier).signIn,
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

/// Native entry follows the public site's brand, hero and footer order.
/// The primary action still uses the platform authentication flow.
class _SignedOutPage extends StatelessWidget {
  const _SignedOutPage({
    required this.configured,
    required this.loading,
    required this.error,
    required this.onSignIn,
  });

  final bool configured;
  final bool loading;
  final Object? error;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Space.lg,
                  Space.md,
                  Space.lg,
                  Space.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Image.asset(
                        Theme.of(context).brightness == Brightness.dark
                            ? 'assets/brand/mark_dark.png'
                            : 'assets/brand/mark.png',
                        width: 28,
                        height: 24,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: Text('SadaFM', style: context.text.brandTitle),
                      ),
                    ],
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Space.lg,
                    Space.lg,
                    Space.lg,
                    Space.sm,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.xl),
                        child: Column(
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                context.l.signInTitle,
                                textAlign: TextAlign.center,
                                style: context.text.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: Space.sm),
                            Text(
                              context.l.signInHint,
                              textAlign: TextAlign.center,
                              style: context.text.bodyLarge?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: Space.md),
                            if (!configured)
                              SadaStatusCue(
                                icon: Icons.info_outline,
                                label: context.l.setupPending,
                              )
                            else if (loading)
                              const LinearProgressIndicator()
                            else
                              FilledButton.icon(
                                onPressed: onSignIn,
                                iconAlignment: IconAlignment.end,
                                icon: const Icon(Icons.arrow_forward),
                                label: Text(context.l.signIn),
                              ),
                            if (error case final problem?)
                              Padding(
                                padding: const EdgeInsets.only(top: Space.sm),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    requestMessage(context, problem),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: context.colors.error,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: Space.xs,
                        children: const [
                          PublicResourceLink(
                            PublicResource.about,
                            asTextButton: true,
                          ),
                          PublicResourceLink(
                            PublicResource.privacy,
                            asTextButton: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
