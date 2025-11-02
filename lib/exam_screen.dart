import 'package:flutter/material.dart';
import 'api_service.dart';
import 'question_screen.dart';
import 'history_screen.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final codeCtrl = TextEditingController();
  final api = ApiService();

  void _startExam() async {
    try {
      final data = await api.startExam(codeCtrl.text);
      print("Data từ API: $data");

      if (data["attempt"] == null ||
          data["exam"] == null ||
          data["exam"]["questions"] == null) {
        throw Exception("Dữ liệu ca thi không hợp lệ");
      }

      final questions = List<Map<String, dynamic>>.from(
        data["exam"]["questions"],
      );

      // Ưu tiên lấy time_remaining (theo giây) từ backend
      final dynamic timeRemainingRaw = data["exam"]["time_remaining"];
      int durationSeconds;

      if (timeRemainingRaw is int) {
        durationSeconds = timeRemainingRaw;
      } else if (timeRemainingRaw is String) {
        durationSeconds = int.tryParse(timeRemainingRaw) ?? 60;
      } else {
        durationSeconds = 60; // fallback nếu BE không gửi
      }

      if (durationSeconds <= 0) {
        throw Exception("Ca thi đã kết thúc hoặc không còn thời gian.");
      }

      if (questions.isEmpty) {
        throw Exception("Ca thi không có câu hỏi nào");
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuestionScreen(
              attemptId: data["attempt"]["id"],
              questions: questions,
              durationSeconds: data["attempt"]["session"]["time_remaining"], // giây thực tế
            ),
          ),
        );
      }
    } catch (e) {
      print("Lỗi khi start exam: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi: ${e.toString()}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Nhập mã ca thi"),
        backgroundColor: Colors.blue,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: "Lịch sử thi",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
          ),
        ],
      ),
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 60),
              const Text(
                "Nhập mã ca thi",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: codeCtrl,
                decoration: InputDecoration(
                  labelText: "Access Code",
                  hintText: "Nhập mã ca thi",
                  prefixIcon: const Icon(Icons.key_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(letterSpacing: 2, fontSize: 18),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _startExam,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Vào thi",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
