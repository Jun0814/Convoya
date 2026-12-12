import 'dart:convert';

import 'package:http/http.dart' as http;

class Api {
  static const base = 'https://convoya-qi1z.onrender.com/';
  static String? token;

  static Future<Map<String, dynamic>> get(String path) {
    return _send('GET', path);
  }

  static Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic> body = const {},
  ]) {
    return _send('POST', path, body);
  }

  static Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) {
    return _send('PATCH', path, body);
  }

  static Future<Map<String, dynamic>> delete(
    String path, [
    Map<String, dynamic> body = const {},
  ]) {
    return _send('DELETE', path, body);
  }

  static Future<String> uploadPhoto(String filePath) async {
    final request = http.MultipartRequest('POST', Uri.parse('$base/api/photos'));
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(await http.MultipartFile.fromPath('photo', filePath));
    final client = http.Client();
    late final String text;
    late final int status;
    try {
      final streamed = await client.send(request);
      status = streamed.statusCode;
      text = await streamed.stream.bytesToString();
    } catch (_) {
      throw ApiException('Cannot reach the server. Start it with npm start.');
    } finally {
      client.close();
    }
    final data = text.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
    if (status >= 400) {
      throw ApiException(data['message'] as String? ?? 'Could not upload the photo.');
    }
    return data['url'] as String;
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final response = http.Request(method, Uri.parse('$base$path'))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body ?? {});
    if (token != null) {
      response.headers['Authorization'] = 'Bearer $token';
    }
    final client = http.Client();
    late final String text;
    late final int status;
    try {
      final streamed = await client.send(response);
      status = streamed.statusCode;
      text = await streamed.stream.bytesToString();
    } catch (_) {
      throw ApiException('Cannot reach the server. Start it with npm start.');
    } finally {
      client.close();
    }
    final data = text.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(text) as Map<String, dynamic>;
    if (status >= 400) {
      throw ApiException(data['message'] as String? ?? 'Request failed.');
    }
    return data;
  }
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
}
