import { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, Filter, MoreVertical, Eye, Ban, Trash2, Crown, ChevronLeft, ChevronRight } from 'lucide-react';
import { usersApi, subscriptionsApi } from '../lib/api';
import { useAuth } from '../context/AuthContext';

export default function UsersPage() {
  const navigate = useNavigate();
  const { admin } = useAuth();
  const isSuperAdmin = ['superadmin', 'super_admin'].includes(String(admin?.role || '').toLowerCase());
  const [users, setUsers] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [actionMenu, setActionMenu] = useState(null);

  useEffect(() => { loadUsers(); }, [pagination.page, statusFilter]);

  const loadUsers = async () => {
    try {
      setLoading(true);
      const res = await usersApi.getAll({ page: pagination.page, limit: 20, status: statusFilter || undefined, search: search || undefined });
      
      // Filtrer uniquement les utilisateurs standards (non-administrateurs)
      let standardUsers = res.data.users.filter(user => 
        user.isAdmin !== true && 
        user.role !== 'admin' && 
        user.role !== 'super_admin' &&
        user.role !== 'superadmin' &&
        user.segmentation?.segment !== 'admin'
      );
      
      // Si le filtre de statut est 'deleted', inclure les utilisateurs supprimés
      // Sinon, exclure les utilisateurs supprimés
      if (statusFilter !== 'deleted') {
        standardUsers = standardUsers.filter(user => user.status !== 'deleted' && user.isActive !== false);
      }
      
      // Mettre à jour la pagination avec le nombre filtré
      const filteredPagination = {
        ...res.data.pagination,
        total: standardUsers.length,
        totalPages: Math.ceil(standardUsers.length / res.data.pagination.limit)
      };
      
      setUsers(standardUsers);
      setPagination(filteredPagination);
    } catch (error) {
      console.error('Erreur lors du chargement des utilisateurs:', error);
    } finally { setLoading(false); }
  };

  const handleSearch = (e) => {
    e.preventDefault();
    setPagination(p => ({ ...p, page: 1 }));
    loadUsers();
  };

  const handleSuspend = async (uid) => {
    if (!confirm('Suspendre cet utilisateur ?')) return;
    try {
      await usersApi.update(uid, { status: 'suspended' });
      loadUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleActivate = async (uid) => {
    try {
      await usersApi.update(uid, { status: 'active' });
      loadUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleGrantPremium = async (uid) => {
    const days = prompt('Nombre de jours Premium à accorder :', '30');
    if (!days) return;
    try {
      await subscriptionsApi.grantPremium(uid, { tier: 'premium', durationDays: parseInt(days) });
      loadUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleDelete = async (uid) => {
    if (!confirm('Supprimer définitivement cet utilisateur ? Cette action est irréversible.')) return;
    try {
      const result = await usersApi.remove(uid);
      console.log('Suppression réussie:', result);
      // Recharger la liste avec un petit délai pour s'assurer que le backend a traité
      setTimeout(() => {
        loadUsers();
      }, 500);
    } catch (error) {
      console.error('Erreur lors de la suppression:', error);
      alert('Erreur lors de la suppression de l\'utilisateur: ' + (error.message || 'Erreur inconnue'));
    }
    setActionMenu(null);
  };

  const statusBadge = (status) => {
    const map = {
      active: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      suspended: 'bg-red-500/10 text-red-400 border-red-500/20',
      deleted: 'bg-dark-600/50 text-dark-400 border-dark-500/20',
    };
    const userStatus = status || (status === false ? 'inactive' : 'active'); // Default to active if not specified
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${map[userStatus] || map.active}`}>{userStatus}</span>;
  };

  const subBadge = (subscription, subscriptionStatus) => {
    // Afficher le statut d'abonnement synchronisé depuis la collection subscriptions
    if (subscriptionStatus === 'trial') {
      return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-blue-500/10 text-blue-400 border border-blue-500/20">Essai</span>;
    }
    if (subscription === 'premium' || subscription === 'Premium' || subscription === 'admin') {
      return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-primary-500/10 text-primary-400 border border-primary-500/20">{subscription === 'admin' ? 'Admin' : 'Premium'}</span>;
    }
    return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-dark-700 text-dark-400 border border-dark-600">Gratuit</span>;
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white">Utilisateurs</h1>
          <p className="text-dark-400 mt-1">{pagination.total} utilisateurs au total</p>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-col sm:flex-row gap-3">
        <form onSubmit={handleSearch} className="flex-1 relative">
          <Search size={18} className="absolute left-3 top-1/2 -translate-y-1/2 text-dark-400" />
          <input type="text" value={search} onChange={e => setSearch(e.target.value)} placeholder="Rechercher par nom ou email..." className="w-full bg-dark-900 border border-dark-700 rounded-lg pl-10 pr-4 py-2.5 text-white placeholder-dark-500 focus:outline-none focus:border-primary-500 transition" />
        </form>
        <select value={statusFilter} onChange={e => { setStatusFilter(e.target.value); setPagination(p => ({ ...p, page: 1 })); }} className="bg-dark-900 border border-dark-700 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500">
          <option value="">Tous les statuts</option>
          <option value="active">Actifs</option>
          <option value="suspended">Suspendus</option>
          <option value="deleted">Supprimés</option>
        </select>
      </div>

      {/* Table */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full">
            <thead>
              <tr className="border-b border-dark-700">
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Utilisateur</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Statut</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Abonnement</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Inscription</th>
                <th className="text-right px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">Chargement...</td></tr>
              ) : users.length === 0 ? (
                <tr><td colSpan={5} className="text-center py-12 text-dark-400">Aucun utilisateur trouvé</td></tr>
              ) : users.map(user => (
                <tr key={user.uid} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3">
                    <div className="flex items-center gap-3">
                      <div className="w-9 h-9 rounded-full bg-gradient-to-br from-blue-400 to-blue-600 flex items-center justify-center text-white font-bold text-sm shrink-0">
                        {user.profile?.firstName?.charAt(0) || user.profile?.lastName?.charAt(0) || user.fullName?.charAt(0) || '?'}
                      </div>
                      <div>
                        <p className="font-medium text-white text-sm">
                          {user.profile?.firstName && user.profile?.lastName 
                            ? `${user.profile.firstName} ${user.profile.lastName}`
                            : user.fullName || 'Sans nom'
                          }
                        </p>
                        <p className="text-xs text-dark-400">{user.email || user.profile?.email}</p>
                      </div>
                    </div>
                  </td>
                  <td className="px-5 py-3">{statusBadge(user.isActive !== false ? 'active' : 'inactive')}</td>
                  <td className="px-5 py-3">{subBadge(user.subscription, user.subscriptionStatus)}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">
                    {user.createdAt ? 
                      (user.createdAt._seconds ? 
                        new Date(user.createdAt._seconds * 1000).toLocaleDateString('fr-FR') :
                        new Date(user.createdAt).toLocaleDateString('fr-FR')
                      ) : '-'
                    }
                  </td>
                  <td className="px-5 py-3 text-right relative">
                    <button onClick={() => setActionMenu(actionMenu === user.uid ? null : user.uid)} className="p-1.5 rounded-lg hover:bg-dark-700 text-dark-400 hover:text-white transition">
                      <MoreVertical size={16} />
                    </button>
                    {actionMenu === user.uid && (
                      <div className="absolute right-5 top-full mt-1 w-48 bg-dark-800 border border-dark-600 rounded-lg shadow-xl z-50 py-1">
                        <button onClick={() => { navigate(`/users/${user.uid}`); setActionMenu(null); }} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-dark-300 hover:bg-dark-700 hover:text-white"><Eye size={14} /> Voir le profil</button>
                        {isSuperAdmin && <button onClick={() => handleGrantPremium(user.uid)} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-primary-400 hover:bg-dark-700"><Crown size={14} /> Accorder Premium</button>}
                        {user.isActive !== false ? (
                          <button onClick={() => handleSuspend(user.uid)} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-orange-400 hover:bg-dark-700"><Ban size={14} /> Suspendre</button>
                        ) : (
                          <button onClick={() => handleActivate(user.uid)} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-emerald-400 hover:bg-dark-700"><Eye size={14} /> Réactiver</button>
                        )}
                        <button onClick={() => handleDelete(user.uid)} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-red-400 hover:bg-dark-700"><Trash2 size={14} /> Supprimer</button>
                      </div>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Pagination */}
        {pagination.totalPages > 1 && (
          <div className="flex items-center justify-between px-5 py-3 border-t border-dark-700">
            <p className="text-sm text-dark-400">Page {pagination.page} sur {pagination.totalPages}</p>
            <div className="flex gap-2">
              <button onClick={() => setPagination(p => ({ ...p, page: Math.max(1, p.page - 1) }))} disabled={pagination.page <= 1} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30 disabled:cursor-not-allowed"><ChevronLeft size={16} /></button>
              <button onClick={() => setPagination(p => ({ ...p, page: Math.min(p.totalPages, p.page + 1) }))} disabled={pagination.page >= pagination.totalPages} className="p-2 rounded-lg bg-dark-800 text-dark-300 hover:text-white disabled:opacity-30 disabled:cursor-not-allowed"><ChevronRight size={16} /></button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
