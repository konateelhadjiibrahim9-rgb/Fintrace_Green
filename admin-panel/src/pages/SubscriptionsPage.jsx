import { useState, useEffect } from 'react';
import { Crown, Search, ChevronLeft, ChevronRight } from 'lucide-react';
import { subscriptionsApi } from '../lib/api';
import StatCard from '../components/StatCard';

export default function SubscriptionsPage() {
  const [subs, setSubs] = useState([]);
  const [stats, setStats] = useState(null);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [statusFilter, setStatusFilter] = useState('active_trial');
  const [loading, setLoading] = useState(true);

  useEffect(() => { loadData(); }, [pagination.page, statusFilter]);

  const loadData = async () => {
    try {
      setLoading(true);
      const [subsRes, statsRes] = await Promise.all([
        subscriptionsApi.getAll({ page: pagination.page, limit: 20, status: statusFilter || undefined }),
        subscriptionsApi.getStats(),
      ]);
      setSubs(subsRes.data.subscriptions);
      setPagination(subsRes.data.pagination);
      setStats(statsRes.data);
    } catch { } finally { setLoading(false); }
  };

  const handleRevoke = async (userId) => {
    if (!confirm('Révoquer cet abonnement ?')) return;
    await subscriptionsApi.revoke(userId);
    loadData();
  };

  const fmt = (n) => new Intl.NumberFormat('fr-FR').format(n || 0);
  const fmtCurrency = (n) => new Intl.NumberFormat('fr-FR', { style: 'currency', currency: 'XOF', maximumFractionDigits: 0 }).format(n || 0);
  const fmtDate = (d) => {
    if (!d) return '-';
    // Gérer les Timestamps Firestore (_seconds)
    if (typeof d === 'object' && d._seconds) {
      return new Date(d._seconds * 1000).toLocaleDateString('fr-FR');
    }
    // Gérer les dates ISO string
    return new Date(d).toLocaleDateString('fr-FR');
  };

  const statusBadge = (status) => {
    const map = {
      active: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      trial: 'bg-blue-500/10 text-blue-400 border-blue-500/20',
      cancelled: 'bg-red-500/10 text-red-400 border-red-500/20',
      expired: 'bg-dark-600/50 text-dark-400 border-dark-500/20',
    };
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${map[status] || map.expired}`}>{status}</span>;
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-white">Abonnements</h1>
        <p className="text-dark-400 mt-1">Gestion des abonnements Premium</p>
      </div>

      {stats && (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <StatCard title="Total abonnements" value={fmt(stats.total)} icon={Crown} color="primary" />
          <StatCard title="Actifs" value={fmt(stats.active)} icon={Crown} color="green" />
          <StatCard title="En essai" value={fmt(stats.trial)} icon={Crown} color="blue" />
          <StatCard title="Revenus" value={fmtCurrency(stats.revenue)} icon={Crown} color="purple" />
        </div>
      )}

      {/* Filters */}
      <div className="flex gap-3">
        <select value={statusFilter} onChange={e => { setStatusFilter(e.target.value); setPagination(p => ({ ...p, page: 1 })); }} className="bg-dark-900 border border-dark-700 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500">
          <option value="active_trial">Actifs + Essai</option>
          <option value="">Tous les statuts</option>
          <option value="active">Actifs uniquement</option>
          <option value="trial">Essai uniquement</option>
          <option value="cancelled">Annulés</option>
          <option value="expired">Expirés</option>
        </select>
      </div>

      {/* Table */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-dark-700">
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Utilisateur</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Tier</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Statut</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Prix</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Début</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Fin</th>
                <th className="text-right px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? (
                <tr><td colSpan={7} className="text-center py-12 text-dark-400">Chargement...</td></tr>
              ) : subs.length === 0 ? (
                <tr><td colSpan={7} className="text-center py-12 text-dark-400">Aucun abonnement trouvé</td></tr>
              ) : subs.map(sub => (
                <tr key={sub.id} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3 text-sm text-white">{sub.userName || sub.userId}</td>
                  <td className="px-5 py-3"><span className="px-2 py-0.5 rounded-full text-xs font-medium bg-primary-500/10 text-primary-400 border border-primary-500/20">{sub.tier}</span></td>
                  <td className="px-5 py-3">{statusBadge(sub.status)}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">
                    {sub.tier === 'premium' || sub.tier === 'Premium' 
                      ? fmtCurrency(3000) 
                      : fmtCurrency(sub.price)}
                  </td>
                  <td className="px-5 py-3 text-sm text-dark-300">{fmtDate(sub.startDate)}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">{fmtDate(sub.endDate)}</td>
                  <td className="px-5 py-3 text-right">
                    {(sub.status === 'active' || sub.status === 'trial') && (
                      <button onClick={() => handleRevoke(sub.userId)} className="text-xs text-red-400 hover:text-red-300 transition">Révoquer</button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {pagination.totalPages > 1 && (
          <div className="flex items-center justify-between px-5 py-3 border-t border-dark-700">
            <p className="text-sm text-dark-400">Page {pagination.page} sur {pagination.totalPages}</p>
            <div className="flex gap-2">
              <button onClick={() => setPagination(p => ({ ...p, page: Math.max(1, p.page - 1) }))} disabled={pagination.page <= 1} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30"><ChevronLeft size={16} /></button>
              <button onClick={() => setPagination(p => ({ ...p, page: Math.min(p.totalPages, p.page + 1) }))} disabled={pagination.page >= pagination.totalPages} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30"><ChevronRight size={16} /></button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
