module.exports = (req, res, next) => {
  // Vérifier si l'utilisateur est un administrateur
  if (req.user && req.user.role === 'admin') {
    next();
  } else {
    res.status(403).json({ error: 'Accès refusé: Administrateur requis' });
  }
};
