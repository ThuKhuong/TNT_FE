import 'dart:async';
import 'package:flutter/material.dart';
import 'api_service.dart';
import 'result_screen.dart';

class QuestionScreen extends StatefulWidget {
  final int attemptId;
  final List<Map<String, dynamic>> questions;
  final int durationSeconds; // Giờ là giây còn lại thật từ BE

  const QuestionScreen({
    super.key,
    required this.attemptId,
    required this.questions,
    required this.durationSeconds,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen>
    with WidgetsBindingObserver {
  final ApiService api = ApiService();
  late int remainingSeconds;
  Timer? _timer;
  Timer? _autosaveTimer;
  int currentIndex = 0;
  final Map<int, Set<String>> answers = {};
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    remainingSeconds = widget.durationSeconds;
    if (remainingSeconds <= 0) remainingSeconds = 1;

    _startTimer();
    _startAutosave();
  }

  void _startAutosave() {
    _autosaveTimer = Timer.periodic(const Duration(seconds: 60), (timer) async {
      await _autosaveAnswers();
    });
  }

  Future<void> _autosaveAnswers() async {
    // Lưu tất cả đáp án đã chọn lên server
    for (final entry in answers.entries) {
      try {
        // Lưu từng đáp án trong Set
        for (final answer in entry.value) {
          await api.saveAnswer(widget.attemptId, entry.key, answer);
        }
      } catch (e) {
        // Có thể log hoặc bỏ qua lỗi autosave từng câu
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds > 0) {
        setState(() => remainingSeconds--);
      } else {
        _timer?.cancel();
        _submitExam(auto: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Khi app bị tạm dừng hoặc không hoạt động (chuyển app/tab)
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // Gọi API ghi nhận vi phạm
      api.reportViolation(
        widget.attemptId,
        type: "tab_out",
        description: "Sinh viên rời ứng dụng khi đang thi",
      );
    }
  }

  Future<void> _submitExam({bool auto = false}) async {
    if (isSubmitting) return;
    setState(() => isSubmitting = true);

    // Hủy autosave khi nộp bài
    _autosaveTimer?.cancel();
    await _autosaveAnswers();

    try {
      // Show loading dialog
      if (mounted && !auto) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text("Đang nộp bài..."),
              ],
            ),
          ),
        );
      }

      final result = await api.submitExam(widget.attemptId);

      if (!mounted) return;

     
      if (!auto) {
        Navigator.of(context).pop();
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: result,
            questions: widget.questions,
            answers: answers.map(
              (key, value) => MapEntry(key, value.join(', ')),
            ),
          ),
        ),
      );
    } catch (e) {
      setState(() => isSubmitting = false);

      if (!mounted) return;

      // Close loading dialog if it's open
      if (!auto) {
        Navigator.of(context).pop();
      }

      // Show error dialog instead of snackbar for better visibility
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Lỗi nộp bài"),
          content: Text("Chi tiết lỗi: $e"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Đóng"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _submitExam(auto: false); // Retry
              },
              child: const Text("Thử lại"),
            ),
          ],
        ),
      );
    }
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  Widget _buildChoices(Map<String, dynamic> question) {
    final choices = <Map<String, String>>[];

    // Chuyển đổi từ choice_a, choice_b, choice_c, choice_d thành danh sách
    if (question["choice_a"] != null) {
      choices.add({"label": "A", "content": question["choice_a"]});
    }
    if (question["choice_b"] != null) {
      choices.add({"label": "B", "content": question["choice_b"]});
    }
    if (question["choice_c"] != null) {
      choices.add({"label": "C", "content": question["choice_c"]});
    }
    if (question["choice_d"] != null) {
      choices.add({"label": "D", "content": question["choice_d"]});
    }

    return Column(
      children: choices.map((choice) {
        final isSelected = (answers[question["id"]] ?? {}).contains(
          choice["label"],
        );

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.blueAccent : Colors.transparent,
              width: 1.3,
            ),
          ),
          child: CheckboxListTile(
            value: isSelected,
            activeColor: Colors.blueAccent,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    choice["label"]!,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.blueAccent,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    choice["content"]!,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            onChanged: (val) async {
              setState(() {
                // Khởi tạo Set nếu chưa có
                answers[question["id"]] ??= <String>{};

                if (val == true) {
                  answers[question["id"]]!.add(choice["label"]!);
                } else {
                  answers[question["id"]]!.remove(choice["label"]!);
                }
              });

              if (val == true) {
                await api.saveAnswer(
                  widget.attemptId,
                  question["id"],
                  choice["label"]!,
                );
              } else {
                await api.removeAnswer(
                  widget.attemptId,
                  question["id"],
                  choice["label"]!,
                );
              }
            },
          ),
        );
      }).toList(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _autosaveTimer?.cancel();
    // Hủy đăng ký observer
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Kiểm tra tính hợp lệ của dữ liệu
    if (widget.questions.isEmpty || currentIndex >= widget.questions.length) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text("Không có câu hỏi nào để hiển thị"),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Quay lại"),
              ),
            ],
          ),
        ),
      );
    }

    final q = widget.questions[currentIndex];

    return Scaffold(
      backgroundColor: Colors.white, // nền trắng toàn màn hình
      body: SafeArea(
        child: Column(
          children: [
            // Thanh AppBar tùy chỉnh
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.black87,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        "Câu ${currentIndex + 1}/${widget.questions.length}",
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _formatTime(remainingSeconds),
                      style: const TextStyle(
                        color: Colors.blueAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            //  Nội dung câu hỏi
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                constraints: const BoxConstraints(minHeight: 460),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q["question_text"] ??
                            q["text"] ??
                            q["content"] ??
                            "Không có nội dung câu hỏi",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Hiển thị đáp án từ choice_a, choice_b, choice_c, choice_d
                      _buildChoices(q),
                    ],
                  ),
                ),
              ),
            ),

            // Thanh navigator câu hỏi
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: widget.questions.length,
                itemBuilder: (_, i) {
                  final answered = answers.containsKey(
                    widget.questions[i]["id"],
                  );
                  return GestureDetector(
                    onTap: () => setState(() => currentIndex = i),
                    child: Container(
                      width: 28,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: answered ? Colors.green : Colors.white,
                        border: Border.all(
                          color: answered ? Colors.green : Colors.grey,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          "${i + 1}",
                          style: TextStyle(
                            fontSize: 13,
                            color: answered ? Colors.white : Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Nút điều khiển
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (currentIndex > 0)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => currentIndex--),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text("Trước"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color.fromARGB(255, 16, 195, 60),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: const BorderSide(color: Colors.blueAccent),
                      ),
                    ),
                  if (currentIndex < widget.questions.length - 1)
                    ElevatedButton.icon(
                      onPressed: () => setState(() => currentIndex++),
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text("Tiếp"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 16, 195, 60),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  if (currentIndex == widget.questions.length - 1)
                    ElevatedButton.icon(
                      onPressed: () => _submitExam(auto: false),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text("Nộp bài"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 24,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
