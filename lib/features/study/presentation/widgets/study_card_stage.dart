import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../core/utilities/haptics.dart';
import '../../../flashcards/domain/flashcard.dart';
import '../../domain/study_card_face.dart';
import '../../domain/study_models.dart';
import 'study_face.dart';

/// The study card as a physical object.
///
/// - **Reveal**: a perspective flip driven by a spring (a tap applies force,
///   so it may overshoot a hair and settle). The answer face is built only
///   once the session state says it is revealed.
/// - **Stack**: up to two cards sit behind the current one, matching what
///   is really left in the queue. The next card rises out of the stack.
/// - **Drag**: after reveal, the card follows the finger 1:1 with a slight
///   tilt; release far enough or fast enough to the right for Good, to the
///   left for Again. Before reveal, dragging only rubber-bands. Release
///   hands the finger's velocity to a spring, so a flick keeps its speed.
/// - **Exit**: a graded card leaves in a direction tied to its grade. Cards
///   graded from the keyboard swap instantly (keyboard actions are frequent
///   and should never wait on motion).
///
/// The stage never decides learning state: it reports intents up and
/// renders whatever the controller says is current.
class StudyCardStage extends StatefulWidget {
  const StudyCardStage({
    required this.card,
    required this.index,
    required this.remaining,
    required this.revealed,
    required this.onReveal,
    required this.onGrade,
    this.allowSwipeGrades = true,
    this.typedMatch,
    this.typedDraft = '',
    super.key,
  });

  final Flashcard card;
  final int index;

  /// Cards left including this one.
  final int remaining;
  final bool revealed;
  final VoidCallback onReveal;
  final ValueChanged<RecallGrade> onGrade;
  final bool allowSwipeGrades;
  final bool? typedMatch;
  final String typedDraft;

  @override
  State<StudyCardStage> createState() => StudyCardStageState();
}

class StudyCardStageState extends State<StudyCardStage>
    with TickerProviderStateMixin {
  // 0 = question up, 1 = answer up. Unbounded so a spring may overshoot.
  late final AnimationController _flip = AnimationController.unbounded(
    vsync: this,
    value: widget.revealed ? 1 : 0,
  );
  // Horizontal drag offset in logical pixels.
  late final AnimationController _drag = AnimationController.unbounded(
    vsync: this,
  );
  // Next card rising out of the stack.
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: AppMotion.base,
    value: 1,
  );

  final _exits = <_ExitingCard>[];
  RecallGrade? _pendingExit;
  double _exitVelocity = 0;
  bool _dragging = false;
  bool _pastThreshold = false;
  double _width = 1;
  Timer? _snapBackTimer;

  /// Called by the grade buttons just before grading, so the card leaves
  /// in the grade's direction. Keyboard grading skips this on purpose.
  void prepareExit(RecallGrade grade) {
    _pendingExit = grade;
    _exitVelocity = 0;
  }

  @override
  void didUpdateWidget(StudyCardStage oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(oldWidget);
    final reduced = AppMotion.reduced(context);
    if (old.index != widget.index || old.card.id != widget.card.id) {
      _snapBackTimer?.cancel();
      final grade = _pendingExit;
      if (grade != null && !reduced) {
        _launchExit(old, grade);
      }
      _pendingExit = null;
      _pastThreshold = false;
      _drag.stop();
      _drag.value = 0;
      _flip.stop();
      _flip.value = widget.revealed ? 1 : 0;
      if (grade != null && !reduced) {
        _rise.forward(from: 0);
      } else {
        _rise.value = 1;
      }
      return;
    }
    if (!old.revealed && widget.revealed) {
      Haptics.selection();
      if (reduced) {
        _flip.value = 1;
      } else {
        _flip.animateWith(
          SpringSimulation(
            AppMotion.spring(response: 0.42, dampingRatio: 0.84),
            _flip.value,
            1,
            0,
          ),
        );
      }
    }
  }

  void _launchExit(StudyCardStage old, RecallGrade grade) {
    final controller = AnimationController(
      vsync: this,
      duration: _exitVelocity.abs() > 1200
          ? const Duration(milliseconds: 200)
          : const Duration(milliseconds: 260),
    );
    final exit = _ExitingCard(
      card: old.card,
      grade: grade,
      startDx: _drag.value,
      controller: controller,
      typedMatch: old.typedMatch,
      typedDraft: old.typedDraft,
    );
    setState(() => _exits.add(exit));
    controller.forward().whenCompleteOrCancel(() {
      if (!mounted) {
        return;
      }
      setState(() => _exits.remove(exit));
      controller.dispose();
    });
  }

  @override
  void dispose() {
    _snapBackTimer?.cancel();
    for (final exit in _exits) {
      exit.controller.dispose();
    }
    _flip.dispose();
    _drag.dispose();
    _rise.dispose();
    super.dispose();
  }

  // Gesture: track phase is 1:1 with the finger, release is a spring.
  void _onDragStart(DragStartDetails details) {
    _snapBackTimer?.cancel();
    _drag.stop();
    _dragging = true;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging) {
      return;
    }
    final canGrade = widget.revealed && widget.allowSwipeGrades;
    final raw = _drag.value + details.delta.dx;
    if (canGrade) {
      _drag.value = raw;
      final past = raw.abs() > _width * 0.33;
      if (past != _pastThreshold) {
        _pastThreshold = past;
        if (past) {
          Haptics.medium();
        }
      }
    } else {
      // Not gradable yet: resist progressively instead of stopping dead.
      _rawUnrevealed += details.delta.dx;
      _drag.value = AppMotion.rubberBand(_rawUnrevealed, _width, 0.35);
    }
  }

  double _rawUnrevealed = 0;

  void _onDragEnd(DragEndDetails details) {
    _dragging = false;
    _rawUnrevealed = 0;
    final velocity = details.velocity.pixelsPerSecond.dx;
    final dx = _drag.value;
    final canGrade = widget.revealed && widget.allowSwipeGrades;
    final flicked =
        velocity.abs() > 800 && velocity.sign == dx.sign && dx.abs() > 16;
    if (canGrade && (dx.abs() > _width * 0.33 || flicked)) {
      final grade = dx > 0 ? RecallGrade.good : RecallGrade.again;
      _pendingExit = grade;
      _exitVelocity = velocity;
      Haptics.light();
      widget.onGrade(grade);
      // If the grade is ignored (already in flight) return home.
      _snapBackTimer = Timer(const Duration(milliseconds: 600), _springHome);
      return;
    }
    _springHome(velocity);
  }

  void _springHome([double velocity = 0]) {
    if (!mounted || _dragging || _drag.value == 0) {
      return;
    }
    _pendingExit = null;
    _pastThreshold = false;
    _drag.animateWith(
      SpringSimulation(AppMotion.snapBack, _drag.value, 0, velocity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final brightness = Theme.of(context).brightness;
    final accent = DeckHue.forId(widget.card.deckId).resolve(brightness);
    final reduced = AppMotion.reduced(context);
    final layersBehind = math.min(widget.remaining - 1, 2).clamp(0, 2);

    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = layersBehind; i >= 1; i--)
              Positioned.fill(
                child: _BackLayer(depth: i, colors: colors),
              ),
            Positioned.fill(
              child: _buildFront(context, colors, accent, reduced),
            ),
            for (final exit in _exits)
              Positioned.fill(
                child: IgnorePointer(
                  child: _ExitLayer(
                    exit: exit,
                    width: _width,
                    accent: DeckHue.forId(exit.card.deckId).resolve(brightness),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFront(
    BuildContext context,
    FlashhhColors colors,
    Color accent,
    bool reduced,
  ) {
    final card = widget.card;
    final revealed = widget.revealed;
    final faceText = revealed
        ? StudyCardFace.reveal(card)
        : StudyCardFace.prompt(card);
    final faceLabel = revealed
        ? StudyCardFace.revealLabel(card)
        : StudyCardFace.promptLabel(card);

    final question = StudyFace(
      key: ValueKey('q-${card.id}'),
      card: card,
      answerSide: false,
      accent: accent,
    );
    final answer = revealed
        ? StudyFace(
            key: ValueKey('a-${card.id}'),
            card: card,
            answerSide: true,
            accent: accent,
            typedMatch: widget.typedMatch,
            typedDraft: widget.typedDraft,
          )
        : null;

    final flipping = AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final v = _flip.value;
        if (reduced) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 140),
            child: revealed ? answer : question,
          );
        }
        final angle = v * math.pi;
        final showBack = revealed && v >= 0.5;
        final lift = math.sin(v.clamp(0.0, 1.0) * math.pi);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle)
            ..scaleByDouble(1 + 0.03 * lift, 1 + 0.03 * lift, 1, 1),
          child: _Elevated(
            lift: lift,
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: answer,
                  )
                : question,
          ),
        );
      },
    );

    final rising = AnimatedBuilder(
      animation: _rise,
      child: flipping,
      builder: (context, child) {
        final t = AppMotion.easeOut.transform(_rise.value);
        return Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: Transform.scale(scale: 0.955 + 0.045 * t, child: child),
        );
      },
    );

    final dragged = AnimatedBuilder(
      animation: _drag,
      child: rising,
      builder: (context, child) {
        final dx = _drag.value;
        final progress = (dx.abs() / (_width * 0.33)).clamp(0.0, 1.0);
        final showHint = revealed && widget.allowSwipeGrades && dx.abs() > 4;
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translateByDouble(dx, 0, 0, 1)
            ..rotateZ(dx / _width * 0.18),
          child: Stack(
            children: [
              child!,
              if (showHint)
                Positioned(
                  top: 18,
                  left: dx > 0 ? null : 18,
                  right: dx > 0 ? 18 : null,
                  child: Opacity(
                    opacity: progress,
                    child: _SwipeHint(
                      grade: dx > 0 ? RecallGrade.good : RecallGrade.again,
                      committed: progress >= 1,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );

    return Semantics(
      button: !revealed,
      label: revealed
          ? '$faceLabel: $faceText'
          : 'Show answer. $faceLabel: $faceText',
      excludeSemantics: true,
      onTap: revealed ? null : widget.onReveal,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: revealed ? null : widget.onReveal,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        onHorizontalDragCancel: () => _onDragEnd(DragEndDetails()),
        child: RepaintBoundary(child: dragged),
      ),
    );
  }
}

/// Shadow that deepens as the card lifts mid-flip.
class _Elevated extends StatelessWidget {
  const _Elevated({required this.lift, required this.child});

  final double lift;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(studyCardRadius),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: dark ? 0.45 : 0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: colors.shadow.withValues(
              alpha: (dark ? 0.35 : 0.10) + (dark ? 0.15 : 0.08) * lift,
            ),
            blurRadius: 28 + 24 * lift,
            offset: Offset(0, 14 + 14 * lift),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _BackLayer extends StatelessWidget {
  const _BackLayer({required this.depth, required this.colors});

  final int depth;
  final FlashhhColors colors;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = Color.lerp(
      colors.cardFace,
      colors.canvas,
      dark ? 0.35 * depth : 0.22 * depth,
    )!;
    return ExcludeSemantics(
      child: Transform.translate(
        offset: Offset(0, 14.0 * depth),
        child: Transform.scale(
          scale: 1 - 0.045 * depth,
          alignment: Alignment.bottomCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(studyCardRadius),
              border: Border.all(color: colors.hairline),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExitingCard {
  _ExitingCard({
    required this.card,
    required this.grade,
    required this.startDx,
    required this.controller,
    this.typedMatch,
    this.typedDraft = '',
  });

  final Flashcard card;
  final RecallGrade grade;
  final double startDx;
  final AnimationController controller;
  final bool? typedMatch;
  final String typedDraft;
}

/// A graded card leaving. Direction encodes the decision without judging
/// it: Again tucks back toward the pile on the left (it will return soon),
/// Hard lifts away left, Good slides right, Easy rises furthest away.
class _ExitLayer extends StatelessWidget {
  const _ExitLayer({
    required this.exit,
    required this.width,
    required this.accent,
  });

  final _ExitingCard exit;
  final double width;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final (target, rotation) = switch (exit.grade) {
      RecallGrade.again => (const Offset(-1.15, 0.10), -0.16),
      RecallGrade.hard => (const Offset(-0.95, -0.32), -0.10),
      RecallGrade.good => (const Offset(1.15, 0.06), 0.16),
      RecallGrade.easy => (const Offset(0.85, -0.55), 0.12),
    };
    final face = StudyFace(
      card: exit.card,
      answerSide: true,
      accent: accent,
      typedMatch: exit.typedMatch,
      typedDraft: exit.typedDraft,
    );
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: exit.controller,
        child: face,
        builder: (context, child) {
          final t = AppMotion.easeOut.transform(exit.controller.value);
          final start = Offset(exit.startDx, 0);
          final end = Offset(target.dx * width, target.dy * width);
          final position = Offset.lerp(start, end, t)!;
          final startRotation = exit.startDx / width * 0.18;
          final fade = exit.controller.value < 0.45
              ? 1.0
              : 1 - (exit.controller.value - 0.45) / 0.55;
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..translateByDouble(position.dx, position.dy, 0, 1)
                ..rotateZ(startRotation + (rotation - startRotation) * t)
                ..scaleByDouble(1 - 0.06 * t, 1 - 0.06 * t, 1, 1),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({required this.grade, required this.committed});

  final RecallGrade grade;
  final bool committed;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final color = colors.grade(grade);
    final label = grade == RecallGrade.good ? 'Good' : 'Again';
    return AnimatedScale(
      scale: committed ? 1.06 : 1,
      duration: AppMotion.micro,
      curve: AppMotion.easeOut,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black
                : Colors.white,
          ),
        ),
      ),
    );
  }
}
