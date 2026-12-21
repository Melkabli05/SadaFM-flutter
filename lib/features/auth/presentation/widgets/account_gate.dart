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
    final height = viewport.height - MediaQuery.paddingOf(context).vertical;
    final leadWithPreview = configured && sideBySide && height >= 620;
    final roomy = leadWithPreview && height >= 700;
    final stageHeight = roomy ? (height - 570).clamp(160.0, 278.0) : 58.0;
    final heading = sideBySide
        ? context.text.displayMedium
        : context.text.headlineSmall;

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
            backgroundColor: tone.container,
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
                      SizedBox(height: roomy ? Space.xxl : Space.md),
                      Semantics(
                        header: true,
                        child: Text(
                          context.l.signInTitle,
                          style: heading?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.08,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                      Text(
                        context.l.signInHint,
                        style: context.text.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (leadWithPreview) ...[
                        const SizedBox(height: Space.lg),
                        _WelcomeRoomPreview(stageHeight: stageHeight),
                      ],
                      const SizedBox(height: Space.lg),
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: Space.xxs,
                            children: [signIn, create],
                          ),
                        if (loading)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.md),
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
                      if (configured && !leadWithPreview) ...[
                        const SizedBox(height: Space.lg),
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
    return Column(
      key: const ValueKey('welcome-room-preview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.sm,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.sm,
          children: [
            Text(
              context.l.welcomeRoomPreview,
              style: context.text.labelMedium?.copyWith(color: tone.ink),
            ),
            Text(context.l.welcomeRoomTitle, style: context.text.titleSmall),
          ],
        ),
        ExcludeSemantics(
          child: SizedBox(
            key: const ValueKey('welcome-portrait-stage'),
            height: stageHeight,
            width: double.infinity,
            child: expanded
                ? const _PortraitCollage()
                : const _CompactPortraits(),
          ),
        ),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: tone.container,
            shape: SadaShapes.actionGroupStart,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.sm,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.format_quote_rounded,
                    color: tone.ink,
                    size: 20,
                  ),
                ),
                Flexible(
                  child: Text(
                    context.l.welcomeRoomPrompt,
                    style: context.text.bodyMedium?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PortraitCollage extends StatelessWidget {
  const _PortraitCollage();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.maxWidth;
      final height = bounds.maxHeight;
      final tone = SadaAccent.ocean.colors(context.colors);
      return Stack(
        children: [
          PositionedDirectional(
            start: width * .20,
            top: height * .08,
            width: width * .62,
            height: height * .84,
            child: Transform.rotate(
              angle: -.24,
              child: const _PreviewPortrait(
                asset: 'assets/avatars/nora.jpg',
                shape: StadiumBorder(),
              ),
            ),
          ),
          PositionedDirectional(
            start: width * .015,
            top: height * .14,
            width: width * .23,
            height: width * .23,
            child: _PreviewPortrait(
              asset: 'assets/avatars/jilali.jpg',
              shape: MaterialShapeBorder(shape: MaterialShapes.arch),
            ),
          ),
          PositionedDirectional(
            end: width * .015,
            bottom: height * .06,
            width: width * .24,
            height: width * .24,
            child: _PreviewPortrait(
              asset: 'assets/avatars/chadia.jpg',
              shape: MaterialShapeBorder(shape: MaterialShapes.puffy),
            ),
          ),
          PositionedDirectional(
            end: width * .055,
            top: height * .05,
            child: Material(
              color: tone.container,
              shape: SadaShapes.voiceGlyph,
              child: SizedBox.square(
                dimension: Space.xxxl,
                child: Icon(
                  Icons.graphic_eq_rounded,
                  color: tone.onContainer,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _CompactPortraits extends StatelessWidget {
  const _CompactPortraits();

  @override
  Widget build(BuildContext context) => Row(
    spacing: Space.sm,
    children: [
      SizedBox.square(
        dimension: 42,
        child: _PreviewPortrait(
          asset: 'assets/avatars/jilali.jpg',
          shape: MaterialShapeBorder(shape: MaterialShapes.arch),
        ),
      ),
      SizedBox.square(
        dimension: 54,
        child: _PreviewPortrait(
          asset: 'assets/avatars/nora.jpg',
          shape: MaterialShapeBorder(shape: MaterialShapes.cookie6Sided),
        ),
      ),
      SizedBox.square(
        dimension: 46,
        child: _PreviewPortrait(
          asset: 'assets/avatars/chadia.jpg',
          shape: MaterialShapeBorder(shape: MaterialShapes.puffy),
        ),
      ),
    ],
  );
}

class _PreviewPortrait extends StatelessWidget {
  const _PreviewPortrait({required this.asset, required this.shape});

  final String asset;
  final ShapeBorder shape;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLowest,
    shape: shape,
    clipBehavior: Clip.antiAlias,
    child: Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true),
  );
}
