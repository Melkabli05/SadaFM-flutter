import 'dart:math' as math;

import 'package:flutter/services.dart';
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

  static const _canvas = Color(0xFF101010);
  static const _dock = Color(0xFF202022);
  static const _accent = Color(0xFFA8C7FA);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark =
        ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: _accent,
          onPrimary: const Color(0xFF101721),
          surface: _canvas,
          onSurface: Colors.white,
          onSurfaceVariant: const Color(0xFFB0AFB3),
          surfaceContainerLowest: _dock,
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _canvas,
      ),
      child: Theme(
        data: theme.copyWith(
          colorScheme: dark,
          scaffoldBackgroundColor: _canvas,
          textTheme: theme.textTheme.apply(
            bodyColor: dark.onSurface,
            displayColor: dark.onSurface,
          ),
        ),
        child: Builder(builder: _buildWelcome),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    final colors = context.colors;
    final viewport = MediaQuery.sizeOf(context);
    final height = viewport.height - MediaQuery.paddingOf(context).vertical;
    final sideBySide =
        viewport.width >= SadaBreakpoints.extraCompact &&
        !SadaLayout.stacksForLargeText(context, at: 16);
    final editorial =
        configured &&
        viewport.width >= 370 &&
        height >= 690 &&
        MediaQuery.textScalerOf(context).scale(16) <= 17;

    final signIn = FilledButton(
      key: const ValueKey('account-entry-sign-in'),
      style:
          FilledButton.styleFrom(
            minimumSize: editorial
                ? const Size.square(108)
                : const Size(48, 48),
            fixedSize: editorial ? const Size.square(108) : null,
            padding: editorial ? EdgeInsets.zero : null,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
          ).copyWith(
            shape: SadaShapes.press(
              context,
              pressed: editorial
                  ? const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(32)),
                    )
                  : SadaShapes.medium,
              rest: editorial
                  ? const CircleBorder()
                  : sideBySide
                  ? SadaShapes.actionGroupStart
                  : SadaShapes.connectedTop,
            ),
          ),
      onPressed: loading ? null : onSignIn,
      child: editorial
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.arrow_forward_rounded, size: 28),
                Text(context.l.signIn),
              ],
            )
          : Text(context.l.signIn, textAlign: TextAlign.center),
    );
    final create = OutlinedButton(
      key: const ValueKey('account-entry-create'),
      style:
          OutlinedButton.styleFrom(
            minimumSize: Size(48, editorial ? 58 : 48),
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            backgroundColor: _dock,
            foregroundColor: colors.onSurface,
            side: BorderSide.none,
          ).copyWith(
            shape: SadaShapes.press(
              context,
              rest: editorial
                  ? const StadiumBorder()
                  : sideBySide
                  ? SadaShapes.actionGroupEnd
                  : SadaShapes.connectedBottom,
            ),
          ),
      onPressed: loading ? null : onCreateAccount,
      child: Text(context.l.authCreateAccount, textAlign: TextAlign.center),
    );
    final heading = Semantics(
      header: true,
      child: _WelcomeHeading(
        editorial: editorial,
        label: context.l.signInTitle,
        style:
            (editorial ? context.text.displayLarge : context.text.headlineLarge)
                ?.copyWith(
                  fontSize: editorial ? 58 : null,
                  fontWeight: FontWeight.w900,
                  height: .98,
                  letterSpacing: editorial ? -3 : null,
                  color: colors.onSurface,
                ),
      ),
    );
    final intro = Text(
      context.l.signInHint,
      style: context.text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
    );
    final preview = _WelcomeRoomPreview(
      stageHeight: editorial ? (height - 430).clamp(235.0, 428.0) : 58,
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        spacing: Space.xs,
                        children: [
                          Image.asset(
                            'assets/brand/mark_dark.png',
                            width: 28,
                            height: 24,
                            color: colors.primary,
                            excludeFromSemantics: true,
                          ),
                          Text('SadaFM', style: context.text.brandTitle),
                        ],
                      ),
                      SizedBox(height: editorial ? 34 : Space.lg),
                      if (editorial)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: Space.sm,
                          children: [
                            Expanded(child: heading),
                            signIn,
                          ],
                        )
                      else
                        heading,
                      const SizedBox(height: Space.sm),
                      intro,
                      if (!configured) ...[
                        const SizedBox(height: Space.lg),
                        SadaStatusCue(
                          icon: Icons.info_outline,
                          label: context.l.setupPending,
                        ),
                      ] else ...[
                        const SizedBox(height: Space.lg),
                        if (editorial) ...[
                          preview,
                          const SizedBox(height: Space.sm),
                          create,
                        ] else if (sideBySide)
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
                      if (configured && !editorial) ...[
                        const SizedBox(height: Space.lg),
                        preview,
                      ],
                    ],
                  ),
                ),
                const SliverToBoxAdapter(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeading extends StatelessWidget {
  const _WelcomeHeading({
    required this.editorial,
    required this.label,
    this.style,
  });

  final bool editorial;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => editorial
      ? FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(label, style: style),
        )
      : Text(label.replaceAll('\n', ' '), style: style);
}

/// Bundled artwork, not a live listing or an unauthenticated room entrance.
class _WelcomeRoomPreview extends StatelessWidget {
  const _WelcomeRoomPreview({required this.stageHeight});

  final double stageHeight;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('welcome-room-preview'),
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Space.xs,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.sm,
        children: [
          Text(
            context.l.welcomeRoomPreview,
            style: context.text.labelMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          Text(context.l.welcomeRoomTitle, style: context.text.titleSmall),
        ],
      ),
      ExcludeSemantics(
        child: SizedBox(
          key: const ValueKey('welcome-portrait-stage'),
          height: stageHeight,
          width: double.infinity,
          child: stageHeight > 58
              ? const _WelcomeArtworkEntrance(child: _PortraitCollage())
              : const _CompactPortraits(),
        ),
      ),
    ],
  );
}

/// Move the artwork once, without delaying either account action.
class _WelcomeArtworkEntrance extends StatelessWidget {
  const _WelcomeArtworkEntrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (SadaMotion.shouldReduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('welcome-artwork-entrance'),
      tween: Tween(begin: 0, end: 1),
      duration: SadaMotion.emphasized,
      curve: SadaMotion.spatialCurve,
      child: child,
      builder: (context, progress, artwork) => Transform.translate(
        offset: Offset(0, 14 * (1 - progress)),
        child: Transform.scale(scale: .94 + .06 * progress, child: artwork),
      ),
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
      return Stack(
        children: [
          PositionedDirectional(
            start: width * .20,
            top: height * .035,
            width: width * .57,
            height: height * .90,
            child: Transform.rotate(
              angle: .55,
              child: const _PreviewPortrait(
                asset: 'assets/brand/welcome-conversation.webp',
                shape: StadiumBorder(),
                counterRotation: -.55,
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: height * .055,
            width: width * .25,
            height: width * .25,
            child: const _PreviewPortrait(
              asset: 'assets/avatars/jilali.jpg',
              shape: CircleBorder(),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: height * .015,
            width: width * .27,
            height: width * .27,
            child: const _PreviewPortrait(
              asset: 'assets/avatars/chadia.jpg',
              shape: CircleBorder(),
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
  const _PreviewPortrait({
    required this.asset,
    required this.shape,
    this.counterRotation = 0,
  });

  final String asset;
  final ShapeBorder shape;
  final double counterRotation;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainerLowest,
    shape: shape,
    clipBehavior: Clip.antiAlias,
    child: counterRotation == 0
        ? _image()
        : LayoutBuilder(
            builder: (context, bounds) {
              // The upright photo must cover the capsule even along its slant.
              final cos = math.cos(counterRotation).abs();
              final sin = math.sin(counterRotation).abs();
              final width = bounds.maxWidth * cos + bounds.maxHeight * sin;
              final height = bounds.maxWidth * sin + bounds.maxHeight * cos;
              return OverflowBox(
                minWidth: width,
                maxWidth: width,
                minHeight: height,
                maxHeight: height,
                child: Transform.rotate(
                  angle: counterRotation,
                  child: _image(),
                ),
              );
            },
          ),
  );

  Widget _image() =>
      Image.asset(asset, fit: BoxFit.cover, excludeFromSemantics: true);
}
