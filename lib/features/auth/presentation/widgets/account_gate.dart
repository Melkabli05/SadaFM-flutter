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
        onCreateAccount: () =>
            ref.read(sessionProvider.notifier).signIn(createAccount: true),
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

/// Keep both starting points above the fold, on the same native auth flow.
class _SignedOutPage extends StatelessWidget {
  const _SignedOutPage({
    required this.configured,
    required this.loading,
    required this.error,
    required this.onSignIn,
    required this.onCreateAccount,
  });

  final bool configured;
  final bool loading;
  final Object? error;
  final VoidCallback onSignIn, onCreateAccount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = SadaAccent.ocean.colors(colors);
    final viewport = MediaQuery.sizeOf(context);
    final sideBySide =
        viewport.width >= SadaBreakpoints.extraCompact &&
        !SadaLayout.stacksForLargeText(context, at: 16);
    final leadWithPreview = configured && sideBySide && viewport.height >= 640;
    final availableHeight =
        viewport.height - MediaQuery.paddingOf(context).vertical;
    final roomy = leadWithPreview && availableHeight >= 700;
    // Let the room artwork grow on tall phones while reserving space for
    // the headline, account buttons and legal links.
    final stageHeight = roomy
        ? (availableHeight - 554).clamp(178.0, 250.0)
        : 58.0;
    const footer = Padding(
      padding: EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.sm),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: Space.xs,
        children: [
          PublicResourceLink(PublicResource.about, asTextButton: true),
          PublicResourceLink(PublicResource.privacy, asTextButton: true),
        ],
      ),
    );
    final signIn = FilledButton(
      key: const ValueKey('account-entry-sign-in'),
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
          ).copyWith(
            shape: SadaShapes.press(
              context,
              rest: sideBySide
                  ? SadaShapes.actionGroupStart
                  : SadaShapes.connectedTop,
            ),
          ),
      onPressed: loading ? null : onSignIn,
      child: Text(context.l.signIn, textAlign: TextAlign.center),
    );
    final create = OutlinedButton(
      key: const ValueKey('account-entry-create'),
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            backgroundColor: colors.surfaceContainerLowest,
            foregroundColor: tone.onContainer,
            side: BorderSide.none,
          ).copyWith(
            shape: SadaShapes.press(
              context,
              rest: sideBySide
                  ? SadaShapes.actionGroupEnd
                  : SadaShapes.connectedBottom,
            ),
          ),
      onPressed: loading ? null : onCreateAccount,
      child: Text(context.l.authCreateAccount, textAlign: TextAlign.center),
    );
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.lg,
                    Space.lg,
                    Space.lg,
                    Space.sm,
                  ),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        spacing: Space.xs,
                        children: [
                          Image.asset(
                            Theme.of(context).brightness == Brightness.dark
                                ? 'assets/brand/mark_dark.png'
                                : 'assets/brand/mark.png',
                            width: 28,
                            height: 24,
                            excludeFromSemantics: true,
                          ),
                          Flexible(
                            child: Text(
                              'SadaFM',
                              style: context.text.brandTitle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.lg),
                      Material(
                        color: tone.container,
                        shape: SadaShapes.expressiveSurface,
                        child: Padding(
                          padding: const EdgeInsets.all(Space.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  context.l.signInTitle,
                                  style:
                                      (sideBySide
                                              ? context.text.headlineMedium
                                              : context.text.headlineSmall)
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            height: 1.16,
                                            color: tone.onContainer,
                                          ),
                                ),
                              ),
                              const SizedBox(height: Space.xs),
                              Text(
                                context.l.signInHint,
                                style: context.text.bodyMedium?.copyWith(
                                  color: tone.onContainer,
                                ),
                              ),
                              if (leadWithPreview) ...[
                                const SizedBox(height: Space.md),
                                _WelcomeRoomPreview(stageHeight: stageHeight),
                              ],
                              const SizedBox(height: Space.md),
                              if (!configured)
                                SadaStatusCue(
                                  icon: Icons.info_outline,
                                  label: context.l.setupPending,
                                )
                              else ...[
                                if (sideBySide)
                                  Row(
                                    spacing: Space.xxs,
                                    children: [
                                      Expanded(child: signIn),
                                      Expanded(child: create),
                                    ],
                                  )
                                else
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: Space.xxs,
                                    children: [signIn, create],
                                  ),
                                if (loading)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: Space.md,
                                    ),
                                    child: LinearProgressIndicator(
                                      semanticsLabel: context.l.authConnecting,
                                    ),
                                  ),
                              ],
                              if (error case final problem?)
                                Padding(
                                  padding: const EdgeInsets.only(top: Space.sm),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      requestMessage(context, problem),
                                      style: TextStyle(color: colors.error),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (configured && !leadWithPreview) ...[
                        const SizedBox(height: Space.sm),
                        const _WelcomeRoomPreview(),
                      ],
                    ],
                  ),
                ),
                if (roomy)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: footer,
                    ),
                  )
                else
                  const SliverToBoxAdapter(child: footer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A bundled example, not a live listing or an unauthenticated room entrance.
class _WelcomeRoomPreview extends StatelessWidget {
  const _WelcomeRoomPreview({this.stageHeight = 58});

  final double stageHeight;
  bool get expanded => stageHeight > 58;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = SadaAccent.lavender.colors(colors);
    return Material(
      key: const ValueKey('welcome-room-preview'),
      color: tone.container,
      shape: SadaShapes.expressiveSurface,
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.md,
          children: [
            Row(
              spacing: Space.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Space.xxs,
                    children: [
                      Text(
                        context.l.welcomeRoomPreview,
                        style: context.text.labelMedium?.copyWith(
                          color: tone.onContainer,
                        ),
                      ),
                      Text(
                        context.l.welcomeRoomTitle,
                        style: context.text.titleLarge?.copyWith(
                          color: tone.onContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(Icons.graphic_eq_rounded, color: tone.ink),
                ),
              ],
            ),
            ExcludeSemantics(
              child: SizedBox(
                key: const ValueKey('welcome-portrait-stage'),
                height: stageHeight,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (expanded)
                      const Positioned.fill(child: _PreviewAudioBackdrop()),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Space.sm,
                      children: [
                        _PreviewPortrait(
                          asset: 'assets/avatars/jilali.jpg',
                          size: expanded ? 64 : 42,
                          shape: MaterialShapeBorder(
                            shape: MaterialShapes.arch,
                          ),
                        ),
                        _PreviewPortrait(
                          asset: 'assets/avatars/nora.jpg',
                          size: expanded ? 110 : 58,
                          shape: MaterialShapeBorder(
                            shape: MaterialShapes.cookie6Sided,
                          ),
                        ),
                        _PreviewPortrait(
                          asset: 'assets/avatars/chadia.jpg',
                          size: expanded ? 68 : 46,
                          shape: MaterialShapeBorder(
                            shape: MaterialShapes.puffy,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.surfaceContainerLowest,
                shape: SadaShapes.connectedBottom,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.sm,
                ),
                child: Row(
                  spacing: Space.sm,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.format_quote_rounded,
                        color: tone.ink,
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        context.l.welcomeRoomPrompt,
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Static audio artwork for the example room. It does not indicate live sound.
class _PreviewAudioBackdrop extends StatelessWidget {
  const _PreviewAudioBackdrop();

  @override
  Widget build(BuildContext context) {
    final tone = SadaAccent.lavender.colors(context.colors);
    return LayoutBuilder(
      builder: (context, bounds) {
        const bars = [
          32.0,
          64.0,
          98.0,
          138.0,
          164.0,
          116.0,
          86.0,
          128.0,
          158.0,
          128.0,
          86.0,
          116.0,
          164.0,
          138.0,
          98.0,
          64.0,
          32.0,
        ];
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final height in bars)
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: tone.ink.withValues(alpha: .11),
                  shape: const StadiumBorder(),
                ),
                child: SizedBox(
                  width: bounds.maxWidth / (bars.length * 1.8),
                  height: height / 178 * bounds.maxHeight,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PreviewPortrait extends StatelessWidget {
  const _PreviewPortrait({
    required this.asset,
    required this.size,
    required this.shape,
  });

  final String asset;
  final double size;
  final ShapeBorder shape;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Material(
      color: context.colors.surfaceContainerLowest,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
    ),
  );
}
