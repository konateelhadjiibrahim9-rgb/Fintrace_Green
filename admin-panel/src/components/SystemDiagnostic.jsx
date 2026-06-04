import { useState, useEffect } from 'react';
import { AlertCircle, CheckCircle, Loader2, RefreshCw, Server, Database, Shield, Activity } from 'lucide-react';
import { healthApi } from "../lib/api";

/**
 * Composant de diagnostic système pour l'espace admin
 * Affiche l'état de tous les services et permet de tester la connexion
 */
export default function SystemDiagnostic() {
  const [status, setStatus] = useState('loading'); // loading, ok, error
  const [diagnostics, setDiagnostics] = useState({
    backend: { status: 'unknown', message: 'Non testé' },
    database: { status: 'unknown', message: 'Non testé' },
    auth: { status: 'unknown', message: 'Non testé' },
    tracking: { status: 'unknown', message: 'Non testé' },
  });
  const [lastCheck, setLastCheck] = useState(null);
  const [error, setError] = useState(null);

  const runDiagnostic = async () => {
    setStatus('loading');
    setError(null);

    const newDiagnostics = { ...diagnostics };

    try {
      // 1. Test Backend
      try {
        const health = await healthApi.check();
        newDiagnostics.backend = { 
          status: 'ok', 
          message: `OK - ${health.data?.version || 'v1.0'}` 
        };
      } catch (err) {
        newDiagnostics.backend = { 
          status: 'error', 
          message: err.message || 'Connexion impossible' 
        };
      }

      // 2. Test Database (via endpoint admin)
      try {
        const stats = await healthApi.getStats();
        newDiagnostics.database = { 
          status: 'ok', 
          message: `Connectée - ${stats.data?.totalUsers || 0} utilisateurs` 
        };
      } catch (err) {
        newDiagnostics.database = { 
          status: 'error', 
          message: err.response?.status === 401 ? 'Auth requise' : (err.message || 'Erreur connexion') 
        };
      }

      // 3. Test Auth (vérifie si token valide)
      const token = localStorage.getItem('admin_token');
      if (token) {
        try {
          await healthApi.verifyToken();
          newDiagnostics.auth = { 
            status: 'ok', 
            message: 'Token valide' 
          };
        } catch (err) {
          newDiagnostics.auth = { 
            status: 'warning', 
            message: err.response?.status === 401 ? 'Token expiré' : 'Token invalide' 
          };
        }
      } else {
        newDiagnostics.auth = { 
          status: 'error', 
          message: 'Non connecté' 
        };
      }

      // 4. Test Tracking
      try {
        await healthApi.getTrackingStatus();
        newDiagnostics.tracking = { 
          status: 'ok', 
          message: 'Service actif' 
        };
      } catch (err) {
        newDiagnostics.tracking = { 
          status: err.response?.status === 404 ? 'warning' : 'error', 
          message: err.response?.status === 404 ? 'Module non installé' : 'Erreur de service' 
        };
      }

      setDiagnostics(newDiagnostics);
      setLastCheck(new Date());
      
      // Déterminer le statut global
      const hasError = Object.values(newDiagnostics).some(d => d.status === 'error');
      const allOk = Object.values(newDiagnostics).every(d => d.status === 'ok');
      
      setStatus(hasError ? 'error' : (allOk ? 'ok' : 'warning'));

    } catch (err) {
      setStatus('error');
      setError(err.message);
    }
  };

  useEffect(() => {
    runDiagnostic();
    
    // Auto-refresh toutes les 30 secondes
    const interval = setInterval(runDiagnostic, 30000);
    return () => clearInterval(interval);
  }, []);

  const getStatusIcon = (status) => {
    switch (status) {
      case 'ok': return <CheckCircle size={20} className="text-emerald-400" />;
      case 'warning': return <AlertCircle size={20} className="text-orange-400" />;
      case 'error': return <AlertCircle size={20} className="text-red-400" />;
      default: return <Loader2 size={20} className="text-dark-400 animate-spin" />;
    }
  };

  const getStatusColor = (status) => {
    switch (status) {
      case 'ok': return 'bg-emerald-500/10 border-emerald-500/20';
      case 'warning': return 'bg-orange-500/10 border-orange-500/20';
      case 'error': return 'bg-red-500/10 border-red-500/20';
      default: return 'bg-dark-800/50 border-dark-700';
    }
  };

  return (
    <div className="bg-dark-900 rounded-xl border border-dark-700 p-6">
      <div className="flex items-center justify-between mb-6">
        <div className="flex items-center gap-3">
          <Activity size={24} className="text-primary-400" />
          <div>
            <h3 className="text-lg font-semibold text-white">Diagnostic Système</h3>
            {lastCheck && (
              <p className="text-sm text-dark-400">
                Dernière vérification: {lastCheck.toLocaleTimeString('fr-FR')}
              </p>
            )}
          </div>
        </div>
        
        <div className="flex items-center gap-3">
          {status === 'ok' && (
            <span className="flex items-center gap-1.5 text-emerald-400 text-sm">
              <CheckCircle size={16} /> Tous les systèmes opérationnels
            </span>
          )}
          {status === 'error' && (
            <span className="flex items-center gap-1.5 text-red-400 text-sm">
              <AlertCircle size={16} /> Problèmes détectés
            </span>
          )}
          {status === 'warning' && (
            <span className="flex items-center gap-1.5 text-orange-400 text-sm">
              <AlertCircle size={16} /> Avertissements
            </span>
          )}
          
          <button 
            onClick={runDiagnostic}
            disabled={status === 'loading'}
            className="p-2 bg-dark-800 hover:bg-dark-700 rounded-lg transition-colors disabled:opacity-50"
          >
            <RefreshCw size={18} className={`text-dark-300 ${status === 'loading' ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {error && (
        <div className="mb-4 p-3 bg-red-500/10 border border-red-500/20 rounded-lg">
          <p className="text-red-400 text-sm">{error}</p>
        </div>
      )}

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {/* Backend */}
        <div className={`p-4 rounded-lg border ${getStatusColor(diagnostics.backend.status)}`}>
          <div className="flex items-center gap-3 mb-2">
            <Server size={18} className="text-dark-400" />
            <span className="font-medium text-white">API Backend</span>
            {getStatusIcon(diagnostics.backend.status)}
          </div>
          <p className="text-sm text-dark-300">{diagnostics.backend.message}</p>
        </div>

        {/* Database */}
        <div className={`p-4 rounded-lg border ${getStatusColor(diagnostics.database.status)}`}>
          <div className="flex items-center gap-3 mb-2">
            <Database size={18} className="text-dark-400" />
            <span className="font-medium text-white">Base de données</span>
            {getStatusIcon(diagnostics.database.status)}
          </div>
          <p className="text-sm text-dark-300">{diagnostics.database.message}</p>
        </div>

        {/* Auth */}
        <div className={`p-4 rounded-lg border ${getStatusColor(diagnostics.auth.status)}`}>
          <div className="flex items-center gap-3 mb-2">
            <Shield size={18} className="text-dark-400" />
            <span className="font-medium text-white">Authentification</span>
            {getStatusIcon(diagnostics.auth.status)}
          </div>
          <p className="text-sm text-dark-300">{diagnostics.auth.message}</p>
        </div>

        {/* Tracking */}
        <div className={`p-4 rounded-lg border ${getStatusColor(diagnostics.tracking.status)}`}>
          <div className="flex items-center gap-3 mb-2">
            <Activity size={18} className="text-dark-400" />
            <span className="font-medium text-white">Module Tracking</span>
            {getStatusIcon(diagnostics.tracking.status)}
          </div>
          <p className="text-sm text-dark-300">{diagnostics.tracking.message}</p>
        </div>
      </div>

      {/* Instructions si problèmes */}
      {status === 'error' && (
        <div className="mt-4 p-4 bg-dark-800/50 rounded-lg">
          <h4 className="font-medium text-white mb-2">🔧 Actions recommandées:</h4>
          <ul className="space-y-1.5 text-sm text-dark-300">
            {diagnostics.backend.status === 'error' && (
              <li>• Vérifiez que le backend est démarré: <code className="bg-dark-900 px-1.5 py-0.5 rounded">npm run dev</code></li>
            )}
            {diagnostics.database.status === 'error' && (
              <li>• Vérifiez la configuration Firebase dans <code className="bg-dark-900 px-1.5 py-0.5 rounded">.env</code></li>
            )}
            {diagnostics.auth.status === 'error' && (
              <li>• Connectez-vous à l'espace admin</li>
            )}
            {diagnostics.auth.status === 'warning' && (
              <li>• Déconnectez-vous et reconnectez-vous pour rafraîchir le token</li>
            )}
          </ul>
        </div>
      )}
    </div>
  );
}
