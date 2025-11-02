import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiService {
  static String get baseUrl {
    if (kIsWeb) {
      // Chạy trên web browser
      return "http://localhost:3000/api";
    } else if (Platform.isAndroid) {
      // Android emulator
      return "http://10.0.2.2:3000/api";
    } else if (Platform.isIOS) {
      // iOS simulator
      return "http://localhost:3000/api";
    } else {
      // Desktop (Windows, macOS, Linux)
      return "http://localhost:3000/api";
    }
  }

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  Future<void> register(String fullName, String email, String password) async {
    try {
      final res = await _dio.post(
        "/auth/register",
        data: {"full_name": fullName, "email": email, "password": password},
      );

      print("Register success: ${res.data}");
    } on DioException catch (e) {
      throw _handleDioError(e); // đọc message đó và throw lại
    }
  }

  /// Lưu token và set header Authorization
  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("token", token);
    _dio.options.headers["Authorization"] = "Bearer $token";
  }

  /// Lấy token trong SharedPreferences
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  /// LOGIN: lấy token, lưu và set header
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await _dio.post(
        "/auth/login",
        data: {"email": email, "password": password},
      );

      // Nếu login thành công (status 200)
      final token = res.data["token"];
      if (token != null) {
        await setToken(token);
      }
      return Map<String, dynamic>.from(res.data);
    } on DioException catch (e) {
      // Gọi hàm parse lỗi riêng
      throw _handleDioError(e);
    } catch (e) {
      throw "Đã xảy ra lỗi không xác định. Vui lòng thử lại.";
    }
  }

  Future<Map<String, dynamic>> getHistory() async {
    try {
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
      }

      final res = await _dio.get("/student/history");
      final data = res.data;

      List attemptsRaw;
      if (data is Map && data["attempts"] is List) {
        attemptsRaw = List.from(data["attempts"] as List);
      } else if (data is List) {
        attemptsRaw = List.from(data);
      } else {
        attemptsRaw = const [];
      }

      final attempts = attemptsRaw.map((item) {
        final m = (item is Map) ? item : <String, dynamic>{};
        return {
          "exam_name": m["exam_title"],
          "score": m["score"],
          "date": m["submitted_at"] ?? m["started_at"],
        };
      }).toList();

      return {"attempts": attempts};
    } on DioException catch (e) {
      print("getHistory DioException: ${e.message} | ${e.response?.data}");
      throw Exception(_handleDioError(e));
    } catch (e) {
      print("getHistory unexpected error: $e");
      throw Exception("Không thể tải lịch sử thi");
    }
  }

  /// START EXAM
  Future<Map<String, dynamic>> startExam(String code) async {
    try {
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
      }

      final res = await _dio.post(
        "/student/start",
        data: {"access_code": code},
      );
      return Map<String, dynamic>.from(res.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// SAVE ANSWER
  Future<void> saveAnswer(int attemptId, int questionId, String choice) async {
    try {
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
      }

      await _dio.post(
        "/student/answer",
        data: {
          "attempt_id": attemptId,
          "question_id": questionId,
          "chosen_choice": choice,
        },
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// REMOVE ANSWER
  Future<void> removeAnswer(
    int attemptId,
    int questionId,
    String choice,
  ) async {
    try {
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
      }

      await _dio.delete(
        "/student/answer",
        data: {
          "attempt_id": attemptId,
          "question_id": questionId,
          "chosen_choice": choice,
        },
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// SUBMIT EXAM
  Future<Map<String, dynamic>> submitExam(int attemptId) async {
    try {
      // print("🔗 submitExam called with attemptId: $attemptId");
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
        // print("✅ Token set in headers");
      } // else {
      // print("⚠️ No token found");
      // }
      // print("📤 Calling POST /student/submit with data: {attempt_id: $attemptId}");
      final res = await _dio.post(
        "/student/submit",
        data: {"attempt_id": attemptId},
      );
      return Map<String, dynamic>.from(res.data);
    } on DioException catch (e) {
      
      throw _handleDioError(e);
    } catch (e) {
      throw "Lỗi không xác định: $e";
    }
  }

  /// REPORT VIOLATION
  Future<void> reportViolation(
    int attemptId, {
    String type = "tab_out",
    String description = "Sinh viên rời ứng dụng khi đang thi",
  }) async {
    try {
      final token = await getToken();
      if (token != null) {
        _dio.options.headers["Authorization"] = "Bearer $token";
      }

      final res = await _dio.post(
        "/student/log-violation",
        data: {
          "attempt_id": attemptId,
          "type": type,
          "description": description,
        },
      );
      // Optional debug log
      // ignore: avoid_print
    } on DioException catch (e) {
      // ignore: avoid_print
      print("reportViolation error: ${e.message} | ${e.response?.data}");
      // Don't throw to avoid breaking user flow; silently log
    } catch (e) {
      // ignore: avoid_print
      print("reportViolation general error: $e");
    }
  }

  /// ---- HÀM XỬ LÝ LỖI DIO ----
  String _handleDioError(DioException e) {
    // Nếu server có phản hồi (ví dụ 400, 401, 500)
    if (e.response != null) {
      final data = e.response?.data;

      // Nếu backend gửi { message: "..." }
      if (data is Map && data['message'] != null) {
        return data['message'];
      }

      // Nếu không có message cụ thể, hiển thị theo mã lỗi
      switch (e.response?.statusCode) {
        case 400:
        case 401:
          return "Thông tin đăng nhập không hợp lệ.";
        case 403:
          return "Bạn không có quyền truy cập.";
        case 404:
          return "Không tìm thấy tài nguyên trên máy chủ.";
        case 500:
          return "Lỗi máy chủ. Vui lòng thử lại sau.";
        default:
          return "Lỗi ${e.response?.statusCode ?? 'không xác định'} từ máy chủ.";
      }
    }

    // Nếu không có phản hồi từ server (timeout, network error, ...)
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
        return "Kết nối đến máy chủ quá lâu. Kiểm tra mạng và thử lại.";
      case DioExceptionType.connectionError:
        return "Không thể kết nối đến máy chủ. Vui lòng kiểm tra mạng.";
      default:
        return "Đã xảy ra lỗi không xác định. Vui lòng thử lại.";
    }
  }

  // Getter để test API connection
  Dio get dio => _dio;
}
