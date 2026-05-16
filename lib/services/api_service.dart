import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'dart:math';
import 'package:http_parser/http_parser.dart';

import 'package:sceptre_app/services/api_service.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.137.1:11000';

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'username': email,
        'password': password,
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Login failed: ${response.body}');
    }
  }

  static Future<VerificationResult> verifyText(
      String token, String content) async {
    final sessionId = _generateSessionId();

    final response = await http.post(
      Uri.parse('$baseUrl/verify'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'content': content,
        'session_id': sessionId,
      },
    );

    if (response.statusCode == 200) {
      return VerificationResult.fromJson(json.decode(response.body));
    } else {
      throw Exception('Verification failed: ${response.body}');
    }
  }

  static Future<VerificationResult> verifyUrl(
      String token, String url) async {
    final sessionId = _generateSessionId();

    final response = await http.post(
      Uri.parse('$baseUrl/verify'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'url': url,
        'session_id': sessionId,
      },
    );

    if (response.statusCode == 200) {
      return VerificationResult.fromJson(json.decode(response.body));
    } else {
      throw Exception('Verification failed: ${response.body}');
    }
  }

  static Future<VerificationResult> verifyFile(
      String token, File file) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/verify'),
    );

    final sessionId = _generateSessionId();

    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
    final typeSplit = mimeType.split('/');

    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', file.path, contentType: MediaType(typeSplit[0], typeSplit[1])));  
    request.fields['session_id'] = sessionId;

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return VerificationResult.fromJson(json.decode(response.body));
    } else {
      throw Exception('Verification failed: ${response.body}');
    }
  }

  static Future<DeepfakeResult> verifyDeepfake(
      String token, File videoFile) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/deepfake'),
    );

    final sessionId = _generateSessionId();

    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', videoFile.path));

    request.fields['session_id'] = sessionId;

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final jsonDecodedResponse = json.decode(response.body);
      return DeepfakeResult(percentage: jsonDecodedResponse['percentage'] ?? 0);
    } else {
      throw Exception('Verification failed: ${response.body}');
    }
  }

  static String _generateSessionId() {
    return Random().nextInt(100000000).toString().padLeft(9, '0');
  }
}

class VerificationResult {
  final String status;
  final String summary;
  final double classificationScore;
  final String classificationLabel;
  final String credibilityAssessment;
  final List<Source> sources;
  final String timestamp;

  VerificationResult({
    required this.status,
    required this.summary,
    required this.classificationScore,
    required this.classificationLabel,
    required this.credibilityAssessment,
    required this.sources,
    required this.timestamp,
  });

  factory VerificationResult.fromJson(Map<String, dynamic> json) {
    return VerificationResult(
      status: json['status'] ?? '',
      summary: json['summary'] ?? '',
      classificationScore: (json['classification_score'] ?? 0).toDouble(),
      classificationLabel: json['classification_label'] ?? '',
      credibilityAssessment: json['credibility_assessment'] ?? 'UNVERIFIABLE',
      sources: (json['sources'] as List<dynamic>?)
              ?.map((s) => Source.fromJson(s))
              .toList() ??
          [],
      timestamp: json['timestamp'] ?? '',
    );
  }
}

class Source {
  final String title;
  final String url;
  final String relevanceScore;

  Source({
    required this.title,
    required this.url,
    required this.relevanceScore,
  });

  factory Source.fromJson(Map<String, dynamic> json) {
    return Source(
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      relevanceScore: json['relevance_score'] ?? '',
    );
  }
}

class DeepfakeResult {
  final int percentage;

  DeepfakeResult({
    required this.percentage,
  });
}