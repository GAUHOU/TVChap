import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({HttpClient? httpClient})
    : _httpClient = httpClient ?? HttpClient();

  final HttpClient _httpClient;

  String resolveMediaUrl(String sourceUrl) {
    final source = Uri.tryParse(sourceUrl.trim());
    if (source == null) return sourceUrl;

    final base = Uri.parse(AppConfig.apiBaseUrl);
    final host = source.host.toLowerCase();
    final isLocalHost = const {
      'localhost',
      '127.0.0.1',
      '0.0.0.0',
      '::1',
    }.contains(host);
    if (source.hasScheme && source.hasAuthority && !isLocalHost) {
      return sourceUrl;
    }

    var path = source.path;
    if (!path.startsWith('/')) path = '/$path';
    if (!path.startsWith('${base.path}/') && path != base.path) {
      path = '${base.path}$path';
    }
    return base
        .replace(
          path: path,
          query: source.hasQuery ? source.query : null,
          fragment: source.hasFragment ? source.fragment : null,
        )
        .toString();
  }

  Future<dynamic> post(
    String path, {
    required Map<String, dynamic> body,
    String? bearerToken,
  }) async {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: base.queryParameters,
    );

    try {
      final request = await _httpClient
          .postUrl(uri)
          .timeout(const Duration(seconds: 12));
      request.headers
        ..set(HttpHeaders.acceptHeader, ContentType.json.mimeType)
        ..set(HttpHeaders.contentTypeHeader, ContentType.json.mimeType);
      if (bearerToken != null && bearerToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $bearerToken',
        );
      }
      request.write(jsonEncode(body));
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _errorMessage(responseBody, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return responseBody.isEmpty ? null : jsonDecode(responseBody);
    } on SocketException {
      throw const ApiException(
        'Impossible de joindre TVChap. Vérifiez votre connexion.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on FormatException {
      throw const ApiException('La réponse du serveur est invalide.');
    }
  }

  Future<dynamic> get(
    String path, {
    Map<String, String?> query = const {},
    String? bearerToken,
  }) async {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: {
        ...base.queryParameters,
        ...query.map((key, value) => MapEntry(key, value)),
      }..removeWhere((_, value) => value == null || value.isEmpty),
    );

    try {
      final request = await _httpClient
          .getUrl(uri)
          .timeout(const Duration(seconds: 12));
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
      if (bearerToken != null && bearerToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $bearerToken',
        );
      }
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _errorMessage(body, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return body.isEmpty ? null : jsonDecode(body);
    } on SocketException {
      throw const ApiException(
        'Impossible de joindre TVChap. Vérifiez votre connexion.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on FormatException {
      throw const ApiException('La réponse du serveur est invalide.');
    }
  }

  Future<dynamic> patch(
    String path, {
    required Map<String, dynamic> body,
    String? bearerToken,
  }) async {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: base.queryParameters,
    );

    try {
      final request = await _httpClient
          .patchUrl(uri)
          .timeout(const Duration(seconds: 12));
      request.headers
        ..set(HttpHeaders.acceptHeader, ContentType.json.mimeType)
        ..set(HttpHeaders.contentTypeHeader, ContentType.json.mimeType);
      if (bearerToken != null && bearerToken.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $bearerToken',
        );
      }
      request.write(jsonEncode(body));
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _errorMessage(responseBody, response.statusCode),
          statusCode: response.statusCode,
        );
      }
      return responseBody.isEmpty ? null : jsonDecode(responseBody);
    } on SocketException {
      throw const ApiException(
        'Impossible de joindre TVChap. Vérifiez votre connexion.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on FormatException {
      throw const ApiException('La réponse du serveur est invalide.');
    }
  }

  Future<dynamic> put(
    String path, {
    required Map<String, dynamic> body,
    String? bearerToken,
  }) => _sendWithBody(
    path,
    body: body,
    bearerToken: bearerToken,
    method: 'PUT',
  );

  Future<dynamic> delete(String path, {String? bearerToken}) async {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: base.queryParameters,
    );
    try {
      final request = await _httpClient.deleteUrl(uri).timeout(const Duration(seconds: 12));
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
      if (bearerToken != null && bearerToken.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
      }
      final response = await request.close().timeout(const Duration(seconds: 12));
      final responseBody = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_errorMessage(responseBody, response.statusCode), statusCode: response.statusCode);
      }
      return responseBody.isEmpty ? null : jsonDecode(responseBody);
    } on SocketException {
      throw const ApiException('Impossible de joindre TVChap. Vérifiez votre connexion.');
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre. Réessayez.');
    } on FormatException {
      throw const ApiException('La réponse du serveur est invalide.');
    }
  }

  Future<dynamic> _sendWithBody(
    String path, {
    required Map<String, dynamic> body,
    String? bearerToken,
    required String method,
  }) async {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: base.queryParameters,
    );
    try {
      final request = await _httpClient.openUrl(method, uri).timeout(const Duration(seconds: 12));
      request.headers
        ..set(HttpHeaders.acceptHeader, ContentType.json.mimeType)
        ..set(HttpHeaders.contentTypeHeader, ContentType.json.mimeType);
      if (bearerToken != null && bearerToken.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
      }
      request.write(jsonEncode(body));
      final response = await request.close().timeout(const Duration(seconds: 12));
      final responseBody = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_errorMessage(responseBody, response.statusCode), statusCode: response.statusCode);
      }
      return responseBody.isEmpty ? null : jsonDecode(responseBody);
    } on SocketException {
      throw const ApiException('Impossible de joindre TVChap. Vérifiez votre connexion.');
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre. Réessayez.');
    } on FormatException {
      throw const ApiException('La réponse du serveur est invalide.');
    }
  }

  String _errorMessage(String body, int statusCode) {
    try {
      final payload = jsonDecode(body);
      if (payload is Map<String, dynamic> && payload['detail'] is String) {
        final detail = payload['detail'] as String;
        return switch (detail) {
          'Email or phone number already registered' =>
            'Cette adresse e-mail ou ce numéro de téléphone est déjà utilisé. Connectez-vous avec ce compte.',
          'Email or phone number already belongs to another account' =>
            'Cette adresse e-mail ou ce numéro de téléphone appartient déjà à un autre compte.',
          'Phone number already belongs to another account' =>
            'Ce numéro de téléphone appartient déjà à un autre compte.',
          'Active country not found' =>
            'Le pays sélectionné n’est plus disponible.',
          'Invalid email or password' =>
            'Adresse e-mail/téléphone ou mot de passe incorrect.',
          _ => detail,
        };
      }
    } on FormatException {
      // Use the HTTP status message below if the API did not return JSON.
    }
    return 'Erreur de communication avec le serveur ($statusCode).';
  }

  void close() => _httpClient.close(force: true);
}
