import { useState, useEffect, useCallback, useMemo } from 'react';
import { ArrowLeftRight, TrendingUp, TrendingDown, ChevronLeft, ChevronRight } from 'lucide-react';
import { transactionsApi } from '../lib/api';
import StatCard from '../components/StatCard';

const TransactionsPage = () => {
  const [transactions, setTransactions] = useState([]);
  const [stats, setStats] = useState(null);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [typeFilter, setTypeFilter] = useState('');
  const [loading, setLoading] = useState(true);

  const loadData = useCallback(async () => {
    try {
      setLoading(true);
      const [txRes, statsRes] = await Promise.all([
        transactionsApi.getAll({ page: pagination.page, limit: 20, type: typeFilter || undefined }),
        transactionsApi.getStats({}),
      ]);
      setTransactions(txRes.data.transactions);
      setPagination(txRes.data.pagination);
      setStats(statsRes.data);
    } catch { } finally { setLoading(false); }
  }, [pagination.page, typeFilter]);

  useEffect(() => { loadData(); }, [loadData]);

  const fmt = useCallback((n) => new Intl.NumberFormat('fr-FR').format(n || 0), []);
  const fmtCurrency = useCallback((n) => new Intl.NumberFormat('fr-FR', { style: 'currency', currency: 'XOF', maximumFractionDigits: 0 }).format(n || 0), []);
  const fmtDate = useCallback((d) => d ? new Date(d).toLocaleDateString('fr-FR') : '-', []);

  const typeBadge = useCallback((type) => {
    const map = {
      income: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      expense: 'bg-red-500/10 text-red-400 border-red-500/20',
      transfer: 'bg-blue-500/10 text-blue-400 border-blue-500/20',
    };
    const labels = { income: 'Revenu', expense: 'Dépense', transfer: 'Transfert' };
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${map[type] || ''}`}>{labels[type] || type}</span>;
  }, []);

  const statsCards = useMemo(() => {
    if (!stats) return null;
    return [
      { title: "Total transactions", value: fmt(stats.totalTransactions), icon: ArrowLeftRight, color: "blue" },
      { title: "Revenus totaux", value: fmtCurrency(stats.totalIncome), icon: TrendingUp, color: "green" },
      { title: "Dépenses totales", value: fmtCurrency(stats.totalExpense), icon: TrendingDown, color: "red" },
      { title: "Transferts totaux", value: fmtCurrency(stats.totalTransfers), icon: ArrowLeftRight, color: "primary" },
    ];
  }, [stats, fmt, fmtCurrency]);

  const handleFilterChange = useCallback((e) => {
    setTypeFilter(e.target.value);
    setPagination(p => ({ ...p, page: 1 }));
  }, []);

  const handlePrevPage = useCallback(() => {
    setPagination(p => ({ ...p, page: Math.max(1, p.page - 1) }));
  }, []);

  const handleNextPage = useCallback(() => {
    setPagination(p => ({ ...p, page: Math.min(p.totalPages, p.page + 1) }));
  }, []);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-white">Transactions</h1>
        <p className="text-dark-400 mt-1">Suivi de toutes les transactions utilisateurs</p>
      </div>

      {statsCards && (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {statsCards.map((card, index) => (
            <StatCard key={index} {...card} />
          ))}
        </div>
      )}

      <div className="flex gap-3">
        <select value={typeFilter} onChange={handleFilterChange} className="bg-dark-900 border border-dark-700 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500">
          <option value="">Tous les types</option>
          <option value="income">Revenus</option>
          <option value="expense">Dépenses</option>
          <option value="transfer">Transferts</option>
        </select>
      </div>

      <div className="bg-dark-900 border border-dark-700 rounded-xl overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-dark-700">
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Titre</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Type</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Catégorie</th>
                <th className="text-right px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Montant</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Date</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">Chargement...</td></tr>
              ) : transactions.length === 0 ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">Aucune transaction trouvée</td></tr>
              ) : transactions.map(tx => (
                <tr key={tx.id} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3">
                    <p className="text-sm font-medium text-white">{tx.title}</p>
                    <p className="text-xs text-dark-500">{tx.description}</p>
                  </td>
                  <td className="px-5 py-3">{typeBadge(tx.type)}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">{tx.category}</td>
                  <td className={`px-5 py-3 text-sm font-medium text-right ${tx.type === 'income' ? 'text-emerald-400' : 'text-red-400'}`}>
                    {tx.type === 'income' ? '+' : '-'}{fmtCurrency(tx.amount)}
                  </td>
                  <td className="px-5 py-3 text-sm text-dark-300">{fmtDate(tx.date)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {pagination.totalPages > 1 && (
          <div className="flex items-center justify-between px-5 py-3 border-t border-dark-700">
            <p className="text-sm text-dark-400">Page {pagination.page} sur {pagination.totalPages}</p>
            <div className="flex gap-2">
              <button onClick={handlePrevPage} disabled={pagination.page <= 1} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30"><ChevronLeft size={16} /></button>
              <button onClick={handleNextPage} disabled={pagination.page >= pagination.totalPages} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30"><ChevronRight size={16} /></button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export default TransactionsPage;
