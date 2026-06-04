import { useState, useEffect } from 'react';
import { ScrollText, ChevronLeft, ChevronRight, RefreshCw, AlertCircle } from 'lucide-react';
import { adminApi } from '../lib/api';

export default function AuditLogPage() {
  const [logs, setLogs] = useState([]);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1, hasMore: false });

  useEffect(() => { loadLogs(); }, [page]);

  const loadLogs = async () => {
    try {
      setLoading(true);
      setError(null);
      const res = await adminApi.getAuditLogs({ page, limit: 50 });
      
      // Gérer la réponse de l'API
      if (res.success && res.data) {
        setLogs(Array.isArray(res.data) ? res.data : []);
        // Estimer la pagination (l'API ne retourne pas les infos de pagination)
        setPagination({
          page,
          total: res.data.length >= 50 ? page * 50 : page * res.data.length,
          totalPages: res.data.length >= 50 ? page + 1 : page,
          hasMore: res.data.length >= 50
        });
      } else {
        setLogs([]);
        setError('Format de réponse invalide');
      }
    } catch (err) {
      console.error('Erreur lors du chargement des logs:', err);
      setError(err.message || 'Erreur lors du chargement des logs');
      setLogs([]);
    } finally {
      setLoading(false);
    }
  };

  const fmtDate = (d) => {
    if (!d) return '-';
    try {
      return new Date(d).toLocaleString('fr-FR', {
        day: '2-digit',
        month: '2-digit',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
        second: '2-digit'
      });
    } catch {
      return '-';
    }
  };

  const actionBadge = (action) => {
    const colors = {
      LOGIN_SUCCESS: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      LOGIN_FAILED: 'bg-red-500/10 text-red-400 border-red-500/20',
      ADMIN_CREATED: 'bg-blue-500/10 text-blue-400 border-blue-500/20',
      ADMIN_UPDATED: 'bg-primary-500/10 text-primary-400 border-primary-500/20',
      ADMIN_DELETED: 'bg-red-500/10 text-red-400 border-red-500/20',
      ADMIN_SEEDED: 'bg-purple-500/10 text-purple-400 border-purple-500/20',
      USER_CREATED: 'bg-green-500/10 text-green-400 border-green-500/20',
      USER_UPDATED: 'bg-yellow-500/10 text-yellow-400 border-yellow-500/20',
      USER_DELETED: 'bg-red-500/10 text-red-400 border-red-500/20',
      SUBSCRIPTION_CREATED: 'bg-blue-500/10 text-blue-400 border-blue-500/20',
      SUBSCRIPTION_UPDATED: 'bg-purple-500/10 text-purple-400 border-purple-500/20',
      SUBSCRIPTION_CANCELLED: 'bg-orange-500/10 text-orange-400 border-orange-500/20',
      TRANSACTION_CREATED: 'bg-cyan-500/10 text-cyan-400 border-cyan-500/20',
      TEST_AUDIT_LOG: 'bg-gray-500/10 text-gray-400 border-gray-500/20'
    };
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${colors[action] || 'bg-dark-700 text-dark-400 border-dark-600'}`}>{action}</span>;
  };

  const formatDetails = (details) => {
    if (!details) return '-';
    try {
      if (typeof details === 'string') return details;
      if (typeof details === 'object') {
        return JSON.stringify(details, null, 0).slice(0, 100) + (JSON.stringify(details).length > 100 ? '...' : '');
      }
      return String(details).slice(0, 100) + (String(details).length > 100 ? '...' : '');
    } catch {
      return String(details).slice(0, 100) + '...';
    }
  };

  const formatPerformedBy = (performedBy, email) => {
    if (performedBy === 'system') return 'Système';
    if (email) return email;
    if (performedBy && performedBy.length > 12) return performedBy.slice(0, 12) + '...';
    return performedBy || '-';
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <ScrollText className="w-6 h-6 text-purple-400" />
            Journal d'audit
          </h1>
          <p className="text-dark-400 mt-1">Historique des actions administratives</p>
        </div>
        <button 
          onClick={loadLogs} 
          disabled={loading}
          className="flex items-center gap-2 px-3 py-2 bg-dark-800 border border-dark-600 rounded-lg text-sm text-dark-300 hover:text-white hover:border-dark-500 transition disabled:opacity-50 disabled:cursor-not-allowed"
        >
          <RefreshCw size={14} className={loading ? 'animate-spin' : ''} />
          Actualiser
        </button>
      </div>

      {error && (
        <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg flex items-start gap-3">
          <AlertCircle size={16} className="mt-0.5" />
          <div>
            <p className="font-medium">Erreur de chargement</p>
            <p className="text-sm mt-1">{error}</p>
          </div>
        </div>
      )}

      <div className="bg-dark-900 border border-dark-700 rounded-xl overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-dark-700">
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Date</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Action</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Admin ID</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Exécuté par</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Détails</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">
                  <div className="flex items-center justify-center gap-2">
                    <div className="animate-spin rounded-full h-4 w-4 border-b-2 border-purple-500"></div>
                    Chargement...
                  </div>
                </td></tr>
              ) : logs.length === 0 ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">
                  <div className="flex flex-col items-center gap-2">
                    <ScrollText size={32} className="text-dark-600" />
                    <p>Aucun log d'audit trouvé</p>
                    <p className="text-xs text-dark-500">Les actions administratives apparaîtront ici</p>
                  </div>
                </td></tr>
              ) : logs.map((log, index) => (
                <tr key={log.id || index} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3 text-sm text-dark-300 whitespace-nowrap">{fmtDate(log.timestamp)}</td>
                  <td className="px-5 py-3">{actionBadge(log.action)}</td>
                  <td className="px-5 py-3 text-xs text-dark-400 font-mono">{log.adminId ? (log.adminId.length > 12 ? log.adminId.slice(0, 12) + '...' : log.adminId) : '-'}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">{formatPerformedBy(log.performedBy, log.email)}</td>
                  <td className="px-5 py-3 text-xs text-dark-400 max-w-xs truncate" title={typeof log.details === 'object' ? JSON.stringify(log.details) : log.details}>
                    {formatDetails(log.details)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        
        {/* Pagination */}
        <div className="flex items-center justify-between px-5 py-3 border-t border-dark-700">
          <p className="text-sm text-dark-400">
            Page {pagination.page} {pagination.hasMore && '(plus de pages disponibles)'}
          </p>
          <div className="flex gap-2">
            <button 
              onClick={() => setPage(p => Math.max(1, p - 1))} 
              disabled={page <= 1 || loading}
              className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30 disabled:cursor-not-allowed"
            >
              <ChevronLeft size={16} />
            </button>
            <button 
              onClick={() => setPage(p => p + 1)} 
              disabled={!pagination.hasMore || loading}
              className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30 disabled:cursor-not-allowed"
            >
              <ChevronRight size={16} />
            </button>
          </div>
        </div>
      </div>

      {/* Info Card */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
        <div className="flex items-start gap-3">
          <ScrollText className="w-5 h-5 text-purple-400 mt-0.5" />
          <div>
            <h3 className="font-semibold text-white mb-2">À propos du journal d'audit</h3>
            <ul className="text-sm text-dark-300 space-y-1">
              <li>• Enregistre toutes les actions administratives importantes</li>
              <li>• Inclut les connexions, créations, modifications et suppressions</li>
              <li>• Les logs sont triés par date (du plus récent au plus ancien)</li>
              <li>• Les données sont conservées pour traçabilité et sécurité</li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  );
}
