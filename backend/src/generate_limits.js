/**
 * Bound generate input so a public caller cannot inflate prompt size or
 * heuristic work. OpenAI already slices to 12,000 characters; this cap
 * applies before either generator runs.
 */

const DEFAULT_MAX_SECTIONS = 40;
const DEFAULT_MAX_CHARS = 12000;

function readPositiveInt(value, fallback) {
  const parsed = Number(value);
  if (!Number.isFinite(parsed) || parsed <= 0) {
    return fallback;
  }
  return Math.floor(parsed);
}

export function generationInputLimits() {
  return {
    maxSections: readPositiveInt(
      process.env.MAX_GENERATE_SECTIONS,
      DEFAULT_MAX_SECTIONS,
    ),
    maxChars: readPositiveInt(
      process.env.MAX_GENERATE_CHARS,
      DEFAULT_MAX_CHARS,
    ),
  };
}

export function boundGenerationSections(
  sections,
  { maxSections, maxChars } = generationInputLimits(),
) {
  const bounded = [];
  let remaining = maxChars;

  for (const section of sections) {
    if (bounded.length >= maxSections || remaining <= 0) {
      break;
    }
    const text = String(section.text || '').slice(0, remaining).trim();
    if (!text) {
      continue;
    }
    bounded.push({
      reference: String(section.reference || `section-${bounded.length + 1}`),
      text,
    });
    remaining -= text.length;
  }

  return bounded;
}
