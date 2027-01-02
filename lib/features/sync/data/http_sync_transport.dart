import 'dart:convert';

import '../../../core/errors/app_exception.dart';
import '../../../core/networking/api_client.dart';
import '../../../core/utilities/app_logger.dart';
import '../domain/sync_models.dart';
import '../domain/sync_transport.dart';

final class HttpSyncTransport implements SyncTransport {
  HttpSyncTransport({required ApiClient api, required AppLogger logger})
    : _api = api,
      _logger = logger;

  final ApiClient _api;
  final AppLogger _logger;

  @override
  Future<SyncPushResult> push({
    required String accessToken,
    required String userId,
    required List<SyncOutboxEntry> entries,
  }) async {
    final body = {
      'userId': userId,
      'entries': [
        for (final entry in entries)
          {
            'id': entry.id,
            'entityType': entry.entityType.name,
            'entityId': entry.entityId,
            'operation': entry.operation.name,
            'payloadJson': entry.payloadJson,
            'createdAt': entry.createdAt.toUtc().toIso8601String(),
          },
      ],
    };
    final response = await _api.postJson(
      'v1/sync/push',
      body: body,
      headers: _authHeaders(accessToken, userId),
    );
    return SyncPushResult(
      acceptedIds: _stringList(response['acceptedIds']),
      serverTime: _serverTime(response['serverTime']),
    );
  }

  @override
  Future<SyncPullResult> pull({
    required String accessToken,
    required String userId,
    DateTime? since,
  }) async {
    final response = await _api.getJson(
      'v1/sync/pull',
      query: {if (since != null) 'since': since.toUtc().toIso8601String()},
      headers: _authHeaders(accessToken, userId),
    );
    final rawEntries = response['entries'];
    final entries = <SyncOutboxEntry>[];
    if (rawEntries is List) {
      for (final item in rawEntries) {
        if (item is! Map) {
          continue;
        }
        final map = item.map((key, value) => MapEntry(key.toString(), value));
        try {
          entries.add(
            SyncOutboxEntry(
              id: map['id']?.toString() ?? '',
              entityType: SyncEntityType.values.byName(
                map['entityType']?.toString() ?? 'deck',
              ),
              entityId: map['entityId']?.toString() ?? '',
              operation: SyncOperation.values.byName(
                map['operation']?.toString() ?? 'upsert',
              ),
              payloadJson: map['payloadJson']?.toString(),
              createdAt: DateTime.parse(
                map['createdAt']?.toString() ??
                    DateTime.now().toUtc().toIso8601String(),
              ).toUtc(),
            ),
          );
        } catch (error, stackTrace) {
          _logger.warning(
            'Skipped malformed sync pull entry',
            stackTrace: stackTrace,
          );
        }
      }
    }
    return SyncPullResult(
      entries: entries,
      serverTime: _serverTime(response['serverTime']),
    );
  }

  Map<String, String> _authHeaders(String accessToken, String userId) {
    if (accessToken.trim().isEmpty) {
      throw const AuthenticationException(
        message: 'Sign in before syncing changes to the cloud.',
      );
    }
    return {
      'Authorization': 'Bearer $accessToken',
      'X-Flashhh-User-Id': userId,
    };
  }

  List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final item in value)
        if (item != null) item.toString(),
    ];
  }

  DateTime _serverTime(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toUtc();
    }
    return DateTime.now().toUtc();
  }
}

/// In-memory transport for unit tests.
final class MemorySyncTransport implements SyncTransport {
  final List<SyncOutboxEntry> pushed = [];
  List<SyncOutboxEntry> pullEntries = const [];

  /// Entity ids the fake server refuses. Everything else is accepted.
  Set<String> rejectedEntityIds = const {};

  @override
  Future<SyncPushResult> push({
    required String accessToken,
    required String userId,
    required List<SyncOutboxEntry> entries,
  }) async {
    pushed.addAll(entries);
    return SyncPushResult(
      acceptedIds: [
        for (final entry in entries)
          if (!rejectedEntityIds.contains(entry.entityId)) entry.id,
      ],
      serverTime: DateTime.utc(2026, 12, 10, 12),
    );
  }

  @override
  Future<SyncPullResult> pull({
    required String accessToken,
    required String userId,
    DateTime? since,
  }) async {
    return SyncPullResult(
      entries: pullEntries,
      serverTime: DateTime.utc(2026, 12, 10, 12),
    );
  }

  String encodeEntries() => jsonEncode([
    for (final entry in pushed)
      {
        'id': entry.id,
        'entityType': entry.entityType.name,
        'entityId': entry.entityId,
      },
  ]);
}
