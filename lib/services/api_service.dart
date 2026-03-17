import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/post.dart';

// Custom exception classes for granular error handling
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class NetworkException extends ApiException {
  NetworkException()
      : super(
            'No internet connection. Please check your network and try again.');
}

class ServerException extends ApiException {
  ServerException(String message, {int? statusCode})
      : super(message, statusCode: statusCode);
}

class DataParseException extends ApiException {
  DataParseException() : super('Failed to parse server response.');
}

class TimeoutException extends ApiException {
  TimeoutException() : super('Request timed out. Please try again.');
}

class ApiService {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // ─── Centralized request handler ────────────────────────────────────────────
  Future<http.Response> _makeRequest(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      return response;
    } on SocketException {
      throw NetworkException();
    } on HttpException {
      throw NetworkException();
    } on FormatException {
      throw DataParseException();
    } on TimeoutException {
      throw TimeoutException();
    }
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    switch (response.statusCode) {
      case 400:
        throw ServerException('Bad request. Please check your input.',
            statusCode: 400);
      case 401:
        throw ServerException('Unauthorized. Please log in again.',
            statusCode: 401);
      case 403:
        throw ServerException('Access denied.', statusCode: 403);
      case 404:
        throw ServerException('Resource not found.', statusCode: 404);
      case 500:
        throw ServerException('Server error. Please try again later.',
            statusCode: 500);
      default:
        throw ServerException(
            'Unexpected error (${response.statusCode}). Please try again.',
            statusCode: response.statusCode);
    }
  }

  // ─── GET all posts ───────────────────────────────────────────────────────────
  Future<List<Post>> getPosts() async {
    final response = await _makeRequest(
        () => _client.get(Uri.parse('$_baseUrl/posts')));

    _checkResponse(response);

    try {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => Post.fromJson(json)).toList();
    } on FormatException {
      throw DataParseException();
    }
  }

  // ─── GET single post ─────────────────────────────────────────────────────────
  Future<Post> getPost(int id) async {
    final response = await _makeRequest(
        () => _client.get(Uri.parse('$_baseUrl/posts/$id')));

    _checkResponse(response);

    try {
      return Post.fromJson(json.decode(response.body));
    } on FormatException {
      throw DataParseException();
    }
  }

  // ─── POST create post ────────────────────────────────────────────────────────
  Future<Post> createPost({required String title, required String body}) async {
    final response = await _makeRequest(
      () => _client.post(
        Uri.parse('$_baseUrl/posts'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: json.encode({'title': title, 'body': body, 'userId': 1}),
      ),
    );

    _checkResponse(response);

    try {
      return Post.fromJson(json.decode(response.body));
    } on FormatException {
      throw DataParseException();
    }
  }

  // ─── PUT update post ─────────────────────────────────────────────────────────
  Future<Post> updatePost(
      {required int id,
      required String title,
      required String body}) async {
    final response = await _makeRequest(
      () => _client.put(
        Uri.parse('$_baseUrl/posts/$id'),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: json.encode({'id': id, 'title': title, 'body': body, 'userId': 1}),
      ),
    );

    _checkResponse(response);

    try {
      return Post.fromJson(json.decode(response.body));
    } on FormatException {
      throw DataParseException();
    }
  }

  // ─── DELETE post ─────────────────────────────────────────────────────────────
  Future<void> deletePost(int id) async {
    final response = await _makeRequest(
        () => _client.delete(Uri.parse('$_baseUrl/posts/$id')));

    _checkResponse(response);
  }

  void dispose() => _client.close();
}
