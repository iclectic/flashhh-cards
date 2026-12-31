/**
 * In-memory fixed-window limiter for the open extract and generate routes.
 * Fine for a single-node development API; replace before multi-instance production.
 */

const DEFAULT_WINDOW_MS = 15 * 60 * 1000;
const DEFAULT_MAX = 30;

function readPositiveInt(value, fallback) {
  const parsed = Number(value);
  if (!Number.isFinite(parsed) || parsed <= 0) {
    return fallback;
  }
  return Math.floor(parsed);
}

export function createRateLimiter({
  windowMs,
  max,
  now = () => Date.now(),
} = {}) {
  /** @type {Map<string, number[]>} */
  const hits = new Map();

  function currentWindowMs() {
    return windowMs ?? readPositiveInt(process.env.RATE_LIMIT_WINDOW_MS, DEFAULT_WINDOW_MS);
  }

  function currentMax() {
    if (process.env.RATE_LIMIT_DISABLED === '1') {
      return 0;
    }
    return max ?? readPositiveInt(process.env.RATE_LIMIT_MAX, DEFAULT_MAX);
  }

  function prune(t, window) {
    for (const [key, times] of hits) {
      const recent = times.filter((ts) => t - ts < window);
      if (recent.length === 0) {
        hits.delete(key);
      } else {
        hits.set(key, recent);
      }
    }
  }

  function middleware(req, res, next) {
    const limit = currentMax();
    if (limit <= 0) {
      return next();
    }

    const window = currentWindowMs();
    const t = now();
    if (hits.size > 5000) {
      prune(t, window);
    }

    const key = String(req.ip || req.socket?.remoteAddress || 'unknown');
    const recent = (hits.get(key) || []).filter((ts) => t - ts < window);
    if (recent.length >= limit) {
      const retryAfter = Math.max(1, Math.ceil((recent[0] + window - t) / 1000));
      res.setHeader('Retry-After', String(retryAfter));
      return res.status(429).json({
        error: {
          code: 'rate_limited',
          message: 'Too many requests. Wait a moment and try again.',
        },
      });
    }

    recent.push(t);
    hits.set(key, recent);
    return next();
  }

  middleware.reset = () => {
    hits.clear();
  };

  return middleware;
}
