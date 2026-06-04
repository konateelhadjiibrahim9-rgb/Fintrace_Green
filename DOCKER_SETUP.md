# 🐳 Docker Setup - FinTrace Green

Ce guide explique comment utiliser Docker pour le développement et le déploiement de FinTrace Green.

## 📋 Prérequis

- Docker Desktop installé ([https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop))
- Docker Compose (inclus avec Docker Desktop)

## 🚀 Démarrage rapide

### 1. Configuration des variables d'environnement

Assurez-vous que le fichier `backend/.env` existe avec les variables nécessaires :

```bash
cp backend/.env.example backend/.env
# Éditez backend/.env avec vos configurations Firebase
```

### 2. Lancer tous les services

```bash
docker compose up -d
```

Cela démarre :
- **Backend API** sur http://localhost:3000
- **Admin Panel** sur http://localhost:5174

### 3. Vérifier les logs

```bash
# Logs de tous les services
docker compose logs -f

# Logs du backend uniquement
docker compose logs -f backend

# Logs de l'admin panel uniquement
docker compose logs -f admin
```

### 4. Arrêter les services

```bash
docker compose down
```

## 🔧 Commandes utiles

### Build des images

```bash
# Rebuild complet (sans cache)
docker compose build --no-cache

# Build d'un service spécifique
docker compose build backend
```

### Gestion des containers

```bash
# Voir les containers actifs
docker compose ps

# Redémarrer un service
docker compose restart backend

# Entrer dans un container
docker compose exec backend sh
```

### Nettoyage

```bash
# Arrêter et supprimer les containers
docker compose down

# Arrêter, supprimer containers et volumes
docker compose down -v

# Supprimer toutes les images non utilisées
docker image prune -a
```

## 🏗️ Architecture Docker

```
fintrace-green/
├── docker-compose.yml          # Orchestration des services
├── backend/
│   ├── Dockerfile              # Image backend Node.js
│   └── .dockerignore           # Fichiers ignorés
└── admin-panel/
    ├── Dockerfile              # Image admin panel Vite.js
    └── .dockerignore           # Fichiers ignorés
```

## 📦 Services

### Backend API

- **Image** : Node.js 18 Alpine
- **Port** : 3000
- **Health check** : http://localhost:3000/health
- **Restart policy** : unless-stopped

### Admin Panel

- **Image** : Node.js 18 Alpine
- **Port** : 5174
- **Dépend de** : backend
- **Restart policy** : unless-stopped

## 🔒 Sécurité

- Les fichiers `.env` ne sont pas copiés dans les images Docker
- Les clés Firebase sont injectées via variables d'environnement
- Les containers tournent en mode non-root (recommandé pour production)

## 🚢 Déploiement

### Render

1. Connecter votre repo GitHub à Render
2. Créer un "Web Service" avec le Dockerfile du backend
3. Définir les variables d'environnement dans Render
4. Déployer l'admin panel de manière similaire

### AWS ECS

```bash
# Build et push vers ECR
docker build -t fintrace-backend ./backend
docker tag fintrace-backend:latest <your-ecr-repo>/fintrace-backend:latest
docker push <your-ecr-repo>/fintrace-backend:latest
```

### Heroku

```bash
# Créer les apps
heroku create fintrace-backend
heroku create fintrace-admin

# Déployer
heroku container:push web --app fintrace-backend
heroku container:release web --app fintrace-backend
```

## 🐛 Dépannage

### Port déjà utilisé

```bash
# Vérifier ce qui utilise le port
lsof -i :3000
lsof -i :5174

# Changer les ports dans docker-compose.yml
ports:
  - "3001:3000"  # Backend sur 3001
```

### Erreur de connexion Firebase

Vérifiez que les variables d'environnement dans `backend/.env` sont correctes :
- `FIREBASE_PROJECT_ID`
- `FIREBASE_CLIENT_EMAIL`
- `FIREBASE_PRIVATE_KEY`

### Container ne démarre pas

```bash
# Voir les logs détaillés
docker compose logs backend

# Vérifier les variables d'environnement
docker compose exec backend env
```

## 📚 Ressources

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Node.js Docker Best Practices](https://github.com/nodejs/docker-node/blob/main/README.md)

## 🤝 Contribution

Pour le développement avec hot-reload, utilisez les volumes dans docker-compose.yml :

```yaml
volumes:
  - ./backend:/app
  - /app/node_modules
```

Cela permet de voir les changements en temps réel sans rebuild.
