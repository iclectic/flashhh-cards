import assert from 'node:assert/strict';
import test from 'node:test';
import http from 'node:http';
import { createApp } from '../src/server.js';

function listen(app) {
  return new Promise((resolve) => {
    const server = http.createServer(app);
    server.listen(0, '127.0.0.1', () => {
      const { port } = server.address();
      resolve({ server, port });
    });
  });
}

test('generate clamps desiredCount and omits provider error details', async () => {
  const app = createApp();
  const { server, port } = await listen(app);
  const previousKey = process.env.OPENAI_API_KEY;
  const previousFetch = globalThis.fetch;
  delete process.env.OPENAI_API_KEY;

  try {
    const generated = await fetch(`http://127.0.0.1:${port}/v1/flashcards/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        desiredCount: 999,
        sections: [
          {
            reference: 'section-1',
            text:
              'Photosynthesis converts light into chemical energy in plants. ' +
              'Chlorophyll absorbs photons in the thylakoid membrane. ' +
              'The Calvin cycle fixes carbon dioxide into sugars. ' +
              'ATP and NADPH power the dark reactions of photosynthesis.',
          },
        ],
      }),
    });
    assert.equal(generated.status, 200);
    const payload = await generated.json();
    assert.ok(Array.isArray(payload.flashcards));
    assert.ok(payload.flashcards.length <= 40);

    process.env.OPENAI_API_KEY = 'test-key';
    globalThis.fetch = async (url, options) => {
      if (String(url).includes('api.openai.com')) {
        return {
          ok: false,
          status: 401,
          text: async () => 'provider secret sk-live-should-not-leak',
        };
      }
      return previousFetch(url, options);
    };

    const failed = await fetch(`http://127.0.0.1:${port}/v1/flashcards/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        sections: [{ text: 'Enough source text to attempt a remote draft of cards.' }],
      }),
    });
    assert.equal(failed.status, 502);
    const errorPayload = await failed.json();
    assert.equal(errorPayload.error.code, 'generate_failed');
    assert.equal(errorPayload.error.detail, undefined);
    assert.equal(
      JSON.stringify(errorPayload).includes('sk-live-should-not-leak'),
      false,
    );
  } finally {
    globalThis.fetch = previousFetch;
    if (previousKey === undefined) {
      delete process.env.OPENAI_API_KEY;
    } else {
      process.env.OPENAI_API_KEY = previousKey;
    }
    await new Promise((resolve) => server.close(resolve));
  }
});

test('generate caps source text before calling the model', async () => {
  const app = createApp();
  const { server, port } = await listen(app);
  const previousKey = process.env.OPENAI_API_KEY;
  const previousFetch = globalThis.fetch;
  const previousMaxChars = process.env.MAX_GENERATE_CHARS;
  process.env.OPENAI_API_KEY = 'test-key';
  process.env.MAX_GENERATE_CHARS = '80';

  let capturedPrompt = '';
  globalThis.fetch = async (url, options) => {
    if (String(url).includes('api.openai.com')) {
      const body = JSON.parse(String(options.body));
      capturedPrompt = body.messages?.[1]?.content || '';
      return {
        ok: true,
        json: async () => ({
          choices: [
            {
              message: {
                content: JSON.stringify({
                  flashcards: [
                    {
                      question: 'What is capped?',
                      answer: 'The source text.',
                      difficulty: 'easy',
                      sourceReference: 'section-1',
                    },
                  ],
                }),
              },
            },
          ],
        }),
      };
    }
    return previousFetch(url, options);
  };

  try {
    const generated = await fetch(`http://127.0.0.1:${port}/v1/flashcards/generate`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        sections: [
          {
            reference: 'section-1',
            text: `${'A'.repeat(60)}KEEP_THIS_PREFIX_VISIBLE`,
          },
          {
            reference: 'section-2',
            text: 'THIS_TAIL_MUST_NOT_REACH_THE_MODEL_BECAUSE_THE_CAP_IS_80',
          },
        ],
      }),
    });
    assert.equal(generated.status, 200);
    assert.match(capturedPrompt, /A{10}/);
    assert.equal(
      capturedPrompt.includes('THIS_TAIL_MUST_NOT_REACH_THE_MODEL'),
      false,
    );
    const source = capturedPrompt.split('Source material:\n')[1] || '';
    const sourceChars = source.replace(/\[[^\]]+\]\n/g, '').replace(/\n\n/g, '');
    assert.ok(sourceChars.length <= 80);
  } finally {
    globalThis.fetch = previousFetch;
    if (previousKey === undefined) {
      delete process.env.OPENAI_API_KEY;
    } else {
      process.env.OPENAI_API_KEY = previousKey;
    }
    if (previousMaxChars === undefined) {
      delete process.env.MAX_GENERATE_CHARS;
    } else {
      process.env.MAX_GENERATE_CHARS = previousMaxChars;
    }
    await new Promise((resolve) => server.close(resolve));
  }
});
