import 'sync_models.dart';

final class SyncPushResult {
  const SyncPushResult({
    required this.acceptedIds,
    required this.serverTime,
  });

  final List<String> acceptedIds;
  final DateTime serverTime;
}

final class SyncPullResult {
  const SyncPullResult({
    required this.entries,
    required this.serverTime,
  });

  final List<SyncOutboxEntry> entries;
  final DateTime serverTime;
}

/// Cloud transport for the local sync outbox.
abstract interface class SyncTransport {
  Future<SyncPushResult> push({
    required String accessToken,
    required String userId,
    required List<SyncOutboxEntry> entries,
  });

  Future<SyncPullResult> pull({
    required String accessToken,
    required String userId,
    DateTime? since,
  });
}
