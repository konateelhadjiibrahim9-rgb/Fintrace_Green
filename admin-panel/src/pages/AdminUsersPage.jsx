import { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, Filter, MoreVertical, Eye, Shield, Ban, Trash2, Crown, ChevronLeft, ChevronRight, UserPlus } from 'lucide-react';
import { usersApi, subscriptionsApi } from '../lib/api';
import { useAuth } from '../context/AuthContext';

export default function AdminUsersPage() {
  const navigate = useNavigate();
  const { admin } = useAuth();
  const isSuperAdmin = ['superadmin', 'super_admin'].includes(String(admin?.role || '').toLowerCase());
  const [users, setUsers] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [actionMenu, setActionMenu] = useState(null);

  useEffect(() => { loadAdminUsers(); }, [pagination.page, statusFilter]);

  const loadAdminUsers = async () => {
    try {
      setLoading(true);
      const res = await usersApi.getAll({ page: pagination.page, limit: 20, status: statusFilter || undefined, search: search || undefined });
      
      // Filtrer uniquement les administrateurs
      const adminUsers = res.data.users.filter(user => 
        user.isAdmin === true || 
        user.role === 'admin' || 
        user.role === 'super_admin' ||
        user.role === 'superadmin' ||
        user.segmentation?.segment === 'admin'
      );
      
      // Mettre à jour la pagination avec le nombre filtré
      const filteredPagination = {
        ...res.data.pagination,
        total: adminUsers.length,
        totalPages: Math.ceil(adminUsers.length / res.data.pagination.limit)
      };
      
      setUsers(adminUsers);
      setPagination(filteredPagination);
    } catch { } finally { setLoading(false); }
  };

  const handleSearch = (e) => {
    e.preventDefault();
    setPagination(p => ({ ...p, page: 1 }));
    loadAdminUsers();
  };

  const handleSuspend = async (uid) => {
    if (!confirm('Suspendre cet administrateur ?')) return;
    try {
      await usersApi.update(uid, { status: 'suspended' });
      loadAdminUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleActivate = async (uid) => {
    try {
      await usersApi.update(uid, { status: 'active' });
      loadAdminUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleRevokeAdmin = async (uid) => {
    if (!confirm('Révoquer les droits d\'administrateur ? Cet utilisateur deviendra un utilisateur standard.')) return;
    try {
      await usersApi.update(uid, { role: 'user', isAdmin: false });
      loadAdminUsers();
    } catch { }
    setActionMenu(null);
  };

  const handleDelete = async (uid) => {
    if (!confirm('Supprimer définitivement cet administrateur ? Cette action est irréversible.')) return;
    try {
      await usersApi.remove(uid);
      loadAdminUsers();
    } catch { }
    setActionMenu(null);
  };

  const statusBadge = (status) => {
    const map = {
      active: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      suspended: 'bg-red-500/10 text-red-400 border-red-500/20',
      deleted: 'bg-dark-600/50 text-dark-400 border-dark-500/20',
    };
    const userStatus = status || (status === false ? 'inactive' : 'active');
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${map[userStatus] || map.active}`}>{userStatus}</span>;
  };

  const roleBadge = (role) => {
    if (role === 'super_admin' || role === 'superadmin') {
      return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-purple-500/10 text-purple-400 border border-purple-500/20">Super Admin</span>;
    }
    if (role === 'admin') {
      return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-blue-500/10 text-blue-400 border border-blue-500/20">Admin</span>;
    }
    return <span className="px-2 py-0.5 rounded-full text-xs font-medium bg-dark-700 text-dark-400 border border-dark-600">User</span>;
  };

  const permissionsList = (permissions) => {
    if (!permissions || permissions.length === 0) return '-';
    return permissions.slice(0, 3).join(', ') + (permissions.length > 3 ? '...' : '');
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Shield className="w-6 h-6 text-purple-400" />
            Administrateurs
          </h1>
          <p className="text-dark-400 mt-1">{pagination.total} administrateurs au total</p>
        </div>
        <button
          onClick={() => navigate('/admins/create')}
          className="flex items-center gap-2 px-4 py-2 bg-purple-600 hover:bg-purple-700 text-white rounded-lg transition-colors"
        >
          <UserPlus size={16} />
          Ajouter un admin
        </button>
      </div>

      {/* Filters */}
      <div className="flex flex-col sm:flex-row gap-3">
        <form onSubmit={handleSearch} className="flex-1 relative">
          <Search size={18} className="absolute left-3 top-1/2 -translate-y-1/2 text-dark-400" />
          <input 
            type="text" 
            value={search} 
            onChange={e => setSearch(e.target.value)} 
            placeholder="Rechercher un administrateur..." 
            className="w-full bg-dark-900 border border-dark-700 rounded-lg pl-10 pr-4 py-2.5 text-white placeholder-dark-500 focus:outline-none focus:border-purple-500 transition" 
          />
        </form>
        <select 
          value={statusFilter} 
          onChange={e => { setStatusFilter(e.target.value); setPagination(p => ({ ...p, page: 1 })); }} 
          className="bg-dark-900 border border-dark-700 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-purple-500"
        >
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
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Administrateur</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Rôle</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Permissions</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Statut</th>
                <th className="text-left px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Dernière connexion</th>
                <th className="text-right px-5 py-3 text-xs font-semibold text-dark-400 uppercase tracking-wider">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-dark-800">
              {loading ? (
                <tr><td colSpan={6} className="text-center py-12 text-dark-400">Chargement...</td></tr>
              ) : users.length === 0 ? (
                <tr><td colSpan={6} className="text-center py-12 text-dark-400">Aucun administrateur trouvé</td></tr>
              ) : users.map(user => (
                <tr key={user.uid} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3">
                    <div className="flex items-center gap-3">
                      <div className="w-9 h-9 rounded-full bg-gradient-to-br from-purple-400 to-purple-600 flex items-center justify-center text-white font-bold text-sm shrink-0">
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
                  <td className="px-5 py-3">{roleBadge(user.role)}</td>
                  <td className="px-5 py-3">
                    <span className="text-xs text-dark-300" title={user.permissions?.join(', ')}>
                      {permissionsList(user.permissions)}
                    </span>
                  </td>
                  <td className="px-5 py-3">{statusBadge(user.isActive !== false ? 'active' : 'inactive')}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">
                    {user.lastLogin ? 
                      (user.lastLogin._seconds ? 
                        new Date(user.lastLogin._seconds * 1000).toLocaleDateString('fr-FR') :
                        new Date(user.lastLogin).toLocaleDateString('fr-FR')
                      ) : '-'
                    }
                  </td>
                  <td className="px-5 py-3 text-right relative">
                    <button onClick={() => setActionMenu(actionMenu === user.uid ? null : user.uid)} className="p-1.5 rounded-lg hover:bg-dark-700 text-dark-400 hover:text-white transition">
                      <MoreVertical size={16} />
                    </button>
                    {actionMenu === user.uid && (
                      <div className="absolute right-5 top-full mt-1 w-48 bg-dark-800 border border-dark-600 rounded-lg shadow-xl z-50 py-1">
                        <button onClick={() => { navigate(`/admins/${user.uid}`); setActionMenu(null); }} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-dark-300 hover:bg-dark-700 hover:text-white"><Eye size={14} /> Voir le profil</button>
                        {isSuperAdmin && <button onClick={() => handleRevokeAdmin(user.uid)} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-orange-400 hover:bg-dark-700"><Shield size={14} /> Révoquer admin</button>}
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
