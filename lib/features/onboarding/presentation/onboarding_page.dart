import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/configuration/app_info.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/deck_stack.dart';
import '../../../core/widgets/empty_state_view.dart';
import 'onboarding_controller.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  var _index = 0;
  var _saving = false;

  static const _pages = [
    _OnboardingCopy(
      icon: Icons.style_outlined,
      title: 'A calmer way to remember',
      message: 'Flashhh is a home for the decks you want to learn.',
    ),
    _OnboardingCopy(
      icon: Icons.cloud_off_outlined,
      title: 'Study without a connection',
      message: 'Decks, cards, and review history stay on this device.',
    ),
    _OnboardingCopy(
      icon: Icons.fact_check_outlined,
      title: 'You stay in control',
      message:
          'Cards drafted from your PDFs or notes stay drafts until you '
          'review and save them.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  const FlashMark(size: 30),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    AppInfo.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppTypography.display,
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    label: 'Step ${_index + 1} of ${_pages.length}',
                    excludeSemantics: true,
                    child: _PageDots(count: _pages.length, index: _index),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final item = _pages[index];
                    return Semantics(
                      label: 'Step ${index + 1} of ${_pages.length}',
                      child: _OnboardingBody(copy: item, index: index),
                    );
                  },
                ),
              ),
              Row(
                children: [
                  AnimatedOpacity(
                    opacity: _index > 0 ? 1 : 0,
                    duration: AppMotion.of(context, AppMotion.fast),
                    child: IgnorePointer(
                      ignoring: _index == 0,
                      child: TextButton(
                        onPressed: _saving || _index == 0 ? null : _back,
                        child: const Text('Back'),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : () => _forward(last),
                      child: Text(last ? 'Get started' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _back() {
    unawaited(
      _controller.previousPage(
        duration: AppMotion.of(context, AppMotion.page),
        curve: AppMotion.drawer,
      ),
    );
  }

  Future<void> _forward(bool last) async {
    if (!last) {
      await _controller.nextPage(
        duration: AppMotion.of(context, AppMotion.page),
        curve: AppMotion.drawer,
      );
      return;
    }
    setState(() => _saving = true);
    final saved = await ref
        .read(onboardingControllerProvider.notifier)
        .complete();
    if (mounted) {
      setState(() => _saving = false);
    }
    if (!mounted || saved) {
      return;
    }
    final error = ref.read(onboardingControllerProvider).error;
    final message = error == null
        ? 'Flashhh could not save that choice. Try again.'
        : failureFor(error).message;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _OnboardingCopy {
  const _OnboardingCopy({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.base),
            curve: AppMotion.easeOut,
            margin: const EdgeInsets.only(left: 6),
            width: i == index ? 20 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? primary : colors.hairline,
              borderRadius: AppRadius.borderPill,
            ),
          ),
      ],
    );
  }
}

class _OnboardingBody extends StatelessWidget {
  const _OnboardingBody({required this.copy, required this.index});

  final _OnboardingCopy copy;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final art = switch (index) {
      0 => SizedBox(
        height: 190,
        width: 260,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              left: 0,
              bottom: 0,
              child: Transform(
                transform: Matrix4.rotationZ(-0.12),
                alignment: Alignment.bottomCenter,
                child: const DeckStack(
                  deckId: 'onboard-a',
                  cardCount: 3,
                  width: 96,
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Transform(
                transform: Matrix4.rotationZ(0.12),
                alignment: Alignment.bottomCenter,
                child: const DeckStack(
                  deckId: 'onboard-c',
                  cardCount: 3,
                  width: 96,
                ),
              ),
            ),
            const DeckStack(deckId: 'onboard-b', cardCount: 3, width: 112),
          ],
        ),
      ),
      1 => StateGlyph(icon: copy.icon, color: colors.good),
      _ => StateGlyph(icon: copy.icon, color: colors.spark),
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: ExcludeSemantics(child: art)),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(copy.title, style: theme.textTheme.headlineMedium),
              ),
              const SizedBox(height: AppSpacing.smd),
              Text(copy.message, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
