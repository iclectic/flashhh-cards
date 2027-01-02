import 'package:drift/native.dart';
import 'package:flashhh_cards/core/analytics/analytics_client.dart';
import 'package:flashhh_cards/core/storage/database/app_database.dart';
import 'package:flashhh_cards/features/authentication/data/configured_social_identity_gateway.dart';
import 'package:flashhh_cards/features/authentication/data/drift_account_repository.dart';
import 'package:flashhh_cards/features/authentication/data/local_auth_service.dart';
import 'package:flashhh_cards/features/authentication/data/secure_auth_session_store.dart';
import 'package:flashhh_cards/features/sync/data/drift_sync_outbox_repository.dart';
import 'package:flashhh_cards/features/sync/data/http_sync_transport.dart';
import 'package:flashhh_cards/features/sync/domain/sync_models.dart';
import 'package:flashhh_cards/features/sync/domain/sync_worker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late AppDatabase database;
  late FakeClock clock;
  late SequentialIdGenerator ids;
  late RecordingLogger logger;
  late DriftSyncOutboxRepository outbox;
  late DriftAccountRepository accounts;
  late LocalAuthService auth;
  late MemorySyncTransport transport;
  late SyncWorker worker;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(DateTime.utc(2026, 12, 10, 12));
    ids = SequentialIdGenerator();
    logger = RecordingLogger();
    outbox = DriftSyncOutboxRepository(
      database: database,
      ids: ids,
      clock: clock,
      logger: logger,
    );
    accounts = DriftAccountRepository(
      database: database,
      ids: ids,
      clock: clock,
      logger: logger,
      syncOutbox: outbox,
    );
    auth = LocalAuthService(
      accounts: accounts,
      sessions: SecureAuthSessionStore(
        secureStore: MemorySecureStore(),
        logger: logger,
      ),
      ids: ids,
      clock: clock,
      analytics: const NoOpAnalyticsClient(),
      social: const UnavailableSocialIdentityGateway(),
    );
    transport = MemorySyncTransport();
    worker = SyncWorker(
      outbox: outbox,
      transport: transport,
      auth: auth,
      accounts: accounts,
      logger: logger,
      enabled: true,
    );
  });

  tearDown(() => database.close());

  test('skips sync without a linked session', () async {
    await accounts.ensureLocalAccount();
    final result = await worker.runOnce();
    expect(result.outcome, SyncRunOutcome.skippedNoSession);
    expect(transport.pushed, isEmpty);
  });

  test('pushes pending outbox entries and marks them processed', () async {
    await auth.linkEmail(email: 'sync@flashhh.app', displayName: 'Sync');
    await outbox.enqueue(
      entityType: SyncEntityType.deck,
      entityId: 'deck-1',
      operation: SyncOperation.upsert,
      payloadJson: '{"id":"deck-1"}',
    );

    final result = await worker.runOnce();
    expect(result.outcome, SyncRunOutcome.pushed);
    expect(result.pushedCount, greaterThan(0));
    expect(transport.pushed, isNotEmpty);
    expect(await outbox.pendingCount(), 0);
  });

  test('keeps every entry queued when the server accepts none', () async {
    final linked = await auth.linkEmail(
      email: 'sync@flashhh.app',
      displayName: 'Sync',
    );
    transport.rejectedEntityIds = {linked.account.id};

    final result = await worker.runOnce();

    expect(result.pushedCount, 0);
    expect(result.rejectedCount, 1);
    final pending = await outbox.listPending();
    expect(pending.single.entityId, linked.account.id);
    expect(pending.single.attemptCount, 1);
    expect(pending.single.lastError, isNotNull);

    transport.rejectedEntityIds = const {};
    final retry = await worker.runOnce();
    expect(retry.pushedCount, 1);
    expect(retry.rejectedCount, 0);
    expect(await outbox.pendingCount(), 0);
  });

  test('keeps only the refused entries when the server accepts some', () async {
    await auth.linkEmail(email: 'sync@flashhh.app', displayName: 'Sync');
    await outbox.enqueue(
      entityType: SyncEntityType.deck,
      entityId: 'deck-refused',
      operation: SyncOperation.upsert,
      payloadJson: '{"id":"deck-refused"}',
    );
    transport.rejectedEntityIds = {'deck-refused'};

    final result = await worker.runOnce();

    expect(result.pushedCount, 1);
    expect(result.rejectedCount, 1);
    final pending = await outbox.listPending();
    expect(pending.single.entityId, 'deck-refused');
    expect(pending.single.attemptCount, 1);
  });

  test('respects cloud sync disabled flag', () async {
    final disabled = SyncWorker(
      outbox: outbox,
      transport: transport,
      auth: auth,
      accounts: accounts,
      logger: logger,
      enabled: false,
    );
    final result = await disabled.runOnce();
    expect(result.outcome, SyncRunOutcome.skippedDisabled);
  });
}
