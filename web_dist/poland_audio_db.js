// Persistent IndexedDB audio pack & resumable download store for Mestra Web.
// Stores unpacked MP3 clips per language (unlimited, no 50 MB eviction),
// completed sub-pack markers, AND exact byte-accurate chunked partial `.polpack`
// downloads so closing the tab, refreshing, or losing internet resumes cleanly!
(function () {
  // Guard benign browser AbortError / NotAllowedError from interrupted <audio>.play(),
  // stale service workers, or mid-navigation IndexedDB aborts without hiding real errors.
  function isBenignAbortError(err) {
    if (!err) return false;
    const name = typeof err === 'object' && err !== null ? String(err.name || '') : '';
    const msg = typeof err === 'object' && err !== null ? String(err.message || '') : String(err);
    return (
      name === 'AbortError' ||
      msg === 'The operation was aborted.' ||
      msg.includes('The play() request was interrupted')
    );
  }

  try {
    if (
      typeof HTMLMediaElement !== 'undefined' &&
      HTMLMediaElement.prototype &&
      typeof HTMLMediaElement.prototype.play === 'function' &&
      !HTMLMediaElement.prototype.play.__mestraGuarded
    ) {
      const origPlay = HTMLMediaElement.prototype.play;
      const safePlay = function () {
        const result = origPlay.apply(this, arguments);
        if (result && typeof result.catch === 'function') {
          return result.catch((err) => {
            const name = err && err.name ? String(err.name) : '';
            if (isBenignAbortError(err) || name === 'NotAllowedError') {
              return undefined;
            }
            throw err;
          });
        }
        return result;
      };
      safePlay.__mestraGuarded = true;
      HTMLMediaElement.prototype.play = safePlay;
    }
  } catch (_) {}

  try {
    if (
      typeof URL !== 'undefined' &&
      typeof URL.revokeObjectURL === 'function' &&
      !URL.revokeObjectURL.__mestraDeferred
    ) {
      const origRevoke = URL.revokeObjectURL.bind(URL);
      const deferredRevoke = function (url) {
        if (typeof url === 'string' && url.startsWith('blob:')) {
          setTimeout(() => {
            try {
              origRevoke(url);
            } catch (_) {}
          }, 250);
          return;
        }
        return origRevoke(url);
      };
      deferredRevoke.__mestraDeferred = true;
      URL.revokeObjectURL = deferredRevoke;
    }
  } catch (_) {}

  try {
    if (typeof window !== 'undefined' && typeof window.addEventListener === 'function') {
      window.addEventListener('unhandledrejection', (event) => {
        if (event && isBenignAbortError(event.reason)) {
          event.preventDefault();
        }
      });
    }
  } catch (_) {}

  const DB_NAME = 'poland_audio_db_v1';
  const DB_VERSION = 2;
  const CLIPS_STORE = 'clips';
  const PARTIAL_META_STORE = 'partialMeta';
  const PARTIAL_CHUNKS_STORE = 'partialChunks';
  const COMPLETED_PACKS_STORE = 'completedPacks';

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
          if (!db.objectStoreNames.contains(COMPLETED_PACKS_STORE)) {
            db.createObjectStore(COMPLETED_PACKS_STORE, { keyPath: 'packId' });
          }
        };
        req.onsuccess = () => {
          const db = req.result;
          db.onversionchange = () => {
            try {
              db.close();
            } catch (_) {}
            dbPromise = null;
          };
          db.onclose = () => {
            dbPromise = null;
          };
          db.onabort = () => {
            dbPromise = null;
          };
          resolve(db);
        };
        req.onerror = () => {
          dbPromise = null;
          resolve(null);
        };
        req.onblocked = () => {
          dbPromise = null;
          resolve(null);
        };
      } catch (_) {
        dbPromise = null;
        resolve(null);
      }
    });
    return dbPromise;
  }

  function reqToPromise(req) {
    return new Promise((resolve, reject) => {
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error || new Error('idb_request_error'));
    });
  }

  function txDone(tx) {
    const promise = new Promise((resolve, reject) => {
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error || new Error('idb_tx_error'));
      tx.onabort = () => reject(tx.error || new Error('aborted'));
    });
    // Prevent unhandled rejection if caller fails before awaiting txDone
    promise.catch(() => {});
    return promise;
  }

  window.__polandAudioDb = {
    async readClip(lang, key) {
      const db = await openDb();
      if (!db) return null;
      try {
        const id = `${lang}:${key}`;
        const tx = db.transaction(CLIPS_STORE, 'readonly');
        const rec = await reqToPromise(tx.objectStore(CLIPS_STORE).get(id));
        if (!rec || !rec.bytes) return null;
        return rec.bytes instanceof Uint8Array ? rec.bytes : new Uint8Array(rec.bytes);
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
      if (!db) return JSON.stringify({ keys: [], totalBytes: 0 });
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

    // Explicit manual eviction only; no-op when maxBytes <= 0 (unlimited default).
    async evictGlobalLru(maxBytes, protectedIdsJson) {
      const cap = Number(maxBytes || 0);
      if (cap <= 0) return 0;
      const db = await openDb();
      if (!db) return 0;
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
      const prefix = `${lang}:`;
      try {
        const tx = db.transaction(
          [CLIPS_STORE, PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE, COMPLETED_PACKS_STORE],
          'readwrite',
        );
        const done = txDone(tx);
        const clipStore = tx.objectStore(CLIPS_STORE);
        const idx = clipStore.index('byLang');
        await new Promise((resolve, reject) => {
          const cursorReq = idx.openKeyCursor(IDBKeyRange.only(lang));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            clipStore.delete(cursor.primaryKey);
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });

        // Also clear completed-pack markers and partial checkpoints for this language
        for (const storeName of [PARTIAL_META_STORE, COMPLETED_PACKS_STORE]) {
          const s = tx.objectStore(storeName);
          await new Promise((resolve, reject) => {
            const cursorReq = s.openKeyCursor();
            cursorReq.onsuccess = () => {
              const cursor = cursorReq.result;
              if (!cursor) {
                resolve();
                return;
              }
              if (String(cursor.primaryKey).startsWith(prefix)) {
                s.delete(cursor.primaryKey);
              }
              cursor.continue();
            };
            cursorReq.onerror = () => reject(cursorReq.error);
          });
        }

        const chunkStore = tx.objectStore(PARTIAL_CHUNKS_STORE);
        await new Promise((resolve, reject) => {
          const cursorReq = chunkStore.openKeyCursor();
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            if (String(cursor.primaryKey).startsWith(prefix)) {
              chunkStore.delete(cursor.primaryKey);
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });

        await done;
      } catch (_) {}
    },

    async clearAll() {
      const db = await openDb();
      if (!db) return;
      try {
        const tx = db.transaction(
          [CLIPS_STORE, PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE, COMPLETED_PACKS_STORE],
          'readwrite',
        );
        tx.objectStore(CLIPS_STORE).clear();
        tx.objectStore(PARTIAL_META_STORE).clear();
        tx.objectStore(PARTIAL_CHUNKS_STORE).clear();
        tx.objectStore(COMPLETED_PACKS_STORE).clear();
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

    // Exact byte-accurate chunk writer:
    // - If chunkIndex === 0, clears any prior stale chunks for packId first.
    // - Always recalculates exact downloadedBytes & chunkCount from stored chunks
    //   so retries/overwrites can NEVER double-count or drift byte offsets!
    async appendPartialChunk(packId, chunkIndex, chunkBytes, totalBytes, etag) {
      const db = await openDb();
      if (!db) return false;
      try {
        const u8 = chunkBytes instanceof Uint8Array
          ? new Uint8Array(chunkBytes)
          : new Uint8Array(chunkBytes);
        const tx = db.transaction([PARTIAL_META_STORE, PARTIAL_CHUNKS_STORE], 'readwrite');
        const done = txDone(tx);
        const metaStore = tx.objectStore(PARTIAL_META_STORE);
        const chunkStore = tx.objectStore(PARTIAL_CHUNKS_STORE);
        const byPack = chunkStore.index('byPack');

        if (chunkIndex === 0) {
          await new Promise((resolve, reject) => {
            const cursorReq = byPack.openKeyCursor(IDBKeyRange.only(packId));
            cursorReq.onsuccess = () => {
              const cursor = cursorReq.result;
              if (!cursor) {
                resolve();
                return;
              }
              chunkStore.delete(cursor.primaryKey);
              cursor.continue();
            };
            cursorReq.onerror = () => reject(cursorReq.error);
          });
        }

        chunkStore.put({
          id: `${packId}:${String(chunkIndex).padStart(6, '0')}`,
          packId,
          chunkIndex,
          bytes: u8,
          size: u8.byteLength,
        });

        let exactDownloaded = 0;
        let exactCount = 0;
        await new Promise((resolve, reject) => {
          const cursorReq = byPack.openCursor(IDBKeyRange.only(packId));
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            const val = cursor.value;
            if (val && val.bytes) {
              exactDownloaded += Number(val.size || val.bytes.byteLength || 0);
              exactCount += 1;
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });

        metaStore.put({
          packId,
          totalBytes: Number(totalBytes || 0),
          downloadedBytes: exactDownloaded,
          chunkCount: exactCount,
          etag: String(etag || ''),
          updatedAt: Date.now(),
        });
        await done;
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
        const done = txDone(tx);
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
        await done;
      } catch (_) {}
    },

    async getCompletedPack(packId) {
      const db = await openDb();
      if (!db) return '';
      try {
        const tx = db.transaction(COMPLETED_PACKS_STORE, 'readonly');
        const rec = await reqToPromise(tx.objectStore(COMPLETED_PACKS_STORE).get(packId));
        return rec ? JSON.stringify(rec) : '';
      } catch (_) {
        return '';
      }
    },

    async markCompletedPack(packId, signature) {
      const db = await openDb();
      if (!db) return false;
      try {
        const tx = db.transaction(COMPLETED_PACKS_STORE, 'readwrite');
        const done = txDone(tx);
        tx.objectStore(COMPLETED_PACKS_STORE).put({
          packId,
          signature: String(signature || ''),
          completedAt: Date.now(),
        });
        await done;
        return true;
      } catch (_) {
        return false;
      }
    },

    async clearCompletedPacksForLang(lang) {
      const db = await openDb();
      if (!db) return;
      const prefix = `${lang}:`;
      try {
        const tx = db.transaction(COMPLETED_PACKS_STORE, 'readwrite');
        const done = txDone(tx);
        const store = tx.objectStore(COMPLETED_PACKS_STORE);
        await new Promise((resolve, reject) => {
          const cursorReq = store.openKeyCursor();
          cursorReq.onsuccess = () => {
            const cursor = cursorReq.result;
            if (!cursor) {
              resolve();
              return;
            }
            if (String(cursor.primaryKey).startsWith(prefix)) {
              store.delete(cursor.primaryKey);
            }
            cursor.continue();
          };
          cursorReq.onerror = () => reject(cursorReq.error);
        });
        await done;
      } catch (_) {}
    },
  };
})();
