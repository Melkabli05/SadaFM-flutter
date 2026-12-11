import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadafm_mobile/design_system/widgets.dart';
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
                    child: Material(
                      color: context.colors.primaryContainer,
                      borderRadius: const BorderRadiusDirectional.only(
                        topStart: Radius.circular(30),
                        topEnd: Radius.circular(30),
                        bottomEnd: Radius.circular(30),
                        bottomStart: Radius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Icon(
                          Icons.spatial_audio_off_rounded,
                          size: 44,
                          color: context.colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text('SadaFM', style: context.text.titleLarge),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      context.l.signInTitle,
                      style: context.text.displaySmall,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    config.configured
                        ? context.l.signInHint
                        : context.l.setupPending,
                    style: context.text.bodyLarge,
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
          ? const OnboardingForm()
          : KeyedSubtree(key: ValueKey(member.id), child: child),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(
          title: const Text('SadaFM'),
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
