import 'package:flutter/material.dart';
import 'review_screen.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final List<Map<String, dynamic>> questions;
  final Map<int, String> answers;

  const ResultScreen({
    super.key,
    required this.result,
    required this.questions,
    required this.answers,
  });

  @override
  Widget build(BuildContext context) {
    print("Kết quả nhận được: $result");

    final int totalQuestions = result["total_questions"] is int
        ? result["total_questions"]
        : int.tryParse(result["total_questions"]?.toString() ?? "0") ?? 0;

    final int correctAnswers = result["correct_answers"] is int
        ? result["correct_answers"]
        : int.tryParse(result["correct_answers"]?.toString() ?? "0") ?? 0;

    final double score = result["score"] is double
        ? result["score"]
        : double.tryParse(result["score"]?.toString() ?? "0") ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Kết quả bài thi"),
        backgroundColor: const Color.fromARGB(255, 44, 54, 104),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF42A5F5)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: Center(
        child: Card(
          elevation: 8,
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, color: Colors.amber, size: 60),
                const SizedBox(height: 16),
                Text(
                  "Chúc mừng bạn đã hoàn thành bài thi!",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Text(
                  "Điểm số: ${score.toStringAsFixed(1)}/10",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Số câu đúng: $correctAnswers / $totalQuestions",
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.visibility),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReviewScreen(
                          result: result,
                          questions: questions,
                          answers: answers,
                        ),
                      ),
                    );
                  },
                  label: const Text("Xem chi tiết bài làm"),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.home),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  label: const Text("Về trang chủ"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
