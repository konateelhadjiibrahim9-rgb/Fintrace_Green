import { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, Filter, MoreVertical, Eye, Shield, Ban, Trash2, Crown, ChevronLeft, ChevronRight, UserPlus } from 'lucide-react';
import { usersApi, adminApi } from '../lib/api';

export default function AdminsPage() {
  const navigate = useNavigate();
  const [users, setUsers] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, total: 0, totalPages: 1 });
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);
  const [actionLoading, setActionLoading] = useState(false);
  const [actionMenu, setActionMenu] = useState(null);

  useEffect(() => { loadAdminUsers(); }, [pagination.page, statusFilter]);

  const loadAdminUsers = async () => {
    try {
      setLoading(true);
      const res = await adminApi.getAll({ page: pagination.page, limit: 20, status: statusFilter || undefined, search: search || undefined });
      
      setUsers(res.data);
      setPagination({
        page: pagination.page,
        total: res.data.length,
        totalPages: Math.ceil(res.data.length / 20)
      });
    } catch (error) {
      console.error('Erreur chargement admins:', error);
    } finally { 
      setLoading(false); 
    }
  };

  const handleSearch = (e) => {
    e.preventDefault();
    setPagination(p => ({ ...p, page: 1 }));
    loadAdminUsers();
  };

  const handleSuspend = async (uid) => {
    if (!confirm('Suspendre cet administrateur ?')) return;
    try {
      setActionLoading(true);
      await usersApi.update(uid, { isActive: false });
      loadAdminUsers();
      alert('Administrateur suspendu avec succès');
    } catch (error) {
      console.error('Erreur lors de la suspension:', error);
      alert('Erreur lors de la suspension de l\'administrateur');
    } finally {
      setActionLoading(false);
      setActionMenu(null);
    }
  };

  const handleActivate = async (uid) => {
    try {
      setActionLoading(true);
      await usersApi.update(uid, { isActive: true });
      loadAdminUsers();
      alert('Administrateur activé avec succès');
    } catch (error) {
      console.error('Erreur lors de l\'activation:', error);
      alert('Erreur lors de l\'activation de l\'administrateur');
    } finally {
      setActionLoading(false);
      setActionMenu(null);
    }
  };

  const handleRevokeAdmin = async (uid) => {
    if (!confirm('Révoquer les droits d\'administrateur ? Cet utilisateur deviendra un utilisateur standard.')) return;
    try {
      setActionLoading(true);
      await usersApi.update(uid, { isAdmin: false, role: 'user', segmentation: { segment: 'user' } });
      loadAdminUsers();
      alert('Droits d\'administrateur révoqués avec succès');
    } catch (error) {
      console.error('Erreur lors de la révocation:', error);
      alert('Erreur lors de la révocation des droits d\'administrateur');
    } finally {
      setActionLoading(false);
      setActionMenu(null);
    }
  };

  const handleDelete = async (uid) => {
    if (!confirm('Supprimer définitivement cet administrateur ? Cette action est irréversible.')) return;
    try {
      setActionLoading(true);
      await usersApi.remove(uid);
      loadAdminUsers();
      alert('Administrateur supprimé avec succès');
    } catch (error) {
      console.error('Erreur lors de la suppression:', error);
      alert('Erreur lors de la suppression de l\'administrateur');
    } finally {
      setActionLoading(false);
      setActionMenu(null);
    }
  };

  const statusBadge = (isActive) => {
    const map = {
      true: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20',
      false: 'bg-red-500/10 text-red-400 border-red-500/20',
    };
    const userStatus = isActive !== false ? 'active' : 'suspended';
    return <span className={`px-2 py-0.5 rounded-full text-xs font-medium border ${map[isActive] || map[true]}`}>{userStatus}</span>;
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
    <div className="space-y-6 h-full flex flex-col">
      <div className="flex items-center justify-between flex-shrink-0">
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <Shield className="w-6 h-6 text-purple-400" />
            Administrateurs
          </h1>
          <p className="text-dark-400 mt-1">Gestion des comptes administrateurs</p>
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
      <div className="flex flex-col sm:flex-row gap-3 flex-shrink-0">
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

      {/* Table - Container qui occupe tout l'espace restant */}
      <div className="flex-1 min-h-0 bg-dark-900 border border-dark-700 rounded-xl overflow-hidden flex flex-col">
        <div className="overflow-x-auto flex-1">
          <table className="w-full h-full">
            <thead className="sticky top-0 bg-dark-900 border-b border-dark-700 z-10">
              <tr>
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
                <tr key={user.id} className="hover:bg-dark-800/50 transition-colors">
                  <td className="px-5 py-3">
                    <div className="flex items-center gap-3">
                      <div className="w-9 h-9 rounded-full bg-gradient-to-br from-purple-400 to-purple-600 flex items-center justify-center text-white font-bold text-sm shrink-0">
                        {user.fullName?.charAt(0) || user.email?.charAt(0) || '?'}
                      </div>
                      <div>
                        <p className="font-medium text-white text-sm">
                          {user.fullName || user.email || 'Utilisateur inconnu'}
                        </p>
                        <p className="text-xs text-dark-400">{user.email}</p>
                      </div>
                    </div>
                  </td>
                  <td className="px-5 py-3">{roleBadge(user.role)}</td>
                  <td className="px-5 py-3">
                    <span className="text-xs text-dark-300" title={user.permissions?.join(', ')}>
                      {permissionsList(user.permissions)}
                    </span>
                  </td>
                  <td className="px-5 py-3">{statusBadge(user.status === 'active')}</td>
                  <td className="px-5 py-3 text-sm text-dark-300">
                    {user.lastLoginAt ? 
                      new Date(user.lastLoginAt).toLocaleDateString('fr-FR')
                      : '-'
                    }
                  </td>
                  <td className="px-5 py-3 text-right relative">
                    <button onClick={() => setActionMenu(actionMenu === user.id ? null : user.id)} className="p-1.5 rounded-lg hover:bg-dark-700 text-dark-400 hover:text-white transition">
                      <MoreVertical size={16} />
                    </button>
                    {actionMenu === user.id && (
                      <div className="absolute right-5 top-full mt-1 w-48 bg-dark-800 border border-dark-600 rounded-lg shadow-xl z-50 py-1">
                        <button onClick={() => { navigate(`/admins/${user.id}`); setActionMenu(null); }} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-dark-300 hover:bg-dark-700"><Eye size={14} /> Voir le profil</button>
                        <button onClick={() => handleRevokeAdmin(user.id)} disabled={actionLoading} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-orange-400 hover:bg-dark-700 disabled:opacity-50 disabled:cursor-not-allowed">
                          <Shield size={14} /> Révoquer admin
                        </button>
                        {user.status !== 'active' ? (
                          <button onClick={() => handleActivate(user.id)} disabled={actionLoading} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-emerald-400 hover:bg-dark-700 disabled:opacity-50 disabled:cursor-not-allowed">
                            <Eye size={14} /> Réactiver
                          </button>
                        ) : (
                          <button onClick={() => handleSuspend(user.id)} disabled={actionLoading} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-orange-400 hover:bg-dark-700 disabled:opacity-50 disabled:cursor-not-allowed">
                            <Ban size={14} /> Suspendre
                          </button>
                        )}
                        <button onClick={() => handleDelete(user.id)} disabled={actionLoading} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-red-400 hover:bg-dark-700 disabled:opacity-50 disabled:cursor-not-allowed">
                          <Trash2 size={14} /> Supprimer
                        </button>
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
          <div className="flex items-center justify-between px-5 py-3 border-t border-dark-700 flex-shrink-0">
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
