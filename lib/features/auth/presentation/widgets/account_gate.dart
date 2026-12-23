import 'dart:math' as math;

import 'package:sadafm_mobile/design_system/loading_indicator.dart';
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
      loading: () => const Scaffold(
        body: Center(child: SadaLoadingIndicator(showLabel: true)),
      ),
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
class _SignedOutPage extends StatefulWidget {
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
  State<_SignedOutPage> createState() => _SignedOutPageState();
}

class _SignedOutPageState extends State<_SignedOutPage> {
  static const _canvas = Color(0xFF101010);
  final _signInStates = WidgetStatesController();

  @override
  void dispose() {
    _signInStates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = MediaQuery.highContrastOf(context)
        ? SadaTheme.highContrastDark
        : SadaTheme.dark;
    final colors = theme.colorScheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _canvas,
      ),
      child: Theme(
        data: theme.copyWith(
          colorScheme: colors.copyWith(surface: _canvas),
          scaffoldBackgroundColor: _canvas,
        ),
        child: Builder(builder: _buildWelcome),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    final colors = context.colors;
    final reduced = SadaMotion.shouldReduceMotion(context);
    final forward = Directionality.of(context) == TextDirection.rtl
        ? -1.0
        : 1.0;
    final viewport = MediaQuery.sizeOf(context);
    final height = viewport.height - MediaQuery.paddingOf(context).vertical;
    final largeText = SadaLayout.stacksForLargeText(context, at: 16);
    final sideBySide =
        viewport.width >= SadaBreakpoints.extraCompact && !largeText;
    final wide =
        widget.configured &&
        viewport.width >= SadaBreakpoints.expanded &&
        height >= 500 &&
        !SadaLayout.stacksForLargeText(context, at: 16);
    final editorial =
        !wide &&
        widget.configured &&
        viewport.width >= 370 &&
        height >= 690 &&
        MediaQuery.textScalerOf(context).scale(16) <= 17;

    final signIn = FilledButton(
      key: const ValueKey('account-entry-sign-in'),
      statesController: _signInStates,
      style:
          FilledButton.styleFrom(
            minimumSize: editorial
                ? const Size.square(108)
                : Size(48, wide ? 56 : 48),
            fixedSize: editorial ? const Size.square(108) : null,
            sizeVariant: editorial
                ? ButtonSizeVariant.xLarge
                : wide
                ? ButtonSizeVariant.medium
                : ButtonSizeVariant.small,
            shapeVariant: ButtonShapeVariant.round,
            padding: editorial ? EdgeInsets.zero : null,
            textStyle: editorial ? context.text.labelLarge : null,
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
                  : wide
                  ? SadaShapes.pill
                  : sideBySide
                  ? SadaShapes.actionGroupStart
                  : SadaShapes.connectedTop,
            ),
          ),
      onPressed: widget.loading ? null : widget.onSignIn,
      child: editorial
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<Set<WidgetState>>(
                  valueListenable: _signInStates,
                  child: const Icon(Icons.arrow_forward_rounded, size: 28),
                  builder: (context, states, icon) => AnimatedSlide(
                    duration: SadaMotion.duration(context, SadaMotion.fast),
                    curve: SadaMotion.spatialCurve,
                    offset: !reduced && states.contains(WidgetState.pressed)
                        ? Offset(forward * .17, 0)
                        : Offset.zero,
                    child: icon,
                  ),
                ),
                Text(context.l.signIn),
              ],
            )
          : Text(context.l.signIn, textAlign: TextAlign.center),
    );
    final create = FilledButton.tonal(
      key: const ValueKey('account-entry-create'),
      style:
          FilledButton.styleFrom(
            minimumSize: Size(48, editorial || wide ? 56 : 48),
            sizeVariant: editorial || wide
                ? ButtonSizeVariant.medium
                : ButtonSizeVariant.small,
            shapeVariant: ButtonShapeVariant.round,
            tapTargetSize: MaterialTapTargetSize.padded,
            animationDuration: SadaMotion.duration(context, SadaMotion.fast),
            backgroundColor: colors.tertiaryContainer,
            foregroundColor: colors.onTertiaryContainer,
          ).copyWith(
            shape: SadaShapes.press(
              context,
              rest: editorial || wide
                  ? const StadiumBorder()
                  : sideBySide
                  ? SadaShapes.actionGroupEnd
                  : SadaShapes.connectedBottom,
            ),
          ),
      onPressed: widget.loading ? null : widget.onCreateAccount,
      child: Text(context.l.authCreateAccount, textAlign: TextAlign.center),
    );
    final heading = Semantics(
      header: true,
      child: _WelcomeHeading(
        editorial: editorial,
        label: context.l.signInTitle,
        style:
            (editorial || wide
                    ? context.text.displayLarge
                    : largeText
                    ? context.text.headlineMedium
                    : context.text.headlineLarge)
                ?.copyWith(
                  fontSize: editorial
                      ? 58
                      : wide
                      ? 48
                      : null,
                  fontWeight: FontWeight.w900,
                  height: editorial || wide ? 1.12 : null,
                  letterSpacing: editorial ? -.5 : null,
                  color: colors.onSurface,
                ),
      ),
    );
    final intro = Text(
      context.l.signInHint,
      style: context.text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
    );
    final preview = _WelcomeRoomPreview(
      stageHeight: wide
          ? (height - 160).clamp(235.0, 400.0)
          : editorial
          ? (height - 430).clamp(235.0, 428.0)
          : 58,
    );
    final brand = Row(
      spacing: Space.xs,
      children: [
        Image.asset(
          'assets/brand/mark_dark.png',
          width: 34,
          height: 32,
          excludeFromSemantics: true,
        ),
        Flexible(child: Text('SadaFM', style: context.text.brandTitle)),
      ],
    );
    final error = widget.error == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Text(
              requestMessage(context, widget.error!),
              style: TextStyle(color: colors.error),
            ),
          );
    const links = Wrap(
      alignment: WrapAlignment.center,
      children: [
        PublicResourceLink(PublicResource.about, asTextButton: true),
        PublicResourceLink(PublicResource.privacy, asTextButton: true),
      ],
    );
    // Wide windows have room for a focused account task and the supporting
    // illustration side by side; don't stretch phone-sized fields or CTAs.
    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: SadaBreakpoints.contentMaxWidth,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.xl),
                child: Row(
                  key: const ValueKey('welcome-wide-layout'),
                  crossAxisAlignment: CrossAxisAlignment.center,
                  spacing: Space.xl,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: Space.md,
                        children: [
                          brand,
                          heading,
                          intro,
                          const SizedBox(height: Space.xs),
                          signIn,
                          create,
                          if (widget.loading) _EntryProgress(reduced: reduced),
                          ?error,
                          links,
                        ],
                      ),
                    ),
                    Expanded(child: preview),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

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
                      brand,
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
                      if (!largeText || !widget.configured) intro,
                      if (!widget.configured) ...[
                        const SizedBox(height: Space.lg),
                        SadaStatusCue(
                          icon: Icons.info_outline,
                          label: context.l.setupPending,
                        ),
                      ] else ...[
                        const SizedBox(height: Space.lg),
                        if (editorial) ...[
                          if (widget.loading) _EntryProgress(reduced: reduced),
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
                        if (widget.loading && !editorial)
                          _EntryProgress(reduced: reduced),
                        if (largeText) ...[
                          const SizedBox(height: Space.md),
                          intro,
                        ],
                      ],
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: Space.sm),
                          child: error,
                        ),
                      if (widget.configured && !editorial) ...[
                        const SizedBox(height: Space.lg),
                        preview,
                      ],
                    ],
                  ),
                ),
                const SliverToBoxAdapter(child: links),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryProgress extends StatelessWidget {
  const _EntryProgress({required this.reduced});
  final bool reduced;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.sm),
    child: reduced
        ? SadaLoadingIndicator(
            showLabel: true,
            semanticsLabel: context.l.authConnecting,
          )
        : LinearProgressIndicator(semanticsLabel: context.l.authConnecting),
  );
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
              color: context.colors.secondary,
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
              ? const _PortraitCollage()
              : const _CompactPortraits(),
        ),
      ),
    ],
  );
}

/// Move the artwork once, without delaying either account action.
class _WelcomeArtworkEntrance extends StatelessWidget {
  const _WelcomeArtworkEntrance({
    required this.interval,
    required this.lift,
    required this.child,
    super.key,
  });

  final Interval interval;
  final double lift;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (SadaMotion.shouldReduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: SadaMotion.extended,
      curve: interval,
      child: child,
      builder: (context, progress, artwork) => Transform.translate(
        offset: Offset(0, lift * (1 - progress)),
        child: Transform.scale(scale: .92 + .08 * progress, child: artwork),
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
            child: _WelcomeArtworkEntrance(
              key: const ValueKey('welcome-hero-entrance'),
              interval: const Interval(0, .72, curve: SadaMotion.spatialCurve),
              lift: 20,
              child: Transform.rotate(
                angle: .55,
                child: const _PreviewPortrait(
                  asset: 'assets/brand/welcome-conversation.webp',
                  shape: StadiumBorder(),
                  counterRotation: -.55,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: height * .055,
            width: width * .25,
            height: width * .25,
            child: const _WelcomeArtworkEntrance(
              interval: Interval(0.14, 0.86, curve: SadaMotion.spatialCurve),
              lift: 18,
              child: _PreviewPortrait(
                asset: 'assets/avatars/jilali.jpg',
                shape: CircleBorder(),
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: height * .015,
            width: width * .27,
            height: width * .27,
            child: const _WelcomeArtworkEntrance(
              interval: Interval(0.26, 1, curve: SadaMotion.spatialCurve),
              lift: 24,
              child: _PreviewPortrait(
                asset: 'assets/avatars/chadia.jpg',
                shape: CircleBorder(),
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
