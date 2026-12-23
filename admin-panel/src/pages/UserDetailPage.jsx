import { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { ArrowLeft, Mail, Phone, Calendar, Crown, Ban, Trash2, RefreshCw, DollarSign, ArrowLeftRight } from 'lucide-react';
import { usersApi, subscriptionsApi } from '../lib/api';
import { useAuth } from '../context/AuthContext';

export default function UserDetailPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { admin } = useAuth();
  const isSuperAdmin = ['superadmin', 'super_admin'].includes(String(admin?.role || '').toLowerCase());
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => { loadUser(); }, [id]);

  const loadUser = async () => {
    try {
      setLoading(true);
      const res = await usersApi.getById(id);
      setUser(res.data);
    } catch { navigate('/users'); }
    finally { setLoading(false); }
  };

  const handleSuspend = async () => {
    if (!confirm('Suspendre cet utilisateur ?')) return;
    await usersApi.update(id, { status: 'suspended' });
    loadUser();
  };

  const handleActivate = async () => {
    await usersApi.update(id, { status: 'active' });
    loadUser();
  };

  const handleGrantPremium = async () => {
    const days = prompt('Nombre de jours Premium :', '30');
    if (!days) return;
    await subscriptionsApi.grantPremium(id, { tier: 'premium', durationDays: parseInt(days) });
    loadUser();
  };

  const handleRevokeSub = async () => {
    if (!confirm('Révoquer l\'abonnement Premium ?')) return;
    await subscriptionsApi.revoke(id);
    loadUser();
  };

  const fmtCurrency = (n) => new Intl.NumberFormat('fr-FR', { style: 'currency', currency: 'XOF', maximumFractionDigits: 0 }).format(n || 0);
  const fmtDate = (d) => d ? new Date(d).toLocaleDateString('fr-FR', { day: 'numeric', month: 'long', year: 'numeric' }) : '-';

  if (loading) return <div className="flex items-center justify-center h-64"><div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary-500" /></div>;
  if (!user) return null;

  return (
    <div className="space-y-6">
      <button onClick={() => navigate('/users')} className="flex items-center gap-2 text-dark-400 hover:text-white transition text-sm">
        <ArrowLeft size={16} /> Retour aux utilisateurs
      </button>

      {/* Header */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
        <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <div className="w-16 h-16 rounded-full bg-gradient-to-br from-blue-400 to-blue-600 flex items-center justify-center text-white font-bold text-2xl">
              {user.fullName?.charAt(0) || '?'}
            </div>
            <div>
              <h1 className="text-xl font-bold text-white">{user.fullName || 'Sans nom'}</h1>
              <div className="flex items-center gap-4 mt-1 text-sm text-dark-400">
                <span className="flex items-center gap-1"><Mail size={14} /> {user.email}</span>
                {user.phoneNumber && <span className="flex items-center gap-1"><Phone size={14} /> {user.phoneNumber}</span>}
              </div>
              <div className="flex items-center gap-2 mt-2">
                <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${user.status === 'active' ? 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20' : 'bg-red-500/10 text-red-400 border-red-500/20'}`}>{user.status}</span>
                <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${user.subscription === 'premium' ? 'bg-primary-500/10 text-primary-400 border-primary-500/20' : 'bg-dark-700 text-dark-400 border-dark-600'}`}>{user.subscription || 'free'}</span>
              </div>
            </div>
          </div>

          <div className="flex flex-wrap gap-2">
            {isSuperAdmin && <button onClick={handleGrantPremium} className="flex items-center gap-1.5 px-3 py-2 bg-primary-500/10 text-primary-400 border border-primary-500/20 rounded-lg text-sm hover:bg-primary-500/20 transition">
              <Crown size={14} /> Accorder Premium
            </button>}
            {user.subscription === 'premium' && (
              <button onClick={handleRevokeSub} className="flex items-center gap-1.5 px-3 py-2 bg-orange-500/10 text-orange-400 border border-orange-500/20 rounded-lg text-sm hover:bg-orange-500/20 transition">
                <Ban size={14} /> Révoquer Premium
              </button>
            )}
            {user.status === 'active' ? (
              <button onClick={handleSuspend} className="flex items-center gap-1.5 px-3 py-2 bg-red-500/10 text-red-400 border border-red-500/20 rounded-lg text-sm hover:bg-red-500/20 transition">
                <Ban size={14} /> Suspendre
              </button>
            ) : (
              <button onClick={handleActivate} className="flex items-center gap-1.5 px-3 py-2 bg-emerald-500/10 text-emerald-400 border border-emerald-500/20 rounded-lg text-sm hover:bg-emerald-500/20 transition">
                <RefreshCw size={14} /> Réactiver
              </button>
            )}
          </div>
        </div>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <p className="text-sm text-dark-400">Transactions</p>
          <p className="text-2xl font-bold text-white mt-1">{user.stats?.transactionCount || 0}</p>
        </div>
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <p className="text-sm text-dark-400">Revenus</p>
          <p className="text-2xl font-bold text-emerald-400 mt-1">{fmtCurrency(user.stats?.totalIncome)}</p>
        </div>
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <p className="text-sm text-dark-400">Dépenses</p>
          <p className="text-2xl font-bold text-red-400 mt-1">{fmtCurrency(user.stats?.totalExpense)}</p>
        </div>
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <p className="text-sm text-dark-400">Solde</p>
          <p className={`text-2xl font-bold mt-1 ${(user.stats?.balance || 0) >= 0 ? 'text-emerald-400' : 'text-red-400'}`}>{fmtCurrency(user.stats?.balance)}</p>
        </div>
      </div>

      {/* Details */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <h3 className="font-semibold text-white mb-4">Informations</h3>
          <dl className="space-y-3">
            <div className="flex justify-between"><dt className="text-dark-400 text-sm">UID</dt><dd className="text-sm text-dark-200 font-mono">{user.uid}</dd></div>
            <div className="flex justify-between"><dt className="text-dark-400 text-sm">Inscription</dt><dd className="text-sm text-dark-200">{fmtDate(user.createdAt)}</dd></div>
            <div className="flex justify-between"><dt className="text-dark-400 text-sm">Dernière connexion</dt><dd className="text-sm text-dark-200">{fmtDate(user.lastLoginAt)}</dd></div>
            <div className="flex justify-between"><dt className="text-dark-400 text-sm">Plateforme</dt><dd className="text-sm text-dark-200">{user.metadata?.platform || '-'}</dd></div>
          </dl>
        </div>

        {user.subscription && (
          <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
            <h3 className="font-semibold text-white mb-4">Abonnement</h3>
            {user.subscription ? (
              <dl className="space-y-3">
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Tier</dt><dd className="text-sm text-primary-400 font-medium">{user.subscription?.tier || user.subscription}</dd></div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Statut</dt><dd className="text-sm text-dark-200">{user.subscription?.status || '-'}</dd></div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Début</dt><dd className="text-sm text-dark-200">{fmtDate(user.subscription?.startDate)}</dd></div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Fin</dt><dd className="text-sm text-dark-200">{fmtDate(user.subscription?.endDate)}</dd></div>
              </dl>
            ) : (
              <p className="text-dark-400 text-sm">Aucun abonnement actif</p>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
