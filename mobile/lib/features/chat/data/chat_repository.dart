import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

class ChatRepository {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
    ),
  );
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  final _uuid = const Uuid();

  Future<String> guestId() async {
    var id = await _secure.read(key: 'nova_guest_id');
    if (id == null) {
      id = _uuid.v4();
      await _secure.write(key: 'nova_guest_id', value: id);
    }
    return id;
  }

  Future<List<Map<String, dynamic>>> getChats() async {
    final id = await guestId();
    final response = await _dio.get(
      '/api/chats',
      queryParameters: {'guest_id': id},
    );
    return List<Map<String, dynamic>>.from(response.data['items']);
  }

  Future<Map<String, dynamic>> createChat() async {
    final response = await _dio.post(
      '/api/chats',
      data: {'guest_id': await guestId(), 'title': 'Новый чат'},
    );
    return Map<String, dynamic>.from(response.data);
  }

  Future<List<Map<String, dynamic>>> getMessages(String chatId) async {
    final response = await _dio.get(
      '/api/chats/$chatId',
      queryParameters: {'guest_id': await guestId()},
    );
    return List<Map<String, dynamic>>.from(response.data['messages'] ?? []);
  }

  Stream<String> sendMessage(
    String chatId,
    String message,
    String mode,
  ) async* {
    final response = await _dio.post<ResponseBody>(
      '/api/chats/$chatId/messages/stream',
      data: {'guest_id': await guestId(), 'message': message, 'mode': mode},
      options: Options(
        responseType: ResponseType.stream,
        headers: {'Accept': 'text/event-stream'},
      ),
    );
    final stream = response.data!.stream.cast<List<int>>().transform(
      utf8.decoder,
    );
    var buffer = '';
    await for (final chunk in stream) {
      buffer += chunk;
      while (buffer.contains('\n\n')) {
        final index = buffer.indexOf('\n\n');
        final event = buffer.substring(0, index);
        buffer = buffer.substring(index + 2);
        for (final line in event.split('\n')) {
          if (!line.startsWith('data: ')) continue;
          final data = jsonDecode(line.substring(6)) as Map<String, dynamic>;
          if (data['type'] == 'delta') yield data['content'] as String;
          if (data['type'] == 'error') throw Exception(data['message']);
        }
      }
    }
  }

  Future<void> deleteChat(String chatId) async {
    await _dio.delete(
      '/api/chats/$chatId',
      queryParameters: {'guest_id': await guestId()},
    );
  }
}
