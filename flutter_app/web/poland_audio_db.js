// Persistent IndexedDB audio pack & resumable download store for Poland Web.
// Stores unpacked MP3 clips per language AND chunked partial `.polpack` downloads
// so closing the tab, refreshing, or losing internet resumes from the exact byte!
(function () {
  const DB_NAME = 'poland_audio_db_v1';
  const DB_VERSION = 1;
  const CLIPS_STORE = 'clips';
  const PARTIAL_META_STORE = 'partialMeta';
  const PARTIAL_CHUNKS_STORE = 'partialChunks';

  let dbPromise = null;

  function openDb() {
    if (dbPromise) return dbPromise;
    dbPromise = new Promise((resolve) => {
      try {
        if (typeof indexedDB === 'undefined') {
          resolve(null);
          return;
        }
        const req = indexedDB.open(DB_NAME, DB_VERSION);
        req.onupgradeneeded = () => {
          const db = req.result;
          if (!db.objectStoreNames.contains(CLIPS_STORE)) {
            const store = db.createObjectStore(CLIPS_STORE, { keyPath: 'id' });
            store.createIndex('byLang', 'lang', { unique: false });
          }
          if (!db.objectStoreNames.contains(PARTIAL_META_STORE)) {
            db.createObjectStore(PARTIAL_META_STORE, { keyPath: 'packId' });
          }
          if (!db.objectStoreNames.contains(PARTIAL_CHUNKS_STORE)) {
            const cStore = db.createObjectStore(PARTIAL_CHUNKS_STORE, { keyPath: 'id' });
            cStore.createIndex('byPack', 'packId', { unique: false });
          }
        };
        req.onsuccess = () => resolve(req.result);
        req.onerror = () => resolve(null);
      } catch (_) {
        resolve(null);
      }
    });
    return dbPromise;
  }

  function reqToPromise(req) {
    return new Promise((resolve, reject) => {
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
  }

  function txDone(tx) {
    return new Promise((resolve, reject) => {
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error);
      tx.onabort = () => reject(tx.error || new Error('aborted'));
    });
  }

  window.__polandAudioDb = {
    async readClip(lang, key) {
      const db = await openDb();
      if (!db) return null;
      try {
        const id = `${lang}:${key}`;
        const tx = db.transaction(CLIPS_STORE, 'readwrite');
        const store = tx.objectStore(CLIPS_STORE);
        const rec = await reqToPromise(store.get(id));
        if (!rec || !rec.bytes) return null;
        const bytes = rec.bytes instanceof Uint8Array ? rec.bytes : new Uint8Array(rec.bytes);
        rec.lastAccessedAt = Date.now();
        store.put(rec);
        await txDone(tx);
        return bytes;
      } catch (_) {
        return null;
      }
    },

    async hasClip(lang, key) {
      const db = await openDb();
      if (!db) return false;
      try {
        const tx = db.transaction(CLIPS_STORE, 'readonly');
        const found = await reqToPromise(tx.objectStore(CLIPS_STORE).getKey(`${lang}:${key}`));
        return found !== undefined;
      } catch (_) {
        return false;
      }
    },

    async listKeysForLang(lang) {
      const db = await openDb();
      if (!db) return '[]';
      try {
        const tx = db.transaction(CLIPS_STORE, 'readonly');
        const idx = tx.objectStore(CLIPS_STORE).index('byLang');
        const keys = [];
        let totalBytes = 0;
        await new Promise((resolve, reject) => {
          const cursorReq = idx.openCursor(IDBKeyRange.only(lang));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            const val = cursor.value;
            if (val && val.key) {
              keys.push(val.key);
              totalBytes += Number(val.size || 0);
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        return JSON.stringify({ keys, totalBytes });
      } catch (_) {
        return JSON.stringify({ keys: [], totalBytes: 0 });
      }
    },

    async getGlobalStat() {
      const db = await openDb();
      if (!db) return JSON.stringify({ totalBytes: 0, totalClips: 0, byLang: {} });
      try {
        const tx = db.transaction(CLIPS_STORE, 'readonly');
        const store = tx.objectStore(CLIPS_STORE);
        let totalBytes = 0;
        let totalClips = 0;
        const byLang = {};
        await new Promise((resolve, reject) => {
          const cursorReq = store.openCursor();
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            const val = cursor.value;
            if (val) {
              const sz = Number(val.size || 0);
              const lang = String(val.lang || 'en');
              totalBytes += sz;
              totalClips += 1;
              if (!byLang[lang]) byLang[lang] = { bytes: 0, clips: 0 };
              byLang[lang].bytes += sz;
              byLang[lang].clips += 1;
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        return JSON.stringify({ totalBytes, totalClips, byLang });
      } catch (_) {
        return JSON.stringify({ totalBytes: 0, totalClips: 0, byLang: {} });
      }
    },

    async evictGlobalLru(maxBytes, protectedIdsJson) {
      const db = await openDb();
      if (!db) return 0;
      const cap = Number(maxBytes || 0);
      if (cap <= 0) return 0;
      let protectedSet = new Set();
      try {
        const parsed = JSON.parse(protectedIdsJson || '[]');
        if (Array.isArray(parsed)) protectedSet = new Set(parsed.map(String));
      } catch (_) {}

      try {
        const txRead = db.transaction(CLIPS_STORE, 'readonly');
        const storeRead = txRead.objectStore(CLIPS_STORE);
        const items = [];
        let totalBytes = 0;
        await new Promise((resolve, reject) => {
          const cursorReq = storeRead.openCursor();
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            const val = cursor.value;
            if (val && val.id) {
              const sz = Number(val.size || 0);
              totalBytes += sz;
              items.push({
                id: String(val.id),
                size: sz,
                lastAccessedAt: Number(val.lastAccessedAt || val.updatedAt || 0),
              });
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });

        if (totalBytes <= cap) return 0;

        items.sort((a, b) => a.lastAccessedAt - b.lastAccessedAt);
        const target = Math.floor(cap * 0.85);
        const toDelete = [];
        for (const it of items) {
          if (totalBytes <= target) break;
          if (protectedSet.has(it.id)) continue;
          toDelete.push(it.id);
          totalBytes -= it.size;
        }
        if (toDelete.length === 0) return 0;

        const txDel = db.transaction(CLIPS_STORE, 'readwrite');
        const storeDel = txDel.objectStore(CLIPS_STORE);
        for (const id of toDelete) {
          storeDel.delete(id);
        }
        await txDone(txDel);
        return toDelete.length;
      } catch (_) {
        return 0;
      }
    },

    async writeClip(lang, key, bytes) {
      const db = await openDb();
      if (!db) return false;
      try {
        const u8 = bytes instanceof Uint8Array ? new Uint8Array(bytes) : new Uint8Array(bytes);
        const now = Date.now();
        const tx = db.transaction(CLIPS_STORE, 'readwrite');
        tx.objectStore(CLIPS_STORE).put({
          id: `${lang}:${key}`,
          lang,
          key,
          bytes: u8,
          size: u8.byteLength,
          updatedAt: now,
          lastAccessedAt: now,
        });
        await txDone(tx);
        return true;
      } catch (_) {
        return false;
      }
    },

    async writeClipsBatch(lang, keys, buffers) {
      const db = await openDb();
      if (!db) return false;
      try {
        const tx = db.transaction(CLIPS_STORE, 'readwrite');
        const store = tx.objectStore(CLIPS_STORE);
        const now = Date.now();
        for (let i = 0; i < keys.length; i++) {
          const u8 = buffers[i] instanceof Uint8Array
            ? new Uint8Array(buffers[i])
            : new Uint8Array(buffers[i]);
          store.put({
            id: `${lang}:${keys[i]}`,
            lang,
            key: keys[i],
            bytes: u8,
            size: u8.byteLength,
            updatedAt: now,
            lastAccessedAt: now,
          });
        }
        await txDone(tx);
        return true;
      } catch (_) {
        return false;
      }
    },

    async clearLang(lang) {
      const db = await openDb();
      if (!db) return;
      try {
        const tx = db.transaction(CLIPS_STORE, 'readwrite');
        const idx = tx.objectStore(CLIPS_STORE).index('byLang');
        await new Promise((resolve, reject) => {
          const cursorReq = idx.openKeyCursor(IDBKeyRange.only(lang));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            tx.objectStore(CLIPS_STORE).delete(cursor.primaryKey);
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        await txDone(tx);
      } catch (_) {}
    },

    async clearAll() {
      const db = await openDb();
      if (!db) return;
      try {
        const tx = db.transaction(
          [CLIPS_STORE, PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE],
          'readwrite',
        );
        tx.objectStore(CLIPS_STORE).clear();
        tx.objectStore(PARTIAL_META_STORE).clear();
        tx.objectStore(PARTIAL_CHUNKS_STORE).clear();
        await txDone(tx);
      } catch (_) {}
    },

    async getPartialMeta(packId) {
      const db = await openDb();
      if (!db) return '';
      try {
        const tx = db.transaction(PARTIAL_META_STORE, 'readonly');
        const rec = await reqToPromise(tx.objectStore(PARTIAL_META_STORE).get(packId));
        return rec ? JSON.stringify(rec) : '';
      } catch (_) {
        return '';
      }
    },

    async appendPartialChunk(packId, chunkIndex, chunkBytes, totalBytes, etag) {
      const db = await openDb();
      if (!db) return false;
      try {
        const u8 = chunkBytes instanceof Uint8Array
          ? new Uint8Array(chunkBytes)
          : new Uint8Array(chunkBytes);
        const tx = db.transaction([PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE], 'readwrite');
        const metaStore = tx.objectStore(PARTIAL_META_STORE);
        const prev = await reqToPromise(metaStore.get(packId));
        const prevDownloaded = prev ? Number(prev.downloadedBytes || 0) : 0;
        const nextDownloaded = prevDownloaded + u8.byteLength;
        tx.objectStore(PARTIAL_CHUNKS_STORE).put({
          id: `${packId}:${String(chunkIndex).padStart(6, '0')}`,
          packId,
          chunkIndex,
          bytes: u8,
        });
        metaStore.put({
          packId,
          totalBytes: Number(totalBytes || 0),
          downloadedBytes: nextDownloaded,
          chunkCount: chunkIndex + 1,
          etag: String(etag || ''),
          updatedAt: Date.now(),
        });
        await txDone(tx);
        return true;
      } catch (_) {
        return false;
      }
    },

    async assemblePartialBytes(packId) {
      const db = await openDb();
      if (!db) return null;
      try {
        const tx = db.transaction(PARTIAL_CHUNKS_STORE, 'readonly');
        const idx = tx.objectStore(PARTIAL_CHUNKS_STORE).index('byPack');
        const parts = [];
        let total = 0;
        await new Promise((resolve, reject) => {
          const cursorReq = idx.openCursor(IDBKeyRange.only(packId));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            const val = cursor.value;
            if (val && val.bytes) {
              const u8 = val.bytes instanceof Uint8Array ? val.bytes : new Uint8Array(val.bytes);
              parts.push({ index: Number(val.chunkIndex || 0), bytes: u8 });
              total += u8.byteLength;
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        parts.sort((a, b) => a.index - b.index);
        const merged = new Uint8Array(total);
        let offset = 0;
        for (const p of parts) {
          merged.set(p.bytes, offset);
          offset += p.bytes.byteLength;
        }
        return merged;
      } catch (_) {
        return null;
      }
    },

    async clearPartial(packId) {
      const db = await openDb();
      if (!db) return;
      try {
        const tx = db.transaction([PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE], 'readwrite');
        tx.objectStore(PARTIAL_META_STORE).delete(packId);
        const idx = tx.objectStore(PARTIAL_CHUNKS_STORE).index('byPack');
        await new Promise((resolve, reject) => {
          const cursorReq = idx.openKeyCursor(IDBKeyRange.only(packId));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            tx.objectStore(PARTIAL_CHUNKS_STORE).delete(cursor.primaryKey);
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        await txDone(tx);
      } catch (_) {}
    },
  };
})();
