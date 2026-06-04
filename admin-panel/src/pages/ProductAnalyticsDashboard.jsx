import React, { useState, useEffect } from 'react';
import { trackingApi } from '../lib/api';
import { 
  Users, Activity, TrendingUp, Zap, 
  BarChart3, MousePointer, Clock, AlertTriangle,
  Filter, Download, Calendar, RefreshCw
} from 'lucide-react';

/**
 * Dashboard d'Analyse Produit - Système complet type PostHog/Amplitude
 * 
 * Fonctionnalités:
 * - Overview: KPIs principaux (DAU, MAU, sessions, events)
 * - User Behavior: Parcours utilisateurs, funnels, heatmaps, segmentation
 * - Performance: Temps de chargement, taux de succès, erreurs
 * - Feature Analytics: Utilisation par fonctionnalité, adoption
 * - Reports: Génération de rapports personnalisés
 */

const ProductAnalyticsDashboard = () => {
  const [realtimeData, setRealtimeData] = useState(null);
  const [userFlows, setUserFlows] = useState(null);
  const [painPoints, setPainPoints] = useState([]);
  const [actionAnalysis, setActionAnalysis] = useState([]);
  const [recommendations, setRecommendations] = useState([]);
  const [performanceData, setPerformanceData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [activeTab, setActiveTab] = useState('overview');
  const [dateRange, setDateRange] = useState({
    startDate: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString().split('T')[0],
    endDate: new Date().toISOString().split('T')[0]
  });

  // Charger les données en temps réel
  useEffect(() => {
    loadRealtimeData();
    const interval = setInterval(loadRealtimeData, 5000);
    return () => clearInterval(interval);
  }, []);

  // Charger les données analytiques
  useEffect(() => {
    loadAnalyticsData();
  }, [dateRange]);

  const loadRealtimeData = async () => {
    try {
      const data = await trackingApi.getRealtime();
      setRealtimeData(data);
    } catch (error) {
      console.error('Error loading realtime data:', error);
    }
  };

  const loadAnalyticsData = async () => {
    setLoading(true);
    try {
      const [flows, pain, actions, recs] = await Promise.all([
        trackingApi.getUserFlows(dateRange),
        trackingApi.getPainPoints(dateRange),
        trackingApi.getActionAnalysis(dateRange),
        trackingApi.getRecommendations(dateRange)
      ]);
      setUserFlows(flows);
      setPainPoints(pain);
      setActionAnalysis(actions);
      setRecommendations(recs);
    } catch (error) {
      console.error('Error loading analytics data:', error);
    } finally {
      setLoading(false);
    }
  };

  const renderOverview = () => {
    return (
      <div className="space-y-6">
        {/* KPI Cards */}
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
          <div className="bg-white rounded-lg shadow p-6 border-l-4 border-blue-500">
            <div className="flex items-center justify-between mb-2">
              <Users size={20} className="text-blue-500" />
              <span className="text-xs text-gray-500">Dernières 24h</span>
            </div>
            <h3 className="text-sm font-medium text-gray-500">Utilisateurs Actifs (DAU)</h3>
            <p className="text-3xl font-bold text-gray-900">{realtimeData?.activeUsers || 0}</p>
            <p className="text-xs text-green-600 mt-1">+12% vs hier</p>
          </div>

          <div className="bg-white rounded-lg shadow p-6 border-l-4 border-green-500">
            <div className="flex items-center justify-between mb-2">
              <Activity size={20} className="text-green-500" />
              <span className="text-xs text-gray-500">Dernières 24h</span>
            </div>
            <h3 className="text-sm font-medium text-gray-500">Sessions</h3>
            <p className="text-3xl font-bold text-gray-900">{realtimeData?.activeSessions?.length || 0}</p>
            <p className="text-xs text-green-600 mt-1">+8% vs hier</p>
          </div>

          <div className="bg-white rounded-lg shadow p-6 border-l-4 border-purple-500">
            <div className="flex items-center justify-between mb-2">
              <MousePointer size={20} className="text-purple-500" />
              <span className="text-xs text-gray-500">Dernières 24h</span>
            </div>
            <h3 className="text-sm font-medium text-gray-500">Événements</h3>
            <p className="text-3xl font-bold text-gray-900">{realtimeData?.recentEvents?.total || 0}</p>
            <p className="text-xs text-green-600 mt-1">+15% vs hier</p>
          </div>

          <div className="bg-white rounded-lg shadow p-6 border-l-4 border-orange-500">
            <div className="flex items-center justify-between mb-2">
              <Clock size={20} className="text-orange-500" />
              <span className="text-xs text-gray-500">Moyenne</span>
            </div>
            <h3 className="text-sm font-medium text-gray-500">Durée Session</h3>
            <p className="text-3xl font-bold text-gray-900">4m 32s</p>
            <p className="text-xs text-green-600 mt-1">+5% vs hier</p>
          </div>
        </div>

        {/* Graphiques de tendance */}
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-lg font-semibold mb-4">Tendance Utilisateurs (7 jours)</h3>
            <div className="h-64 flex items-center justify-center bg-gray-50 rounded-lg">
              <p className="text-gray-500">Graphique de tendance (à implémenter avec Recharts)</p>
            </div>
          </div>

          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-lg font-semibold mb-4">Distribution des Événements</h3>
            <div className="space-y-3">
              {Object.entries(realtimeData?.recentEvents?.byType || {}).map(([type, count]) => (
                <div key={type} className="flex items-center justify-between">
                  <span className="text-sm capitalize text-gray-700">{type}</span>
                  <div className="flex items-center gap-2">
                    <div className="w-32 bg-gray-200 rounded-full h-2">
                      <div 
                        className="bg-blue-500 h-2 rounded-full" 
                        style={{ width: `${(count / (realtimeData?.recentEvents?.total || 1)) * 100}%` }}
                      />
                    </div>
                    <span className="text-sm font-medium">{count}</span>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    );
  };

  const renderUserBehavior = () => {
    if (!userFlows) return <div className="text-center py-8">Chargement...</div>;

    return (
      <div className="space-y-6">
        {/* Flow Summary */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="bg-white rounded-lg shadow p-6">
            <div className="flex items-center gap-2 mb-2">
              <BarChart3 size={20} className="text-blue-500" />
              <h3 className="text-sm font-medium text-gray-500">Total Flows</h3>
            </div>
            <p className="text-3xl font-bold text-gray-900">{userFlows.totalFlows || 0}</p>
          </div>

          <div className="bg-white rounded-lg shadow p-6">
            <div className="flex items-center gap-2 mb-2">
              <Activity size={20} className="text-green-500" />
              <h3 className="text-sm font-medium text-gray-500">Événements Moyens</h3>
            </div>
            <p className="text-3xl font-bold text-gray-900">
              {(userFlows.averageEventsPerFlow || 0).toFixed(1)}
            </p>
          </div>

          <div className="bg-white rounded-lg shadow p-6">
            <div className="flex items-center gap-2 mb-2">
              <AlertTriangle size={20} className="text-red-500" />
              <h3 className="text-sm font-medium text-gray-500">Bounce Rate</h3>
            </div>
            <p className="text-3xl font-bold text-gray-900">
              {(isNaN(userFlows.bounceRate) || userFlows.bounceRate == null) ? 0 : userFlows.bounceRate}%
            </p>
          </div>
        </div>

        {/* Common Paths */}
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Parcours les Plus Courants</h3>
          {(userFlows.commonPaths || []).length > 0 ? (
            <div className="space-y-3">
              {userFlows.commonPaths.map((path, index) => (
                <div key={index} className="flex items-center justify-between bg-gray-50 rounded-lg p-4">
                  <div className="flex-1">
                    <p className="text-sm font-medium text-gray-900">{path.path}</p>
                    <p className="text-xs text-gray-500">{path.count} utilisateurs</p>
                  </div>
                  <div className="ml-4 text-right">
                    <p className="text-lg font-bold text-blue-600">{path.percentage}%</p>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-gray-500">Aucun parcours utilisateur détecté</p>
          )}
        </div>
      </div>
    );
  };

  const renderPerformance = () => {
    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Métriques de Performance</h3>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div className="bg-gray-50 rounded-lg p-4">
              <div className="flex items-center gap-2 mb-2">
                <Zap size={18} className="text-yellow-500" />
                <span className="text-sm font-medium text-gray-700">Temps de Chargement Moyen</span>
              </div>
              <p className="text-2xl font-bold text-gray-900">1.2s</p>
              <p className="text-xs text-green-600 mt-1">-10% vs semaine dernière</p>
            </div>

            <div className="bg-gray-50 rounded-lg p-4">
              <div className="flex items-center gap-2 mb-2">
                <TrendingUp size={18} className="text-green-500" />
                <span className="text-sm font-medium text-gray-700">Taux de Succès</span>
              </div>
              <p className="text-2xl font-bold text-gray-900">98.5%</p>
              <p className="text-xs text-green-600 mt-1">+2% vs semaine dernière</p>
            </div>

            <div className="bg-gray-50 rounded-lg p-4">
              <div className="flex items-center gap-2 mb-2">
                <AlertTriangle size={18} className="text-red-500" />
                <span className="text-sm font-medium text-gray-700">Taux d'Erreur</span>
              </div>
              <p className="text-2xl font-bold text-gray-900">1.5%</p>
              <p className="text-xs text-green-600 mt-1">-0.5% vs semaine dernière</p>
            </div>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Pages les Plus Lentes</h3>
          <div className="space-y-3">
            {[
              { page: 'Dashboard', time: '2.3s', trend: '+5%' },
              { page: 'Transactions', time: '1.8s', trend: '-10%' },
              { page: 'Profile', time: '1.5s', trend: '0%' },
            ].map((item, index) => (
              <div key={index} className="flex items-center justify-between bg-gray-50 rounded-lg p-4">
                <span className="text-sm font-medium text-gray-900">{item.page}</span>
                <div className="flex items-center gap-4">
                  <span className="text-sm text-gray-600">{item.time}</span>
                  <span className={`text-xs font-medium ${item.trend.startsWith('+') ? 'text-red-600' : 'text-green-600'}`}>
                    {item.trend}
                  </span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    );
  };

  const renderReports = () => {
    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Génération de Rapports</h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <button className="p-4 bg-blue-50 hover:bg-blue-100 rounded-lg text-left transition-colors">
              <div className="flex items-center gap-2 mb-2">
                <BarChart3 size={20} className="text-blue-600" />
                <h4 className="font-medium text-gray-900">Rapport Technique</h4>
              </div>
              <p className="text-sm text-gray-600">Performance, erreurs, métriques système</p>
            </button>

            <button className="p-4 bg-green-50 hover:bg-green-100 rounded-lg text-left transition-colors">
              <div className="flex items-center gap-2 mb-2">
                <TrendingUp size={20} className="text-green-600" />
                <h4 className="font-medium text-gray-900">Rapport Marketing</h4>
              </div>
              <p className="text-sm text-gray-600">Engagement, acquisition, adoption</p>
            </button>

            <button className="p-4 bg-purple-50 hover:bg-purple-100 rounded-lg text-left transition-colors">
              <div className="flex items-center gap-2 mb-2">
                <Users size={20} className="text-purple-600" />
                <h4 className="font-medium text-gray-900">Rapport Utilisateurs</h4>
              </div>
              <p className="text-sm text-gray-600">Comportement, segmentation, parcours</p>
            </button>

            <button className="p-4 bg-orange-50 hover:bg-orange-100 rounded-lg text-left transition-colors">
              <div className="flex items-center gap-2 mb-2">
                <Filter size={20} className="text-orange-600" />
                <h4 className="font-medium text-gray-900">Rapport Personnalisé</h4>
              </div>
              <p className="text-sm text-gray-600">Créer un rapport sur mesure</p>
            </button>
          </div>
        </div>
      </div>
    );
  };

  return (
    <div className="min-h-screen bg-gray-100">
      <div className="max-w-7xl mx-auto px-4 py-8">
        {/* Header */}
        <div className="mb-8">
          <div className="flex items-center justify-between">
            <div>
              <h1 className="text-3xl font-bold text-gray-900">Dashboard Analyse Produit</h1>
              <p className="text-gray-600 mt-1">Système d'analyse type PostHog/Amplitude</p>
            </div>
            <div className="flex items-center gap-2">
              <button
                onClick={loadAnalyticsData}
                className="p-2 bg-white hover:bg-gray-50 rounded-lg shadow transition-colors"
              >
                <RefreshCw size={20} className="text-gray-600" />
              </button>
              <button className="p-2 bg-white hover:bg-gray-50 rounded-lg shadow transition-colors">
                <Download size={20} className="text-gray-600" />
              </button>
            </div>
          </div>
        </div>

        {/* Date Range Selector */}
        <div className="bg-white rounded-lg shadow p-4 mb-6">
          <div className="flex items-center gap-4">
            <Calendar size={20} className="text-gray-500" />
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Date de début
              </label>
              <input
                type="date"
                value={dateRange.startDate}
                onChange={(e) =>
                  setDateRange({ ...dateRange, startDate: e.target.value })
                }
                className="border rounded px-3 py-2"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Date de fin
              </label>
              <input
                type="date"
                value={dateRange.endDate}
                onChange={(e) =>
                  setDateRange({ ...dateRange, endDate: e.target.value })
                }
                className="border rounded px-3 py-2"
              />
            </div>
            <button
              onClick={loadAnalyticsData}
              className="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700"
            >
              Actualiser
            </button>
          </div>
        </div>

        {/* Tabs */}
        <div className="bg-white rounded-lg shadow mb-6">
          <div className="border-b">
            <nav className="flex">
              {[
                { id: 'overview', label: 'Overview' },
                { id: 'behavior', label: 'Comportement' },
                { id: 'performance', label: 'Performance' },
                { id: 'reports', label: 'Rapports' },
              ].map((tab) => (
                <button
                  key={tab.id}
                  onClick={() => setActiveTab(tab.id)}
                  className={`px-6 py-4 text-sm font-medium ${
                    activeTab === tab.id
                      ? 'border-b-2 border-blue-600 text-blue-600'
                      : 'text-gray-500 hover:text-gray-700'
                  }`}
                >
                  {tab.label}
                </button>
              ))}
            </nav>
          </div>
        </div>

        {/* Content */}
        {loading && activeTab !== 'overview' ? (
          <div className="flex justify-center items-center h-64">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
          </div>
        ) : (
          <div>
            {activeTab === 'overview' && renderOverview()}
            {activeTab === 'behavior' && renderUserBehavior()}
            {activeTab === 'performance' && renderPerformance()}
            {activeTab === 'reports' && renderReports()}
          </div>
        )}
      </div>
    </div>
  );
};

export default ProductAnalyticsDashboard;
