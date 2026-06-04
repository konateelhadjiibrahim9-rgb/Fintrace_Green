/**
 * Gestionnaire d'erreurs pour l'admin-panel
 * Affiche les erreurs de manière informative au lieu de les masquer
 */

/**
 * Capture et affiche les détails d'une erreur API
 * @param {Error} error - L'erreur capturée
 * @param {string} context - Contexte de l'opération (ex: "Chargement des utilisateurs")
 */
export function handleApiError(error, context) {
  console.error(`❌ Erreur lors de ${context}:`, error);

  let message = 'Une erreur est survenue';
  let details = '';

  if (error.response) {
    // Erreur avec réponse du serveur
    const { status, data } = error.response;
    
    switch (status) {
      case 401:
        message = 'Session expirée';
        details = 'Veuillez vous reconnecter';
        // Redirection vers login
        window.location.href = '/login';
        break;
      case 403:
        message = 'Accès refusé';
        details = data?.message || 'Vous n\'avez pas les permissions nécessaires';
        break;
      case 404:
        message = 'Ressource non trouvée';
        details = data?.message || 'La ressource demandée n\'existe pas';
        break;
      case 500:
        message = 'Erreur serveur';
        details = data?.message || 'Une erreur interne est survenue';
        break;
      default:
        message = `Erreur ${status}`;
        details = data?.message || 'Une erreur inattendue est survenue';
    }
  } else if (error.request) {
    // Pas de réponse du serveur
    message = 'Connexion impossible';
    details = 'Le serveur ne répond pas. Vérifiez votre connexion.';
  } else {
    // Erreur de configuration
    message = 'Erreur de requête';
    details = error.message;
  }

  // Afficher dans la console avec plus de détails
  console.error(`📡 ${context}`);
  console.error(`   Message: ${message}`);
  console.error(`   Détails: ${details}`);
  if (error.response?.data) {
    console.error(`   Réponse:`, error.response.data);
  }

  // Retourner l'information pour affichage UI si nécessaire
  return { message, details, originalError: error };
}

/**
 * Wrapper pour les appels API avec gestion d'erreurs
 * @param {Function} apiCall - Fonction d'appel API
 * @param {string} context - Contexte de l'opération
 * @param {Function} setError - Fonction pour définir l'erreur dans le state (optionnel)
 */
export async function apiCallWithErrorHandling(apiCall, context, setError = null) {
  try {
    const result = await apiCall();
    return { success: true, data: result };
  } catch (error) {
    const errorInfo = handleApiError(error, context);
    
    if (setError) {
      setError(errorInfo);
    }
    
    return { success: false, error: errorInfo };
  }
}

/**
 * Hook pour afficher une notification d'erreur
 * @param {string} message - Message principal
 * @param {string} details - Détails de l'erreur
 */
export function showErrorNotification(message, details = '') {
  // Créer une notification toast
  const notification = document.createElement('div');
  notification.className = 'fixed top-4 right-4 z-50 max-w-md';
  notification.innerHTML = `
    <div class="bg-red-500/10 border border-red-500/20 rounded-lg p-4 shadow-lg">
      <div class="flex items-start gap-3">
        <span class="text-red-400 text-xl">❌</span>
        <div>
          <h4 class="text-red-400 font-medium">${message}</h4>
          ${details ? `<p class="text-red-300/80 text-sm mt-1">${details}</p>` : ''}
        </div>
        <button onclick="this.parentElement.parentElement.parentElement.remove()" class="text-red-400/50 hover:text-red-400 ml-auto">✕</button>
      </div>
    </div>
  `;
  
  document.body.appendChild(notification);
  
  // Auto-supprimer après 5 secondes
  setTimeout(() => {
    notification.remove();
  }, 5000);
}
