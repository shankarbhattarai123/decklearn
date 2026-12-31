import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/quiz/answer_checker.dart';
import '../../domain/quiz/question_generator.dart';
import '../common/shimmer_loading.dart';
import 'quiz_controller.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, this.initialTopicId});

  final int? initialTopicId;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final TextEditingController _typingController = TextEditingController();

  @override
  void dispose() {
    _typingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seedInit = ref.watch(seedInitProvider);
    if (seedInit.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const QuizShimmer(),
      );
    }

    final quizAsync = ref.watch(quizProvider(widget.initialTopicId));

    return quizAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const QuizShimmer(),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: Center(child: Text('Error loading quiz: $err')),
      ),
      data: (quiz) {
        if (quiz == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Quiz')),
            body: const Center(
              child: Text('No deck available. Import a PDF to take a quiz.'),
            ),
          );
        }

        final notifier = ref.read(quizProvider(widget.initialTopicId).notifier);

        return Scaffold(
          appBar: AppBar(
            title: Text(switch (quiz.phase) {
              QuizPhase.setup => 'Quiz',
              QuizPhase.playing =>
                'Question ${quiz.currentIndex + 1} / ${quiz.questions.length}',
              QuizPhase.summary => 'Quiz Summary',
            }),
          ),
          body: SafeArea(
            child: switch (quiz.phase) {
              QuizPhase.setup => _QuizSetupView(
                  quiz: quiz,
                  onTypeChanged: notifier.setQuizType,
                  onTopicChanged: notifier.setTopicId,
                  onLengthChanged: notifier.setLength,
                  onStart: () {
                    _typingController.clear();
                    return notifier.startQuiz();
                  },
                ),
              QuizPhase.playing => _QuizPlayingView(
                  quiz: quiz,
                  typingController: _typingController,
                  onSpeak: (text) {
                    final rate =
                        ref.read(appSettingsProvider).value?.ttsRate ?? 1.0;
                    ref.read(ttsServiceProvider).toggleSpeak(
                          text,
                          locale: quiz.schema.ttsLocale,
                          rate: rate,
                        );
                  },
                  onSubmit: notifier.submitAnswer,
                  onNext: () {
                    _typingController.clear();
                    return notifier.nextQuestion();
                  },
                ),
              QuizPhase.summary => _QuizSummaryView(
                  quiz: quiz,
                  onRetryMistakes: () {
                    _typingController.clear();
                    return notifier.retryMistakes();
                  },
                  onNewQuiz: notifier.resetToSetup,
                  onDone: () => context.pop(),
                ),
            },
          ),
        );
      },
    );
  }
}

class _QuizSetupView extends StatelessWidget {
  const _QuizSetupView({
    required this.quiz,
    required this.onTypeChanged,
    required this.onTopicChanged,
    required this.onLengthChanged,
    required this.onStart,
  });

  final QuizState quiz;
  final ValueChanged<QuizType> onTypeChanged;
  final ValueChanged<int?> onTopicChanged;
  final ValueChanged<int> onLengthChanged;
  final Future<void> Function() onStart;

  List<QuizType> get _availableTypes => [
        QuizType.mcqForward,
        QuizType.mcqReverse,
        QuizType.dynamicSentences,
        QuizType.typing,
        if (quiz.schema.hasArticle) QuizType.article,
        if (quiz.schema.hasPlural) QuizType.plural,
        QuizType.mixedTest,
      ];

  String _labelForType(QuizType type) => switch (type) {
        QuizType.mcqForward =>
          'MCQ (${quiz.schema.frontLabel} → ${quiz.schema.backLabel})',
        QuizType.mcqReverse =>
          'MCQ (${quiz.schema.backLabel} → ${quiz.schema.frontLabel})',
        QuizType.dynamicSentences => 'Unlimited Sentences (Live)',
        QuizType.typing => 'Typing (${quiz.schema.frontLabel})',
        QuizType.article => 'Article Quiz',
        QuizType.plural => 'Plural Quiz',
        QuizType.mixedTest => 'Mixed Test',
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const lengths = [5, 10, 20, 30, QuizState.lengthAll];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Quiz Type', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in _availableTypes)
              ChoiceChip(
                label: Text(_labelForType(type)),
                selected: quiz.selectedType == type,
                onSelected: (_) => onTypeChanged(type),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Topic', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButtonFormField<int?>(
          initialValue: quiz.selectedTopicId,
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All topics'),
            ),
            for (final Topic t in quiz.topics)
              DropdownMenuItem<int?>(
                value: t.id,
                child: Text(t.title, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onTopicChanged,
        ),
        const SizedBox(height: 20),
        Text('Length', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final len in lengths)
              ChoiceChip(
                label: Text(len == QuizState.lengthAll ? 'All' : '$len'),
                selected: quiz.selectedLength == len,
                onSelected: (_) => onLengthChanged(len),
              ),
          ],
        ),
        if (quiz.errorMessage != null) ...[
          const SizedBox(height: 16),
          Text(
            quiz.errorMessage!,
            style: textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: quiz.isBusy ? null : onStart,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Quiz'),
          ),
        ),
      ],
    );
  }
}

class _QuizPlayingView extends StatelessWidget {
  const _QuizPlayingView({
    required this.quiz,
    required this.typingController,
    required this.onSpeak,
    required this.onSubmit,
    required this.onNext,
  });

  final QuizState quiz;
  final TextEditingController typingController;
  final ValueChanged<String> onSpeak;
  final Future<void> Function(String) onSubmit;
  final Future<void> Function() onNext;

  @override
  Widget build(BuildContext context) {
    final question = quiz.currentQuestion!;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final progress = (quiz.currentIndex + (quiz.hasAnsweredCurrent ? 1 : 0)) /
        quiz.questions.length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 6),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    question.type.displayName,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    question.prompt,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (question.promptSubtitle != null &&
                      question.promptSubtitle!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      question.promptSubtitle!,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (question.type == QuizType.mcqForward ||
                      question.type == QuizType.article ||
                      question.type == QuizType.plural ||
                      quiz.hasAnsweredCurrent) ...[
                    const SizedBox(height: 8),
                    IconButton.filledTonal(
                      tooltip: 'Listen',
                      onPressed: () => onSpeak(question.item.displayFront),
                      icon: const Icon(Icons.volume_up_rounded),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (question.isTyping) ...[
            TextField(
              controller: typingController,
              enabled: !quiz.hasAnsweredCurrent && !quiz.isBusy,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Your answer',
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (value) {
                if (!quiz.hasAnsweredCurrent) {
                  onSubmit(value);
                }
              },
            ),
            const SizedBox(height: 12),
            if (!quiz.hasAnsweredCurrent)
              FilledButton(
                onPressed:
                    quiz.isBusy ? null : () => onSubmit(typingController.text),
                child: const Text('Check Answer'),
              ),
          ] else
            Expanded(
              child: ListView.separated(
                itemCount: question.options.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final option = question.options[index];
                  final isSelected = quiz.selectedOption == option;
                  final isCorrectOption = option.trim().toLowerCase() ==
                      question.correctAnswer.trim().toLowerCase();

                  final Color bgColor;
                  final Color fgColor;
                  final Color borderColor;
                  if (quiz.hasAnsweredCurrent) {
                    if (isCorrectOption) {
                      bgColor = colorScheme.secondary;
                      fgColor = Colors.white;
                      borderColor = colorScheme.secondary;
                    } else if (isSelected) {
                      bgColor = colorScheme.error;
                      fgColor = Colors.white;
                      borderColor = colorScheme.error;
                    } else {
                      bgColor = colorScheme.surfaceContainer;
                      fgColor = colorScheme.onSurfaceVariant;
                      borderColor = colorScheme.outlineVariant;
                    }
                  } else {
                    bgColor = colorScheme.surfaceContainer;
                    fgColor = colorScheme.onSurface;
                    borderColor = colorScheme.outlineVariant;
                  }

                  return FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: bgColor,
                      foregroundColor: fgColor,
                      disabledBackgroundColor: bgColor,
                      disabledForegroundColor: fgColor,
                      side: BorderSide(color: borderColor),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                    ),
                    onPressed: quiz.hasAnsweredCurrent || quiz.isBusy
                        ? null
                        : () => onSubmit(option),
                    child: Text(
                      option,
                      style: textTheme.bodyLarge?.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          if (quiz.hasAnsweredCurrent) ...[
            const SizedBox(height: 12),
            _FeedbackBanner(result: quiz.lastResult!),
            if (question.explanation != null &&
                question.explanation!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            question.ruleTitle ?? 'Sentence Grammar Rule',
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (question.structure != null &&
                        question.structure!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          question.structure!,
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      question.explanation!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: quiz.isBusy ? null : onNext,
              child: Text(
                quiz.currentIndex + 1 >= quiz.questions.length
                    ? 'Finish Quiz'
                    : 'Next Question',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({required this.result});

  final AnswerCheckResult result;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;
    final IconData icon;

    if (result.correct) {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
      icon = Icons.check_circle_outline;
    } else if (result.almost) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
      icon = Icons.info_outline;
    } else {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
      icon = Icons.cancel_outlined;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              result.feedback,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizSummaryView extends StatelessWidget {
  const _QuizSummaryView({
    required this.quiz,
    required this.onRetryMistakes,
    required this.onNewQuiz,
    required this.onDone,
  });

  final QuizState quiz;
  final Future<void> Function() onRetryMistakes;
  final VoidCallback onNewQuiz;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final total = quiz.questions.length;
    final accuracy =
        total == 0 ? 0 : ((quiz.correctCount / total) * 100).round();
    final seconds = quiz.elapsed.inSeconds;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  '${quiz.correctCount} / $total',
                  style: textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text('$accuracy% accuracy · ${seconds}s'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (quiz.mistakes.isNotEmpty) ...[
          Text('Mistakes (${quiz.mistakes.length})', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final m in quiz.mistakes)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(m.question.prompt),
                subtitle: Text(
                  'Your answer: ${m.userAnswer.isEmpty ? "(blank)" : m.userAnswer}\nExpected: ${m.expectedAnswer}',
                ),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetryMistakes,
            icon: const Icon(Icons.replay),
            label: const Text('Retry Mistakes'),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onNewQuiz,
                child: const Text('New Quiz'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.tonal(
                onPressed: onDone,
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
