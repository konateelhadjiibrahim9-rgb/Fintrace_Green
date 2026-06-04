import { useState } from 'react';
import { Settings, Lock, Save, CheckCircle, AlertCircle } from 'lucide-react';
import { adminApi, analyticsApi } from '../lib/api';
import { useAuth } from '../context/AuthContext';

export default function SettingsPage() {
  const { admin } = useAuth();
  const [tab, setTab] = useState('password');
  const [health, setHealth] = useState(null);
  const [healthLoading, setHealthLoading] = useState(false);

  // Password form
  const [pwForm, setPwForm] = useState({ currentPassword: '', newPassword: '', confirmPassword: '' });
  const [pwLoading, setPwLoading] = useState(false);
  const [pwMsg, setPwMsg] = useState({ type: '', text: '' });

  const handlePasswordChange = async (e) => {
    e.preventDefault();
    setPwMsg({ type: '', text: '' });
    if (pwForm.newPassword !== pwForm.confirmPassword) {
      setPwMsg({ type: 'error', text: 'Les mots de passe ne correspondent pas' });
      return;
    }
    if (pwForm.newPassword.length < 8) {
      setPwMsg({ type: 'error', text: 'Le mot de passe doit contenir au moins 8 caractères' });
      return;
    }
    setPwLoading(true);
    try {
      await adminApi.changePassword({ currentPassword: pwForm.currentPassword, newPassword: pwForm.newPassword });
      setPwMsg({ type: 'success', text: 'Mot de passe modifié avec succès' });
      setPwForm({ currentPassword: '', newPassword: '', confirmPassword: '' });
    } catch (err) {
      setPwMsg({ type: 'error', text: err.message || 'Erreur lors du changement' });
    } finally { setPwLoading(false); }
  };

  const loadHealth = async () => {
    setHealthLoading(true);
    try {
      const res = await analyticsApi.getSystemHealth();
      setHealth(res.data);
    } catch { setHealth({ status: 'error' }); }
    finally { setHealthLoading(false); }
  };

  const tabs = [
    { id: 'password', label: 'Mot de passe', icon: Lock },
    { id: 'system', label: 'Système', icon: Settings },
  ];

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-white">Paramètres</h1>
        <p className="text-dark-400 mt-1">Configuration de votre compte administrateur</p>
      </div>

      {/* Tabs */}
      <div className="flex gap-1 bg-dark-900 border border-dark-700 rounded-lg p-1 w-fit">
        {tabs.map(t => (
          <button key={t.id} onClick={() => setTab(t.id)} className={`flex items-center gap-2 px-4 py-2 rounded-md text-sm font-medium transition ${tab === t.id ? 'bg-dark-700 text-white' : 'text-dark-400 hover:text-dark-200'}`}>
            <t.icon size={16} /> {t.label}
          </button>
        ))}
      </div>

      {/* Password Tab */}
      {tab === 'password' && (
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-6 max-w-lg">
          <h3 className="font-semibold text-white mb-4">Changer le mot de passe</h3>

          {pwMsg.text && (
            <div className={`flex items-center gap-2 px-4 py-3 rounded-lg mb-4 text-sm ${pwMsg.type === 'success' ? 'bg-emerald-500/10 border border-emerald-500/20 text-emerald-400' : 'bg-red-500/10 border border-red-500/20 text-red-400'}`}>
              {pwMsg.type === 'success' ? <CheckCircle size={16} /> : <AlertCircle size={16} />}
              {pwMsg.text}
            </div>
          )}

          <form onSubmit={handlePasswordChange} className="space-y-4">
            <div>
              <label className="block text-sm text-dark-300 mb-1">Mot de passe actuel</label>
              <input type="password" value={pwForm.currentPassword} onChange={e => setPwForm({ ...pwForm, currentPassword: e.target.value })} required className="w-full bg-dark-800 border border-dark-600 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500 transition" />
            </div>
            <div>
              <label className="block text-sm text-dark-300 mb-1">Nouveau mot de passe</label>
              <input type="password" value={pwForm.newPassword} onChange={e => setPwForm({ ...pwForm, newPassword: e.target.value })} required minLength={8} className="w-full bg-dark-800 border border-dark-600 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500 transition" />
            </div>
            <div>
              <label className="block text-sm text-dark-300 mb-1">Confirmer le nouveau mot de passe</label>
              <input type="password" value={pwForm.confirmPassword} onChange={e => setPwForm({ ...pwForm, confirmPassword: e.target.value })} required className="w-full bg-dark-800 border border-dark-600 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-primary-500 transition" />
            </div>
            <button type="submit" disabled={pwLoading} className="flex items-center gap-2 px-6 py-2.5 bg-primary-500 text-dark-900 font-semibold rounded-lg hover:bg-primary-400 disabled:opacity-50 transition text-sm">
              <Save size={16} /> {pwLoading ? 'Modification...' : 'Modifier le mot de passe'}
            </button>
          </form>
        </div>
      )}

      {/* System Tab */}
      {tab === 'system' && (
        <div className="space-y-4 max-w-lg">
          <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
            <h3 className="font-semibold text-white mb-4">Informations du compte</h3>
            <dl className="space-y-3">
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">Nom</dt><dd className="text-sm text-dark-200">{admin?.fullName}</dd></div>
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">Email</dt><dd className="text-sm text-dark-200">{admin?.email}</dd></div>
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">Rôle</dt><dd className="text-sm text-primary-400 font-medium">{admin?.role}</dd></div>
            </dl>
          </div>

          <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
            <div className="flex items-center justify-between mb-4">
              <h3 className="font-semibold text-white">Santé du système</h3>
              <button onClick={loadHealth} disabled={healthLoading} className="text-sm text-primary-400 hover:text-primary-300 transition">
                {healthLoading ? 'Vérification...' : 'Vérifier'}
              </button>
            </div>
            {health ? (
              <dl className="space-y-3">
                <div className="flex justify-between">
                  <dt className="text-dark-400 text-sm">Statut global</dt>
                  <dd className={`text-sm font-medium ${health.status === 'healthy' ? 'text-emerald-400' : 'text-red-400'}`}>{health.status === 'healthy' ? 'En bonne santé' : 'Problème détecté'}</dd>
                </div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Firestore</dt><dd className={`text-sm ${health.services?.firestore === 'ok' ? 'text-emerald-400' : 'text-red-400'}`}>{health.services?.firestore}</dd></div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">API</dt><dd className={`text-sm ${health.services?.api === 'ok' ? 'text-emerald-400' : 'text-red-400'}`}>{health.services?.api}</dd></div>
                <div className="flex justify-between"><dt className="text-dark-400 text-sm">Uptime</dt><dd className="text-sm text-dark-200">{Math.round((health.uptime || 0) / 60)} min</dd></div>
              </dl>
            ) : (
              <p className="text-dark-400 text-sm">Cliquez sur "Vérifier" pour tester la santé du système</p>
            )}
          </div>

          <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
            <h3 className="font-semibold text-white mb-2">Versions</h3>
            <dl className="space-y-2">
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">API Backend</dt><dd className="text-sm text-dark-200">v1.0.0</dd></div>
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">Admin Panel</dt><dd className="text-sm text-dark-200">v1.0.0</dd></div>
              <div className="flex justify-between"><dt className="text-dark-400 text-sm">App Mobile</dt><dd className="text-sm text-dark-200">v1.0.0</dd></div>
            </dl>
          </div>
        </div>
      )}
    </div>
  );
}
