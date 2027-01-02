import '../../../core/errors/app_exception.dart';
import '../../../core/utilities/app_logger.dart';
import '../../authentication/domain/account_repository.dart';
import '../../authentication/domain/auth_service.dart';
import 'sync_outbox_repository.dart';
import 'sync_transport.dart';

enum SyncRunOutcome { skippedNoSession, skippedDisabled, idle, pushed }

final class SyncRunResult {
  const SyncRunResult({
    required this.outcome,
    this.pushedCount = 0,
    this.rejectedCount = 0,
    this.errorMessage,
  });

  final SyncRunOutcome outcome;
  final int pushedCount;

  /// Entries the server did not accept. They stay queued for the next run.
  final int rejectedCount;
  final String? errorMessage;
}

/// Pushes pending outbox rows when a linked session exists.
final class SyncWorker {
  SyncWorker({
    required SyncOutboxRepository outbox,
    required SyncTransport transport,
    required AuthService auth,
    required AccountRepository accounts,
    required AppLogger logger,
    required bool enabled,
  }) : _outbox = outbox,
       _transport = transport,
       _auth = auth,
       _accounts = accounts,
       _logger = logger,
       _enabled = enabled;

  final SyncOutboxRepository _outbox;
  final SyncTransport _transport;
  final AuthService _auth;
  final AccountRepository _accounts;
  final AppLogger _logger;
  final bool _enabled;

  Future<SyncRunResult> runOnce({int limit = 100}) async {
    if (!_enabled) {
      return const SyncRunResult(outcome: SyncRunOutcome.skippedDisabled);
    }
    final session = await _auth.readSession();
    final account = await _accounts.findCurrent();
    if (session == null || account == null || account.isGuest) {
      return const SyncRunResult(outcome: SyncRunOutcome.skippedNoSession);
    }

    final pending = await _outbox.listPending(limit: limit);
    if (pending.isEmpty) {
      return const SyncRunResult(outcome: SyncRunOutcome.idle);
    }

    try {
      final result = await _transport.push(
        accessToken: session.accessToken,
        userId: account.id,
        entries: pending,
      );
      final accepted = result.acceptedIds.toSet();
      var pushed = 0;
      var rejected = 0;
      for (final entry in pending) {
        if (accepted.contains(entry.id)) {
          await _outbox.markProcessed(entry.id);
          pushed += 1;
        } else {
          await _outbox.markAttempt(
            id: entry.id,
            lastError: 'The server did not accept this change.',
          );
          rejected += 1;
        }
      }
      if (rejected > 0) {
        _logger.warning('Sync push left $rejected change(s) unaccepted');
      }
      return SyncRunResult(
        outcome: SyncRunOutcome.pushed,
        pushedCount: pushed,
        rejectedCount: rejected,
      );
    } on AppException catch (error) {
      _logger.warning('Sync push failed: ${error.message}');
      for (final entry in pending) {
        await _outbox.markAttempt(id: entry.id, lastError: error.message);
      }
      return SyncRunResult(
        outcome: SyncRunOutcome.pushed,
        errorMessage: error.message,
      );
    } catch (error, stackTrace) {
      _logger.error('Sync push crashed', error: error, stackTrace: stackTrace);
      for (final entry in pending) {
        await _outbox.markAttempt(id: entry.id, lastError: error.toString());
      }
      return SyncRunResult(
        outcome: SyncRunOutcome.pushed,
        errorMessage: failureFor(error).message,
      );
    }
  }
}
