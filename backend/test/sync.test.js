import assert from 'node:assert/strict';
import test from 'node:test';
import http from 'node:http';
import { createApp, resetSyncStoreForTests } from '../src/server.js';

function listen(app) {
  return new Promise((resolve) => {
    const server = http.createServer(app);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      resolve({ server, port });
    });
  });
}

test('sync push and pull round-trip with bearer auth', async () => {
  resetSyncStoreForTests();
  const app = createApp();
  const { server, port } = await listen(app);
  try {
    const unauthorized = await fetch(`http://127.0.0.1:${port}/v1/sync/push`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ entries: [{ id: '1' }] }),
    });
    assert.equal(unauthorized.status, 401);

    const push = await fetch(`http://127.0.0.1:${port}/v1/sync/push`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer test-token',
        'X-Flashhh-User-Id': 'user-1',
      },
      body: JSON.stringify({
        userId: 'user-1',
        entries: [
          {
            id: 'entry-1',
            entityType: 'deck',
            entityId: 'deck-1',
            operation: 'upsert',
            payloadJson: '{"id":"deck-1"}',
            createdAt: '2026-12-10T12:00:00.000Z',
          },
        ],
      }),
    });
    assert.equal(push.status, 200);
    const pushed = await push.json();
    assert.deepEqual(pushed.acceptedIds, ['entry-1']);

    const pull = await fetch(`http://127.0.0.1:${port}/v1/sync/pull`, {
      headers: {
        Authorization: 'Bearer test-token',
        'X-Flashhh-User-Id': 'user-1',
      },
    });
    assert.equal(pull.status, 200);
    const pulled = await pull.json();
    assert.equal(pulled.entries.length, 1);
    assert.equal(pulled.entries[0].entityId, 'deck-1');
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});
