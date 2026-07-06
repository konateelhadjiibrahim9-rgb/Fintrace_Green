import { useState, useEffect, useCallback, useMemo } from 'react';
import { Users, CreditCard, ArrowLeftRight, TrendingUp, Crown, Activity, DollarSign, UserPlus } from 'lucide-react';
import { analyticsApi } from '../lib/api';
import StatCard from '../components/StatCard';
import { useAuth } from '../context/AuthContext';
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, BarChart, Bar } from 'recharts';

const DashboardPage = () => {
  const { isAuthenticated, admin } = useAuth();
  const [stats, setStats] = useState(null);
  const [growth, setGrowth] = useState([]);
  const [revenue, setRevenue] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadData = useCallback(async () => {
    if (!isAuthenticated) {
      console.log('[Dashboard] Not authenticated, skipping data load');
      return;
    }
    
    try {
      setLoading(true);
      console.log('[Dashboard] Loading analytics data...');
      const [dashRes, growthRes, revenueRes] = await Promise.all([
        analyticsApi.getDashboard(),
        analyticsApi.getUserGrowth({ period: '30d' }),
        analyticsApi.getRevenue({ period: '30d' }),
      ]);
      setStats(dashRes.data);
      setGrowth(growthRes.data || []);
      setRevenue(revenueRes?.data?.dailyRevenue || []);
      console.log('[Dashboard] Data loaded successfully');
    } catch (err) {
      console.error('[Dashboard] Error loading data:', err);
      setError('Erreur de chargement des données');
    } finally {
      setLoading(false);
    }
  }, [isAuthenticated]);

  useEffect(() => {
    if (isAuthenticated) {
      loadData();
    } else {
      setLoading(false);
    }
  }, [loadData, isAuthenticated]);

  const fmt = useCallback((n) => new Intl.NumberFormat('fr-FR').format(n || 0), []);
  const fmtCurrency = useCallback((n) => new Intl.NumberFormat('fr-FR', { style: 'currency', currency: 'XOF', maximumFractionDigits: 0 }).format(n || 0), []);

  const statsCards = useMemo(() => [
    { title: "Utilisateurs", value: fmt(stats?.users?.total), subtitle: `${fmt(stats?.users?.newThisMonth)} ce mois`, icon: Users, color: "blue", trend: "up", trendValue: `+${stats?.users?.newThisMonth || 0}` },
    { title: "Premium actifs", value: fmt(stats?.users?.premium), subtitle: `${fmt(stats?.users?.trial)} en essai`, icon: Crown, color: "primary" },
    { title: "Transactions", value: fmt(stats?.transactions?.total), subtitle: `${fmt(stats?.transactions?.today)} aujourd'hui`, icon: ArrowLeftRight, color: "green" },
    { title: "Revenus", value: fmtCurrency(stats?.business?.totalRevenue), subtitle: `Taux conv. ${stats?.users?.conversionRate || 0}%`, icon: DollarSign, color: "purple" },
  ], [stats, fmt, fmtCurrency]);

  const secondaryStatsCards = useMemo(() => [
    { title: "Utilisateurs actifs", value: fmt(stats?.users?.active), icon: Activity, color: "green" },
    { title: "Comptes suspendus", value: fmt(stats?.users?.suspended), icon: Users, color: "red" },
    { title: "Volume total", value: fmtCurrency(stats?.transactions?.totalVolume), icon: DollarSign, color: "orange" },
    { title: "Tx/utilisateur (moy.)", value: fmt(stats?.transactions?.averagePerUser), icon: ArrowLeftRight, color: "blue" },
  ], [stats, fmt, fmtCurrency]);

  if (loading) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="animate-spin rounded-full h-8 w-8 border-b-2 border-primary-500" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="bg-red-500/10 border border-red-500/20 text-red-400 p-4 rounded-lg">
        {error}
        <button onClick={loadData} className="ml-4 underline hover:no-underline">Réessayer</button>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold text-white">Tableau de bord</h1>
        <p className="text-dark-400 mt-1">Vue d'ensemble de FinTrace</p>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {statsCards.map((card, index) => (
          <StatCard key={index} {...card} />
        ))}
      </div>

      {/* Charts */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* User Growth Chart */}
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="font-semibold text-white">Croissance utilisateurs</h3>
              <p className="text-xs text-dark-400">30 derniers jours</p>
            </div>
            <UserPlus size={20} className="text-blue-400" />
          </div>
          {growth && growth.length > 0 ? (
            <ResponsiveContainer width="100%" height={220}>
              <BarChart data={growth}>
                <CartesianGrid strokeDasharray="3 3" stroke="#334155" />
                <XAxis dataKey="date" tick={{ fill: '#94a3b8', fontSize: 10 }} tickFormatter={(v) => v?.slice(5)} />
                <YAxis tick={{ fill: '#94a3b8', fontSize: 10 }} />
                <Tooltip contentStyle={{ background: '#1e293b', border: '1px solid #334155', borderRadius: 8, color: '#f1f5f9' }} />
                <Bar dataKey="count" fill="#60a5fa" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          ) : (
            <div className="flex items-center justify-center h-[220px] text-dark-400 text-sm">
              Aucune donnée de croissance disponible
            </div>
          )}
        </div>

        {/* Revenue Chart */}
        <div className="bg-dark-900 border border-dark-700 rounded-xl p-5">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h3 className="font-semibold text-white">Revenus</h3>
              <p className="text-xs text-dark-400">30 derniers jours</p>
            </div>
            <TrendingUp size={20} className="text-primary-400" />
          </div>
          {revenue && revenue.length > 0 ? (
            <ResponsiveContainer width="100%" height={220}>
              <LineChart data={revenue}>
                <CartesianGrid strokeDasharray="3 3" stroke="#334155" />
                <XAxis dataKey="date" tick={{ fill: '#94a3b8', fontSize: 10 }} tickFormatter={(v) => v?.slice(5)} />
                <YAxis tick={{ fill: '#94a3b8', fontSize: 10 }} />
                <Tooltip contentStyle={{ background: '#1e293b', border: '1px solid #334155', borderRadius: 8, color: '#f1f5f9' }} formatter={(v) => [fmtCurrency(v), 'Revenu']} />
                <Line type="monotone" dataKey="amount" stroke="#f59e0b" strokeWidth={2} dot={false} />
              </LineChart>
            </ResponsiveContainer>
          ) : (
            <div className="flex items-center justify-center h-[220px] text-dark-400 text-sm">
              Aucune donnée de revenu disponible
            </div>
          )}
        </div>
      </div>

      {/* Secondary Stats */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {secondaryStatsCards.map((card, index) => (
          <StatCard key={index} {...card} />
        ))}
      </div>
    </div>
  );
};

export default DashboardPage;
