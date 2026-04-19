import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../providers/quiz_provider.dart';

class QuizResultScreen extends ConsumerWidget {
  final bool isCorrect;

  const QuizResultScreen({super.key, required this.isCorrect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final score = ref.watch(quizScoreProvider);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isCorrect ? Icons.check_circle : Icons.cancel,
                size: 100,
                color: isCorrect ? Colors.green : Colors.red,
              ),
              const SizedBox(height: 20),

              Text(
                isCorrect ? "Correct!" : "Wrong Answer",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              Text("Score: $score"),

              const SizedBox(height: 30),

              ElevatedButton(
                onPressed: () {
                  context.go(AppRoutes.home);
                },
                child: const Text("Continue Reading"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}