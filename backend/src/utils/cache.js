/**
 * Système de caching simple en mémoire pour les données fréquemment accédées
 * Réduit les requêtes Firestore et améliore les performances
 */

class Cache {
  constructor() {
    this.cache = new Map();
    this.defaultTTL = 5 * 60 * 1000; // 5 minutes par défaut
  }

  /**
   * Générer une clé de cache
   */
  generateKey(prefix, params) {
    const sortedParams = Object.keys(params || {})
      .sort()
      .map(key => `${key}:${params[key]}`)
      .join('|');
    return `${prefix}:${sortedParams}`;
  }

  /**
   * Récupérer une valeur du cache
   */
  get(key) {
    const entry = this.cache.get(key);
    if (!entry) return null;

    // Vérifier si l'entrée a expiré
    if (Date.now() > entry.expiresAt) {
      this.cache.delete(key);
      return null;
    }

    return entry.value;
  }

  /**
   * Définir une valeur dans le cache
   */
  set(key, value, ttl = this.defaultTTL) {
    this.cache.set(key, {
      value,
      expiresAt: Date.now() + ttl,
      createdAt: Date.now(),
    });
  }

  /**
   * Supprimer une entrée du cache
   */
  delete(key) {
    this.cache.delete(key);
  }

  /**
   * Vider tout le cache
   */
  clear() {
    this.cache.clear();
  }

  /**
   * Vider les entrées expirées
   */
  clearExpired() {
    const now = Date.now();
    for (const [key, entry] of this.cache.entries()) {
      if (now > entry.expiresAt) {
        this.cache.delete(key);
      }
    }
  }

  /**
   * Obtenir des statistiques sur le cache
   */
  getStats() {
    let expired = 0;
    const now = Date.now();
    
    for (const entry of this.cache.values()) {
      if (now > entry.expiresAt) expired++;
    }

    return {
      size: this.cache.size,
      expired,
      valid: this.cache.size - expired,
    };
  }

  /**
   * Wrapper pour exécuter une fonction avec cache
   */
  async withCache(key, fn, ttl = this.defaultTTL) {
    // Vérifier le cache
    const cached = this.get(key);
    if (cached !== null) {
      return cached;
    }

    // Exécuter la fonction
    const result = await fn();

    // Mettre en cache
    this.set(key, result, ttl);

    return result;
  }
}

// Instance singleton
const cache = new Cache();

// Nettoyer le cache toutes les 10 minutes
setInterval(() => {
  cache.clearExpired();
}, 10 * 60 * 1000);

module.exports = cache;
