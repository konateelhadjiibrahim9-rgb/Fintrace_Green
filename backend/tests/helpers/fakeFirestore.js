/**
 * Mini Firestore en mémoire pour les tests unitaires : collection/doc,
 * get/set/update et runTransaction. Sans isolation concurrente : il vérifie la
 * logique métier, pas l'atomicité réelle de Firestore.
 */
function createFakeDb() {
  const store = new Map(); // "collection/id" -> data
  let autoId = 0;

  const docRef = (collection, id) => ({
    id,
    path: `${collection}/${id}`,
    async get() {
      const data = store.get(`${collection}/${id}`);
      return { exists: data !== undefined, id, data: () => (data === undefined ? undefined : { ...data }) };
    },
    async set(data) {
      store.set(`${collection}/${id}`, { ...data });
    },
    async update(patch) {
      const key = `${collection}/${id}`;
      if (!store.has(key)) throw new Error(`NOT_FOUND ${key}`);
      store.set(key, { ...store.get(key), ...patch });
    },
  });

  return {
    store,
    collection(name) {
      return {
        doc(id) {
          return docRef(name, id === undefined ? `auto-${++autoId}` : String(id));
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        get: (ref) => ref.get(),
        set: (ref, data) => ref.set(data),
        update: (ref, patch) => ref.update(patch),
      };
      return fn(tx);
    },
  };
}

module.exports = { createFakeDb };
