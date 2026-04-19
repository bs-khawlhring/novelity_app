import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/quiz_provider.dart';

class QuizScreen extends ConsumerStatefulWidget {
  final String quizId;

  const QuizScreen({super.key, required this.quizId});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int? _selectedIndex;
  bool _answered = false;

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizProvider(widget.quizId));

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        leading: IconButton(
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.close_rounded, color: Colors.white),
        ),
        title: const Text(
          'Quick Quiz',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: quizAsync.when(
        data: (quiz) {
          if (quiz == null) {
            return const Center(
              child: Text('Quiz not found',
                  style: TextStyle(color: Colors.white)),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// 🔥 BADGE
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppTheme.primaryColor,
                        AppTheme.secondaryColor
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.psychology_rounded,
                          color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text('Comprehension Check',
                          style:
                          TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ).animate().fadeIn(),

                const SizedBox(height: 28),

                /// ❓ QUESTION
                Text(
                  quiz.question,
                  style: const TextStyle(
                    fontSize: 22,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                ).animate().fadeIn().slideY(begin: -0.1),

                const SizedBox(height: 40),

                /// 🧠 OPTIONS
                ...quiz.options.asMap().entries.map((entry) {
                  final i = entry.key;
                  final option = entry.value;

                  Color? bgColor;
                  Color? borderColor;
                  IconData? icon;

                  if (_answered) {
                    if (i == quiz.correctIndex) {
                      bgColor = Colors.green.withValues(alpha: 0.15);
                      borderColor = Colors.green;
                      icon = Icons.check_circle;
                    } else if (i == _selectedIndex) {
                      bgColor = Colors.red.withValues(alpha: 0.15);
                      borderColor = Colors.red;
                      icon = Icons.cancel;
                    }
                  } else if (i == _selectedIndex) {
                    bgColor = AppTheme.primaryColor.withValues(alpha: 0.2);
                    borderColor = AppTheme.primaryColor;
                  }

                  return GestureDetector(
                    onTap: _answered
                        ? null
                        : () => setState(() => _selectedIndex = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: bgColor ?? AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                        color:
                          borderColor ?? Colors.white.withValues(alpha: 0.1),
                          width: borderColor != null ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                            child: Text(
                              String.fromCharCode(65 + i),
                              style: const TextStyle(
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(option,
                                style:
                                const TextStyle(color: Colors.white)),
                          ),
                          if (icon != null)
                            Icon(icon,
                                color: i == quiz.correctIndex
                                    ? Colors.green
                                    : Colors.red),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 30),

                /// 💡 EXPLANATION
                if (_answered && quiz.explanation != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      quiz.explanation!,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),

                const SizedBox(height: 30),

                /// 🔘 BUTTON
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedIndex == null
                        ? null
                        : () async {
                      if (!_answered) {
                        setState(() => _answered = true);

                        /// 🔥 SAVE + CHECK
                        final correct = await submitQuizAnswer(
                          ref: ref,
                          quiz: quiz,
                        );

                        /// 🔥 GO RESULT SCREEN
                        Future.delayed(
                          const Duration(milliseconds: 600),
                              () {
                            if (!mounted) return;
                            context.go('/quiz/result/$correct');
                          },
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _answered
                          ? Colors.green
                          : AppTheme.primaryColor,
                      minimumSize: const Size(double.infinity, 56),
                    ),
                    child: Text(
                        _answered ? "Checking..." : "Submit Answer"),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (e, _) => Center(
          child: Text(
            "Error: $e",
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
    );
  }
}
