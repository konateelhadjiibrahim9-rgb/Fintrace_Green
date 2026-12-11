import { useEffect, useState } from 'react';
import { Building2, RefreshCw } from 'lucide-react';
import { businessesApi } from '../lib/api';

export default function BusinessesPage() {
  const [businesses, setBusinesses] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadBusinesses = async (page = pagination.page) => {
    try {
      setLoading(true);
      setError('');
      const response = await businessesApi.getAll({ page, limit: 25 });
      setBusinesses(response.data.businesses || []);
      setPagination(response.data.pagination || { page, total: 0, totalPages: 1 });
    } catch (requestError) {
      setError(requestError?.message || 'Impossible de charger les entreprises.');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { loadBusinesses(1); }, []);

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Entreprises</h1>
          <p className="text-dark-400 mt-1">Consultation en lecture seule des espaces PME</p>
        </div>
        <button onClick={() => loadBusinesses()} className="flex items-center gap-2 rounded-lg border border-dark-700 px-3 py-2 text-dark-200 hover:bg-dark-800">
          <RefreshCw size={16} /> Actualiser
        </button>
      </div>

      {error && <div role="alert" className="rounded-lg border border-red-500/30 bg-red-500/10 p-4 text-red-300">{error}</div>}
      <div className="overflow-hidden rounded-xl border border-dark-700 bg-dark-900">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead><tr className="border-b border-dark-700 text-left text-xs uppercase text-dark-400">
              <th className="px-5 py-3">Entreprise</th><th className="px-5 py-3">Type</th><th className="px-5 py-3">Propriétaire UID</th><th className="px-5 py-3">Membres actifs</th><th className="px-5 py-3">Statut</th><th className="px-5 py-3">Création</th>
            </tr></thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? <tr><td colSpan="6" className="px-5 py-10 text-center text-dark-400">Chargement…</td></tr>
                : businesses.length === 0 ? <tr><td colSpan="6" className="px-5 py-10 text-center text-dark-400"><Building2 className="mx-auto mb-2" />Aucune entreprise</td></tr>
                  : businesses.map((business) => <tr key={business.id} className="text-sm text-dark-200">
                    <td className="px-5 py-4"><div className="font-medium text-white">{business.name}</div><div className="text-xs text-dark-400">{business.legalName || business.id}</div></td>
                    <td className="px-5 py-4">{business.businessType || 'merchant'}</td>
                    <td className="px-5 py-4 font-mono text-xs">{business.ownerUid}</td>
                    <td className="px-5 py-4">{business.memberCount ?? 0}</td>
                    <td className="px-5 py-4">{business.status}</td>
                    <td className="px-5 py-4">{business.createdAt ? new Date(business.createdAt?._seconds ? business.createdAt._seconds * 1000 : business.createdAt).toLocaleDateString('fr-FR') : '—'}</td>
                  </tr>)}
            </tbody>
          </table>
        </div>
        <div className="flex items-center justify-between border-t border-dark-700 px-5 py-3 text-sm text-dark-400">
          <span>{pagination.total} entreprise(s)</span>
          <div className="flex gap-2">
            <button disabled={pagination.page <= 1 || loading} onClick={() => loadBusinesses(pagination.page - 1)} className="rounded border border-dark-700 px-3 py-1 disabled:opacity-40">Précédent</button>
            <span className="px-2 py-1">{pagination.page} / {pagination.totalPages || 1}</span>
            <button disabled={pagination.page >= pagination.totalPages || loading} onClick={() => loadBusinesses(pagination.page + 1)} className="rounded border border-dark-700 px-3 py-1 disabled:opacity-40">Suivant</button>
          </div>
        </div>
      </div>
    </div>
  );
}
