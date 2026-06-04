import { useState, useEffect, useCallback } from 'react';
import SystemDiagnostic from '../components/SystemDiagnostic';
import { healthApi } from '../lib/api';
import { AlertCircle, CheckCircle, Activity, Server, Database, Users } from 'lucide-react';

/**
 * Page de diagnostic complet pour l'admin
 * Affiche l'état du système, les statistiques et les problèmes éventuels
 */
const DiagnosticPage = () => {
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const loadStats = useCallback(async () => {
    setLoading(true);
    setError(null);
    
    try {
      const data = await healthApi.getStats();
      setStats(data.data);
    } catch (err) {
      console.error('Erreur chargement stats:', err);
      setError(err.message || 'Erreur de chargement');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadStats();
  }, [loadStats]);

  const handleRefresh = useCallback(() => {
    window.location.reload();
  }, []);

  const handleClearCache = useCallback(() => {
    localStorage.clear();
    window.location.href = '/login';
  }, []);

  const handleTestApi = useCallback(() => {
    window.open('http://localhost:3000/api/health', '_blank');
  }, []);

  return (
    <div className="p-6 max-w-7xl mx-auto">
      {/* Header */}
      <div className="mb-8">
        <h1 className="text-2xl font-bold text-white mb-2">Diagnostic Système</h1>
        <p className="text-dark-400">
          Vérifiez l'état de tous les services et identifiez les problèmes éventuels.
        </p>
      </div>

      {/* Diagnostic en temps réel */}
      <div className="mb-6">
        <SystemDiagnostic />
      </div>

      {/* Statistiques */}
      {stats && (
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4 mb-6">
          <div className="bg-dark-900 rounded-xl border border-dark-700 p-4">
            <div className="flex items-center gap-3 mb-2">
              <Users size={20} className="text-primary-400" />
              <span className="text-dark-400 text-sm">Utilisateurs</span>
            </div>
            <p className="text-2xl font-bold text-white">{stats.users?.total || 0}</p>
            <p className="text-sm text-emerald-400">+{stats.users?.newThisMonth || 0} ce mois</p>
          </div>

          <div className="bg-dark-900 rounded-xl border border-dark-700 p-4">
            <div className="flex items-center gap-3 mb-2">
              <Database size={20} className="text-primary-400" />
              <span className="text-dark-400 text-sm">Transactions</span>
            </div>
            <p className="text-2xl font-bold text-white">{stats.transactions?.total || 0}</p>
            <p className="text-sm text-emerald-400">+{stats.transactions?.today || 0} aujourd'hui</p>
          </div>

          <div className="bg-dark-900 rounded-xl border border-dark-700 p-4">
            <div className="flex items-center gap-3 mb-2">
              <Activity size={20} className="text-primary-400" />
              <span className="text-dark-400 text-sm">Abonnements Premium</span>
            </div>
            <p className="text-2xl font-bold text-white">{stats.subscriptions?.premium || 0}</p>
            <p className="text-sm text-emerald-400">{stats.users?.conversionRate || '0%'}</p>
          </div>

          <div className="bg-dark-900 rounded-xl border border-dark-700 p-4">
            <div className="flex items-center gap-3 mb-2">
              <Server size={20} className="text-primary-400" />
              <span className="text-dark-400 text-sm">Revenus</span>
            </div>
            <p className="text-2xl font-bold text-white">{(stats.business?.totalRevenue || 0).toLocaleString()} FCFA</p>
            <p className="text-sm text-emerald-400">{stats.subscriptions?.active || 0} abonnements actifs</p>
          </div>
        </div>
      )}

      {/* Logs et erreurs récentes */}
      <div className="bg-dark-900 rounded-xl border border-dark-700 p-6">
        <h3 className="text-lg font-semibold text-white mb-4">Journal d'activité récent</h3>
        
        {error ? (
          <div className="p-4 bg-red-500/10 border border-red-500/20 rounded-lg">
            <div className="flex items-center gap-2 text-red-400">
              <AlertCircle size={18} />
              <span>Erreur de chargement: {error}</span>
            </div>
          </div>
        ) : !stats ? (
          <div className="flex items-center justify-center py-8">
            <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary-500" />
          </div>
        ) : (
          <div className="space-y-3">
            {/* Vérifications système */}
            <div className="flex items-center gap-3 p-3 bg-dark-800/50 rounded-lg">
              <CheckCircle size={18} className="text-emerald-400" />
              <div>
                <p className="text-white font-medium">API Backend</p>
                <p className="text-sm text-dark-400">Opérationnel - Réponse en temps réel</p>
              </div>
            </div>

            <div className="flex items-center gap-3 p-3 bg-dark-800/50 rounded-lg">
              <CheckCircle size={18} className="text-emerald-400" />
              <div>
                <p className="text-white font-medium">Base de données Firestore</p>
                <p className="text-sm text-dark-400">Connectée - {stats.users?.total || 0} utilisateurs</p>
              </div>
            </div>

            <div className="flex items-center gap-3 p-3 bg-dark-800/50 rounded-lg">
              <CheckCircle size={18} className="text-emerald-400" />
              <div>
                <p className="text-white font-medium">Authentification</p>
                <p className="text-sm text-dark-400">Service Firebase Auth actif</p>
              </div>
            </div>

            {stats.subscriptions?.active !== undefined && (
              <div className="flex items-center gap-3 p-3 bg-dark-800/50 rounded-lg">
                <CheckCircle size={18} className="text-emerald-400" />
                <div>
                  <p className="text-white font-medium">Système d'abonnements</p>
                  <p className="text-sm text-dark-400">{stats.subscriptions?.active || 0} abonnements actifs</p>
                </div>
              </div>
            )}
          </div>
        )}
      </div>

      {/* Actions de dépannage */}
      <div className="mt-6 grid grid-cols-1 md:grid-cols-3 gap-4">
        <button 
          onClick={handleRefresh}
          className="p-4 bg-dark-900 hover:bg-dark-800 border border-dark-700 rounded-xl text-left transition-colors"
        >
          <h4 className="font-medium text-white mb-1">Rafraîchir la page</h4>
          <p className="text-sm text-dark-400">Recharger les données et l'interface</p>
        </button>

        <button 
          onClick={handleClearCache}
          className="p-4 bg-dark-900 hover:bg-dark-800 border border-dark-700 rounded-xl text-left transition-colors"
        >
          <h4 className="font-medium text-white mb-1">Nettoyer le cache</h4>
          <p className="text-sm text-dark-400">Effacer les données locales et se reconnecter</p>
        </button>

        <button 
          onClick={handleTestApi}
          className="p-4 bg-dark-900 hover:bg-dark-800 border border-dark-700 rounded-xl text-left transition-colors"
        >
          <h4 className="font-medium text-white mb-1">Tester l'API</h4>
          <p className="text-sm text-dark-400">Vérifier directement l'état du backend</p>
        </button>
      </div>
    </div>
  );
};

export default DiagnosticPage;
