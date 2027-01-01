import assert from 'node:assert/strict';
import test from 'node:test';
import { boundGenerationSections } from '../src/generate_limits.js';

test('boundGenerationSections keeps a prefix within the character and section caps', () => {
  const bounded = boundGenerationSections(
    [
      { reference: 'section-1', text: 'abcdefghij' },
      { reference: 'section-2', text: 'klmnopqrst' },
      { reference: 'section-3', text: 'uvwxyz' },
    ],
    { maxSections: 2, maxChars: 12 },
  );

  assert.deepEqual(bounded, [
    { reference: 'section-1', text: 'abcdefghij' },
    { reference: 'section-2', text: 'kl' },
  ]);
});
