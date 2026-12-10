/** In-memory sync outbox store keyed by user id (dev / single-node). */
export function createSyncStore() {
  /** @type {Map<string, Map<string, object>>} */
  const byUser = new Map();

  function userMap(userId) {
    if (!byUser.has(userId)) {
      byUser.set(userId, new Map());
    }
    return byUser.get(userId);
  }

  return {
    push(userId, entries) {
      const map = userMap(userId);
      const acceptedIds = [];
      for (const entry of entries) {
        const id = String(entry.id || '');
        if (!id) {
          continue;
        }
        map.set(id, {
          id,
          entityType: String(entry.entityType || 'deck'),
          entityId: String(entry.entityId || ''),
          operation: String(entry.operation || 'upsert'),
          payloadJson: entry.payloadJson == null ? null : String(entry.payloadJson),
          createdAt: String(
            entry.createdAt || new Date().toISOString(),
          ),
        });
        acceptedIds.push(id);
      }
      return {
        acceptedIds,
        serverTime: new Date().toISOString(),
      };
    },

    pull(userId, since) {
      const map = userMap(userId);
      const sinceMs = since ? Date.parse(since) : NaN;
      const entries = [];
      for (const entry of map.values()) {
        if (!Number.isNaN(sinceMs)) {
          const created = Date.parse(entry.createdAt);
          if (!Number.isNaN(created) && created <= sinceMs) {
            continue;
          }
        }
        entries.push(entry);
      }
      entries.sort((a, b) => String(a.createdAt).localeCompare(String(b.createdAt)));
      return {
        entries,
        serverTime: new Date().toISOString(),
      };
    },

    clear() {
      byUser.clear();
    },
  };
}

export function readBearerUser(req) {
  const header = String(req.headers.authorization || '');
  const match = /^Bearer\s+(.+)$/i.exec(header);
  if (!match) {
    return null;
  }
  const token = match[1].trim();
  if (!token) {
    return null;
  }
  const userId = String(req.headers['x-flashhh-user-id'] || req.body?.userId || '').trim();
  if (!userId) {
    return null;
  }
  return { token, userId };
}
