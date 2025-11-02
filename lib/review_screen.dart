import 'package:flutter/material.dart';

class ReviewScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final List<Map<String, dynamic>> questions;
  final Map<int, String> answers;

  const ReviewScreen({
    super.key,
    required this.result,
    required this.questions,
    required this.answers,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Xem lại bài thi"),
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
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: questions.length,
        itemBuilder: (_, i) {
          final q = questions[i];
          final chosen = answers[q["id"]];
          String correct = "";

          // Lấy danh sách đáp án đúng
          if (q["answers"] != null) {
            final correctAnswers = (q["answers"] as List)
                .where((a) => a["is_correct"] == true)
                .map((a) => a["label"])
                .where((label) => label != null && label.toString().isNotEmpty)
                .toList();
            if (correctAnswers.isNotEmpty) {
              correct = correctAnswers.join(", ");
            }
          }
          if (correct.isEmpty && q["correct_choice"] != null) {
            correct = q["correct_choice"];
          }

          // Đánh giá đúng/sai
          String answerStatus = "";
          if (chosen != null && correct.isNotEmpty) {
            final chosenAnswers = chosen
                .split(', ')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet();
            final correctAnswers = correct
                .split(', ')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet();

            final hasWrong = chosenAnswers.difference(correctAnswers).isNotEmpty;
            if (hasWrong) {
              answerStatus = "sai";
            } else if (chosenAnswers.length < correctAnswers.length &&
                chosenAnswers.intersection(correctAnswers).isNotEmpty) {
              answerStatus = "thiếu";
            } else if (chosenAnswers.length == correctAnswers.length &&
                chosenAnswers.difference(correctAnswers).isEmpty) {
              answerStatus = "đúng";
            } else {
              answerStatus = "sai";
            }
          }

          // Icon trạng thái
          IconData icon;
          Color iconColor;
          if (answerStatus == "đúng") {
            icon = Icons.check_circle;
            iconColor = Colors.green;
          } else if (answerStatus == "thiếu") {
            icon = Icons.error_outline;
            iconColor = Colors.orange;
          } else if (chosen == null) {
            icon = Icons.help_outline;
            iconColor = Colors.grey;
          } else {
            icon = Icons.cancel;
            iconColor = Colors.red;
          }

          return Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- CÂU HỎI ---
                  Row(
                    children: [
                      Icon(icon, color: iconColor, size: 26),
                      const SizedBox(width: 8),
                      Text(
                        "Câu ${i + 1}",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q["text"] ?? q["content"] ?? "",
                    style: const TextStyle(fontSize: 16),
                  ),

                  // CÁC ĐÁP ÁN
                  if (q["answers"] != null &&
                      (q["answers"] as List).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    
                    const SizedBox(height: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: (q["answers"] as List).map<Widget>((a) {
                        final label = a["label"] ?? "";
                        final content = a["content"] ?? "";
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            "$label. $content",
                            style: const TextStyle(fontSize: 15),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  // BẠN CHỌN đáp án
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        "Bạn chọn: ",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        chosen ?? "Không chọn",
                        style: TextStyle(
                          color: chosen == null
                              ? Colors.grey
                              : (answerStatus == "đúng"
                                  ? Colors.green
                                  : (answerStatus == "thiếu"
                                      ? Colors.orange
                                      : Colors.red)),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  // ĐÁP ÁN ĐÚNG
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text(
                        "Đáp án đúng: ",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      Text(
                        correct.isEmpty ? "Chưa có" : correct,
                        style: const TextStyle(
                          color: Colors.blueAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  // TRẠNG THÁI
                  const SizedBox(height: 8),
                  Text(
                    chosen == null
                        ? "Bạn chưa chọn đáp án cho câu này."
                        : (answerStatus == "đúng"
                            ? "Bạn trả lời đúng!"
                            : (answerStatus == "thiếu"
                                ? "Bạn trả lời thiếu!"
                                : "Bạn trả lời sai.")),
                    style: TextStyle(
                      color: answerStatus == "đúng"
                          ? Colors.green
                          : (chosen == null
                              ? Colors.grey
                              : (answerStatus == "thiếu"
                                  ? Colors.orange
                                  : Colors.red)),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
