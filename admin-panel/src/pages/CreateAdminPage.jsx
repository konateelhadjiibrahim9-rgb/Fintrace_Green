import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, Shield, UserPlus, Mail, Lock, Key, Crown } from 'lucide-react';
import { usersApi } from '../lib/api';

export default function CreateAdminPage() {
  const navigate = useNavigate();
  const [loading, setLoading] = useState(false);
  const [formData, setFormData] = useState({
    email: '',
    password: '',
    confirmPassword: '',
    role: 'admin',
    permissions: ['read', 'write'],
    isActive: true
  });
  const [errors, setErrors] = useState({});

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;
    setFormData(prev => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : value
    }));
    // Clear error for this field
    if (errors[name]) {
      setErrors(prev => ({ ...prev, [name]: '' }));
    }
  };

  const validateForm = () => {
    const newErrors = {};
    
    if (!formData.email) {
      newErrors.email = 'L\'email est requis';
    } else if (!/\S+@\S+\.\S+/.test(formData.email)) {
      newErrors.email = 'L\'email n\'est pas valide';
    }
    
    if (!formData.password) {
      newErrors.password = 'Le mot de passe est requis';
    } else if (formData.password.length < 8) {
      newErrors.password = 'Le mot de passe doit contenir au moins 8 caractères';
    }
    
    if (!formData.confirmPassword) {
      newErrors.confirmPassword = 'La confirmation du mot de passe est requise';
    } else if (formData.password !== formData.confirmPassword) {
      newErrors.confirmPassword = 'Les mots de passe ne correspondent pas';
    }
    
    setErrors(newErrors);
    return Object.keys(newErrors).length === 0;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    
    if (!validateForm()) return;
    
    setLoading(true);
    try {
      // Créer l'administrateur
      const adminData = {
        email: formData.email,
        password: formData.password,
        role: formData.role,
        isAdmin: true,
        permissions: formData.permissions,
        isActive: formData.isActive,
        profile: {
          firstName: '',
          lastName: '',
          email: formData.email
        },
        segmentation: {
          segment: 'admin'
        },
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString()
      };

      await usersApi.create(adminData);
      
      // Rediriger vers la page des administrateurs
      navigate('/admins');
      
    } catch (error) {
      console.error('Erreur lors de la création de l\'administrateur:', error);
      setErrors({
        submit: error.message || 'Une erreur est survenue lors de la création de l\'administrateur'
      });
    } finally {
      setLoading(false);
    }
  };

  const permissionOptions = [
    { value: 'read', label: 'Lecture seule' },
    { value: 'write', label: 'Écriture' },
    { value: 'delete', label: 'Suppression' },
    { value: 'admin', label: 'Administration complète' }
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center gap-4">
        <button
          onClick={() => navigate('/admins')}
          className="p-2 rounded-lg bg-dark-800 hover:bg-dark-700 text-dark-300 hover:text-white transition-colors"
        >
          <ArrowLeft size={20} />
        </button>
        <div>
          <h1 className="text-2xl font-bold text-white flex items-center gap-2">
            <UserPlus className="w-6 h-6 text-purple-400" />
            Ajouter un administrateur
          </h1>
          <p className="text-dark-400 mt-1">Créer un nouveau compte administrateur</p>
        </div>
      </div>

      {/* Form */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
        <form onSubmit={handleSubmit} className="space-y-6">
          {/* Email */}
          <div>
            <label className="block text-sm font-medium text-white mb-2">
              <Mail size={16} className="inline mr-2" />
              Email
            </label>
            <input
              type="email"
              name="email"
              value={formData.email}
              onChange={handleChange}
              className={`w-full bg-dark-800 border ${errors.email ? 'border-red-500' : 'border-dark-600'} rounded-lg px-4 py-2.5 text-white placeholder-dark-500 focus:outline-none focus:border-purple-500 transition`}
              placeholder="admin@exemple.com"
              disabled={loading}
            />
            {errors.email && <p className="mt-1 text-sm text-red-400">{errors.email}</p>}
          </div>

          {/* Password */}
          <div>
            <label className="block text-sm font-medium text-white mb-2">
              <Lock size={16} className="inline mr-2" />
              Mot de passe
            </label>
            <input
              type="password"
              name="password"
              value={formData.password}
              onChange={handleChange}
              className={`w-full bg-dark-800 border ${errors.password ? 'border-red-500' : 'border-dark-600'} rounded-lg px-4 py-2.5 text-white placeholder-dark-500 focus:outline-none focus:border-purple-500 transition`}
              placeholder="••••••••"
              disabled={loading}
            />
            {errors.password && <p className="mt-1 text-sm text-red-400">{errors.password}</p>}
          </div>

          {/* Confirm Password */}
          <div>
            <label className="block text-sm font-medium text-white mb-2">
              <Lock size={16} className="inline mr-2" />
              Confirmer le mot de passe
            </label>
            <input
              type="password"
              name="confirmPassword"
              value={formData.confirmPassword}
              onChange={handleChange}
              className={`w-full bg-dark-800 border ${errors.confirmPassword ? 'border-red-500' : 'border-dark-600'} rounded-lg px-4 py-2.5 text-white placeholder-dark-500 focus:outline-none focus:border-purple-500 transition`}
              placeholder="••••••••"
              disabled={loading}
            />
            {errors.confirmPassword && <p className="mt-1 text-sm text-red-400">{errors.confirmPassword}</p>}
          </div>

          {/* Role */}
          <div>
            <label className="block text-sm font-medium text-white mb-2">
              <Shield size={16} className="inline mr-2" />
              Rôle
            </label>
            <select
              name="role"
              value={formData.role}
              onChange={handleChange}
              className="w-full bg-dark-800 border border-dark-600 rounded-lg px-4 py-2.5 text-white focus:outline-none focus:border-purple-500 transition"
              disabled={loading}
            >
              <option value="admin">Admin</option>
              <option value="super_admin">Super Admin</option>
            </select>
          </div>

          {/* Permissions */}
          <div>
            <label className="block text-sm font-medium text-white mb-2">
              <Key size={16} className="inline mr-2" />
              Permissions
            </label>
            <div className="space-y-2">
              {permissionOptions.map(option => (
                <label key={option.value} className="flex items-center gap-3 cursor-pointer">
                  <input
                    type="checkbox"
                    name={option.value}
                    checked={formData.permissions.includes(option.value)}
                    onChange={(e) => {
                      const { checked } = e.target;
                      setFormData(prev => ({
                        ...prev,
                        permissions: checked
                          ? [...prev.permissions, option.value]
                          : prev.permissions.filter(p => p !== option.value)
                      }));
                    }}
                    className="w-4 h-4 text-purple-600 bg-dark-800 border-dark-600 rounded focus:ring-purple-500 focus:border-purple-500"
                    disabled={loading}
                  />
                  <span className="text-sm text-white">{option.label}</span>
                </label>
              ))}
            </div>
          </div>

          {/* Active Status */}
          <div>
            <label className="flex items-center gap-3 cursor-pointer">
              <input
                type="checkbox"
                name="isActive"
                checked={formData.isActive}
                onChange={handleChange}
                className="w-4 h-4 text-purple-600 bg-dark-800 border-dark-600 rounded focus:ring-purple-500 focus:border-purple-500"
                disabled={loading}
              />
              <span className="text-sm text-white">Compte actif</span>
            </label>
          </div>

          {/* Submit Error */}
          {errors.submit && (
            <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg">
              {errors.submit}
            </div>
          )}

          {/* Submit Button */}
          <div className="flex gap-3 pt-4">
            <button
              type="button"
              onClick={() => navigate('/admins')}
              className="px-6 py-2.5 bg-dark-800 hover:bg-dark-700 text-white rounded-lg transition-colors"
              disabled={loading}
            >
              Annuler
            </button>
            <button
              type="submit"
              className="flex-1 px-6 py-2.5 bg-purple-600 hover:bg-purple-700 text-white rounded-lg transition-colors flex items-center justify-center gap-2"
              disabled={loading}
            >
              {loading ? (
                <>
                  <div className="animate-spin rounded-full h-4 w-4 border-b-2 border-white"></div>
                  Création en cours...
                </>
              ) : (
                <>
                  <UserPlus size={16} />
                  Créer l'administrateur
                </>
              )}
            </button>
          </div>
        </form>
      </div>

      {/* Info Card */}
      <div className="bg-dark-900 border border-dark-700 rounded-xl p-6">
        <div className="flex items-start gap-3">
          <Crown className="w-5 h-5 text-purple-400 mt-0.5" />
          <div>
            <h3 className="font-semibold text-white mb-2">Informations importantes</h3>
            <ul className="text-sm text-dark-300 space-y-1">
              <li>• L'administrateur aura accès à toutes les fonctionnalités du panneau d'administration</li>
              <li>• Les permissions déterminent les actions que l'administrateur peut effectuer</li>
              <li>• Le mot de passe doit contenir au moins 8 caractères</li>
              <li>• L'email sera utilisé pour la connexion</li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  );
}
