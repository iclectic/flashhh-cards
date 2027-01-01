import assert from 'node:assert/strict';
import test from 'node:test';
import http from 'node:http';
import { createApp, resetRateLimitForTests } from '../src/server.js';

function listen(app) {
  return new Promise((resolve) => {
    const server = http.createServer(app);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      resolve({ server, port });
    });
  });
}

test('extract and generate share a per-client rate limit', async () => {
  const previousMax = process.env.RATE_LIMIT_MAX;
  const previousWindow = process.env.RATE_LIMIT_WINDOW_MS;
  process.env.RATE_LIMIT_MAX = '2';
  process.env.RATE_LIMIT_WINDOW_MS = '60000';
  resetRateLimitForTests();

  const app = createApp();
  const { server, port } = await listen(app);
  const body = JSON.stringify({
    sections: [
      {
        text:
          'Photosynthesis converts light into chemical energy in plants. ' +
          'Chlorophyll absorbs photons in the thylakoid membrane.',
      },
    ],
  });

  try {
    const first = await fetch(`http://127.0.0.1:${port}/v1/flashcards/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body,
    });
    assert.equal(first.status, 200);

    const second = await fetch(`http://127.0.0.1:${port}/v1/flashcards/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body,
    });
    assert.equal(second.status, 200);

    const limited = await fetch(`http://127.0.0.1:${port}/v1/documents/extract`, {
      method: 'POST',
    });
    assert.equal(limited.status, 429);
    assert.ok(Number(limited.headers.get('retry-after')) >= 1);
    const payload = await limited.json();
    assert.equal(payload.error.code, 'rate_limited');
  } finally {
    resetRateLimitForTests();
    if (previousMax === undefined) {
      delete process.env.RATE_LIMIT_MAX;
    } else {
      process.env.RATE_LIMIT_MAX = previousMax;
    }
    if (previousWindow === undefined) {
      delete process.env.RATE_LIMIT_WINDOW_MS;
    } else {
      process.env.RATE_LIMIT_WINDOW_MS = previousWindow;
    }
    await new Promise((resolve) => server.close(resolve));
  }
});
