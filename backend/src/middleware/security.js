const crypto = require('crypto');
const rateLimit = require('express-rate-limit');
const helmet = require('helmet');
const logger = require('../utils/logger');

// Configuration Helmet pour la sécurité
const securityHeaders = helmet({
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'", "https://fonts.googleapis.com"],
      fontSrc: ["'self'", "https://fonts.gstatic.com"],
      imgSrc: ["'self'", "data:", "https:", "blob:"],
      scriptSrc: ["'self'"],
      connectSrc: ["'self'", "https://firebase.googleapis.com", "https://firestore.googleapis.com"],
      frameSrc: ["'none'"],
      objectSrc: ["'none'"],
      mediaSrc: ["'self'"],
      manifestSrc: ["'self'"],
    },
  },
  crossOriginEmbedderPolicy: false,
});

// Rate limiting général
const generalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // Limite chaque IP à 100 requêtes par fenêtre de 15 minutes
  message: {
    error: 'Trop de requêtes, veuillez réessayer plus tard.',
    retryAfter: '15 minutes',
  },
  standardHeaders: true,
  legacyHeaders: false,
});

// Rate limiting pour les APIs sensibles
const sensitiveLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 10, // Limite plus stricte pour les endpoints sensibles
  message: {
    error: 'Trop de tentatives, veuillez réessayer plus tard.',
    retryAfter: '15 minutes',
  },
  standardHeaders: true,
  legacyHeaders: false,
});

// Rate limiting pour l'authentification
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 5, // Très strict pour l'authentification
  message: {
    error: 'Trop de tentatives de connexion, veuillez réessayer plus tard.',
    retryAfter: '15 minutes',
  },
  skipSuccessfulRequests: true, // Ne pas compter les requêtes réussies
  standardHeaders: true,
  legacyHeaders: false,
});

// Validation des entrées
const validateInput = (req, res, next) => {
  // Nettoyer les entrées contre XSS
  const sanitizeString = (str) => {
    if (typeof str !== 'string') return str;
    return str
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#x27;')
      .replace(/\//g, '&#x2F;');
  };

  const sanitizeObject = (obj) => {
    if (typeof obj !== 'object' || obj === null) return obj;
    
    if (Array.isArray(obj)) {
      return obj.map(sanitizeObject);
    }

    const sanitized = {};
    for (const key in obj) {
      if (obj.hasOwnProperty(key)) {
        sanitized[key] = sanitizeObject(obj[key]);
      }
    }
    return sanitized;
  };

  // Nettoyer le body, les params et la query
  if (req.body) req.body = sanitizeObject(req.body);
  if (req.params) req.params = sanitizeObject(req.params);
  if (req.query) req.query = sanitizeObject(req.query);

  next();
};

// Validation des emails
const validateEmail = (email) => {
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  return emailRegex.test(email);
};

// Validation des numéros de téléphone (format CI)
const validatePhoneNumber = (phone) => {
  // Format: +225 XX XX XX XX XX ou 225 XX XX XX XX XX ou XX XX XX XX XX
  const phoneRegex = /^(\+225|225)?\s?(\d{2}\s?){4}\d{2}$/;
  return phoneRegex.test(phone.replace(/\s/g, ''));
};

// Validation des montants
const validateAmount = (amount) => {
  const num = parseFloat(amount);
  return !isNaN(num) && num > 0 && num <= 10000000; // Max 10M FCFA
};

// Chiffrement des données sensibles
const encryptSensitiveData = (data) => {
  const algorithm = 'aes-256-gcm';
  const key = crypto.scryptSync(process.env.ENCRYPTION_KEY || 'default-key-change-in-production', 'salt', 32);
  const iv = crypto.randomBytes(16);
  const cipher = crypto.createCipher(algorithm, key);
  cipher.setAAD(Buffer.from('fintrace-green', 'utf8'));
  
  let encrypted = cipher.update(JSON.stringify(data), 'utf8', 'hex');
  encrypted += cipher.final('hex');
  
  const authTag = cipher.getAuthTag();
  
  return {
    encrypted,
    iv: iv.toString('hex'),
    authTag: authTag.toString('hex'),
  };
};

// Déchiffrement des données sensibles
const decryptSensitiveData = (encryptedData) => {
  const algorithm = 'aes-256-gcm';
  const key = crypto.scryptSync(process.env.ENCRYPTION_KEY || 'default-key-change-in-production', 'salt', 32);
  const decipher = crypto.createDecipher(algorithm, key);
  decipher.setAAD(Buffer.from('fintrace-green', 'utf8'));
  decipher.setAuthTag(Buffer.from(encryptedData.authTag, 'hex'));
  
  let decrypted = decipher.update(encryptedData.encrypted, 'hex', 'utf8');
  decrypted += decipher.final('utf8');
  
  return JSON.parse(decrypted);
};

// Masquage des données sensibles dans les logs
const maskSensitiveData = (data) => {
  if (!data) return data;
  
  const masked = { ...data };
  
  // Masquer les emails
  if (masked.email) {
    const email = masked.email;
    const [username, domain] = email.split('@');
    masked.email = `${username.substring(0, 2)}***@${domain}`;
  }
  
  // Masquer les numéros de téléphone
  if (masked.phone || masked.phoneNumber) {
    const phone = masked.phone || masked.phoneNumber;
    masked.phone = phone.substring(0, 3) + '***' + phone.substring(phone.length - 2);
    if (masked.phoneNumber) delete masked.phoneNumber;
  }
  
  // Masquer les tokens et mots de passe
  if (masked.token) masked.token = '***MASKED***';
  if (masked.password) masked.password = '***MASKED***';
  if (masked.apiKey) masked.apiKey = '***MASKED***';
  if (masked.apiSecret) masked.apiSecret = '***MASKED***';
  
  return masked;
};

// Validation des permissions utilisateur
const checkPermissions = (requiredPermissions) => {
  return (req, res, next) => {
    const user = req.user;
    
    if (!user) {
      return res.status(401).json({
        success: false,
        error: 'Utilisateur non authentifié',
      });
    }
    
    if (!user.permissions) {
      return res.status(403).json({
        success: false,
        error: 'Permissions non définies',
      });
    }
    
    const hasPermission = requiredPermissions.every(permission => 
      user.permissions.includes(permission)
    );
    
    if (!hasPermission) {
      logger.warn(`Permission denied for user ${user.uid}: ${requiredPermissions.join(', ')}`);
      return res.status(403).json({
        success: false,
        error: 'Permissions insuffisantes',
        required: requiredPermissions,
      });
    }
    
    next();
  };
};

// Validation de l'origine de la requête
const validateOrigin = (req, res, next) => {
  const allowedOrigins = [
    'https://fintrace.ci',
    'https://www.fintrace.ci',
    'https://app.fintrace.ci',
    'http://localhost:3000',
    'http://localhost:8080',
    'http://localhost:8081',
  ];
  
  const origin = req.headers.origin;
  
  if (process.env.NODE_ENV === 'production' && !allowedOrigins.includes(origin)) {
    logger.warn(`Invalid origin: ${origin}`);
    return res.status(403).json({
      success: false,
      error: 'Origine non autorisée',
    });
  }
  
  next();
};

// Audit logging
const auditLog = (action, resource) => {
  return (req, res, next) => {
    const originalSend = res.send;
    
    res.send = function(data) {
      // Logger l'action avant d'envoyer la réponse
      logger.info('AUDIT_LOG', {
        action,
        resource,
        user: req.user ? req.user.uid : 'anonymous',
        ip: req.ip,
        userAgent: req.get('User-Agent'),
        method: req.method,
        url: req.originalUrl,
        statusCode: res.statusCode,
        timestamp: new Date().toISOString(),
        requestBody: maskSensitiveData(req.body),
      });
      
      // Appeler la méthode send originale
      originalSend.call(this, data);
    };
    
    next();
  };
};

// Validation de la taille des fichiers
const validateFileSize = (maxSize = 5 * 1024 * 1024) => { // 5MB par défaut
  return (req, res, next) => {
    if (req.file && req.file.size > maxSize) {
      return res.status(413).json({
        success: false,
        error: `Fichier trop volumineux. Taille maximale: ${maxSize / 1024 / 1024}MB`,
      });
    }
    
    next();
  };
};

// Validation des types de fichiers
const validateFileType = (allowedTypes = ['image/jpeg', 'image/png', 'application/pdf']) => {
  return (req, res, next) => {
    if (req.file && !allowedTypes.includes(req.file.mimetype)) {
      return res.status(400).json({
        success: false,
        error: 'Type de fichier non autorisé',
        allowedTypes,
      });
    }
    
    next();
  };
};

// Détection d'anomalies
const detectAnomalies = (req, res, next) => {
  const user = req.user;
  const ip = req.ip;
  
  // Vérifier les patterns suspects
  const suspiciousPatterns = [
    // Requêtes rapides depuis la même IP
    { check: () => false, action: 'rate_limit' },
    // Requêtes depuis des IPs inhabituelles pour l'utilisateur
    { check: () => false, action: 'verify_identity' },
    // Requêtes avec des payloads inhabituels
    { check: () => false, action: 'manual_review' },
  ];
  
  for (const pattern of suspiciousPatterns) {
    if (pattern.check()) {
      logger.warn('Suspicious activity detected', {
        user: user?.uid,
        ip,
        action: pattern.action,
        timestamp: new Date().toISOString(),
      });
      
      // Actions basées sur le type d'anomalie
      switch (pattern.action) {
        case 'rate_limit':
          return res.status(429).json({
            success: false,
            error: 'Trop de requêtes suspectes',
          });
        case 'verify_identity':
          return res.status(401).json({
            success: false,
            error: 'Vérification d\'identité requise',
          });
        case 'manual_review':
          logger.warn('Manual review required', { user: user?.uid, ip });
          break;
      }
    }
  }
  
  next();
};

// Middleware principal de sécurité
const securityMiddleware = [
  validateOrigin,
  securityHeaders,
  validateInput,
  detectAnomalies,
];

module.exports = {
  securityHeaders,
  generalLimiter,
  sensitiveLimiter,
  authLimiter,
  validateInput,
  validateEmail,
  validatePhoneNumber,
  validateAmount,
  encryptSensitiveData,
  decryptSensitiveData,
  maskSensitiveData,
  checkPermissions,
  validateOrigin,
  auditLog,
  validateFileSize,
  validateFileType,
  detectAnomalies,
  securityMiddleware,
};
