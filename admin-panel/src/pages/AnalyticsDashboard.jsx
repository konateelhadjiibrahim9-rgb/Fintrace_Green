import React, { useState, useEffect } from 'react';
import { trackingApi } from '../lib/api';

/**
 * Dashboard Analytics - Module de diagnostic type PostHog
 * 
 * Fonctionnalités:
 * - Suivi en temps réel des interactions utilisateurs
 * - Analyse des parcours utilisateurs
 * - Détection des anomalies
 * - Génération de rapports détaillés
 */

const AnalyticsDashboard = () => {
  const [realtimeData, setRealtimeData] = useState(null);
  const [userFlows, setUserFlows] = useState(null);
  const [painPoints, setPainPoints] = useState([]);
  const [actionAnalysis, setActionAnalysis] = useState([]);
  const [recommendations, setRecommendations] = useState([]);
  const [loading, setLoading] = useState(true);
  const [activeTab, setActiveTab] = useState('realtime');
  const [dateRange, setDateRange] = useState({
    startDate: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString().split('T')[0],
    endDate: new Date().toISOString().split('T')[0]
  });

  // Charger les données en temps réel
  useEffect(() => {
    loadRealtimeData();
    const interval = setInterval(loadRealtimeData, 5000); // Refresh toutes les 5 secondes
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

  const renderRealtimeDashboard = () => {
    if (!realtimeData) return <div>Chargement...</div>;

    return (
      <div className="space-y-6">
        {/* KPI Cards */}
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Utilisateurs Actifs</h3>
            <p className="text-3xl font-bold text-green-600">{realtimeData.activeUsers}</p>
            <p className="text-xs text-gray-400 mt-1">Dernières 5 min</p>
          </div>
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Événements Récents</h3>
            <p className="text-3xl font-bold text-blue-600">{realtimeData.recentEvents?.total || 0}</p>
            <p className="text-xs text-gray-400 mt-1">Dernières 5 min</p>
          </div>
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Actions Récentes</h3>
            <p className="text-3xl font-bold text-purple-600">{realtimeData.recentActions?.total || 0}</p>
            <p className="text-xs text-gray-400 mt-1">Dernières 5 min</p>
          </div>
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Sessions Actives</h3>
            <p className="text-3xl font-bold text-orange-600">{realtimeData.activeSessions?.length || 0}</p>
            <p className="text-xs text-gray-400 mt-1">En cours</p>
          </div>
        </div>

        {/* Event Distribution */}
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Distribution des Événements</h3>
          {Object.keys(realtimeData.recentEvents?.byType || {}).length > 0 ? (
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
              {Object.entries(realtimeData.recentEvents.byType).map(([type, count]) => (
                <div key={type} className="bg-gray-50 rounded-lg p-4">
                  <p className="text-sm font-medium capitalize">{type}</p>
                  <p className="text-2xl font-bold">{count}</p>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-gray-500">Aucun événement récent</p>
          )}
        </div>

        {/* Active Sessions */}
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Sessions Actives</h3>
          {(realtimeData.activeSessions || []).length > 0 ? (
            <div className="overflow-x-auto">
              <table className="min-w-full">
                <thead>
                  <tr className="border-b">
                    <th className="text-left py-3 px-4">User ID</th>
                    <th className="text-left py-3 px-4">Session ID</th>
                    <th className="text-left py-3 px-4">Page Views</th>
                    <th className="text-left py-3 px-4">Dernière Activité</th>
                  </tr>
                </thead>
                <tbody>
                  {realtimeData.activeSessions.map((session) => (
                    <tr key={session.sessionId} className="border-b">
                      <td className="py-3 px-4">{session.userId}</td>
                      <td className="py-3 px-4 text-sm text-gray-500">{session.sessionId}</td>
                      <td className="py-3 px-4">{session.pageViews}</td>
                      <td className="py-3 px-4 text-sm">
                        {new Date(session.lastActivity).toLocaleTimeString()}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p className="text-gray-500">Aucune session active</p>
          )}
        </div>
      </div>
    );
  };

  const renderUserFlows = () => {
    if (!userFlows) return <div>Chargement...</div>;

    return (
      <div className="space-y-6">
        {/* Flow Summary */}
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Total Flows</h3>
            <p className="text-3xl font-bold text-blue-600">{userFlows.totalFlows || 0}</p>
          </div>
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Événements Moyens</h3>
            <p className="text-3xl font-bold text-green-600">
              {(userFlows.averageEventsPerFlow || 0).toFixed(1)}
            </p>
          </div>
          <div className="bg-white rounded-lg shadow p-6">
            <h3 className="text-sm font-medium text-gray-500">Bounce Rate</h3>
            <p className="text-3xl font-bold text-red-600">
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

  const renderPainPoints = () => {
    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Points de Douleur Identifiés</h3>
          {painPoints.length === 0 ? (
            <p className="text-gray-500">Aucun point de douleur détecté</p>
          ) : (
            <div className="space-y-4">
              {painPoints.map((point, index) => (
                <div
                  key={index}
                  className={`rounded-lg p-4 border-l-4 ${
                    point.severity === 'high'
                      ? 'border-red-500 bg-red-50'
                      : 'border-yellow-500 bg-yellow-50'
                  }`}
                >
                  <div className="flex items-start justify-between">
                    <div>
                      <h4 className="font-semibold text-gray-900">{point.type}</h4>
                      <p className="text-sm text-gray-600 mt-1">{point.description}</p>
                      <p className="text-xs text-gray-500 mt-2">
                        💡 {point.recommendation}
                      </p>
                    </div>
                    <span
                      className={`px-2 py-1 rounded text-xs font-medium ${
                        point.severity === 'high'
                          ? 'bg-red-200 text-red-800'
                          : 'bg-yellow-200 text-yellow-800'
                      }`}
                    >
                      {point.severity}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    );
  };

  const renderActionAnalysis = () => {
    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Analyse des Actions</h3>
          {actionAnalysis.length === 0 ? (
            <p className="text-gray-500">Aucune donnée d'action disponible</p>
          ) : (
            <div className="space-y-4">
              {actionAnalysis.map((action) => (
                <div key={action.actionType} className="border rounded-lg p-4">
                  <h4 className="font-semibold text-gray-900">{action.actionType}</h4>
                  <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mt-4">
                    <div>
                      <p className="text-xs text-gray-500">Total</p>
                      <p className="text-lg font-bold">{action.total}</p>
                    </div>
                    <div>
                      <p className="text-xs text-gray-500">Succès</p>
                      <p className="text-lg font-bold text-green-600">
                        {action.success.count} ({action.success.rate}%)
                      </p>
                    </div>
                    <div>
                      <p className="text-xs text-gray-500">Échec</p>
                      <p className="text-lg font-bold text-red-600">
                        {action.failure.count} ({action.failure.rate}%)
                      </p>
                    </div>
                    <div>
                      <p className="text-xs text-gray-500">Durée Moyenne</p>
                      <p className="text-lg font-bold">
                        {action.averageSuccessDuration}ms
                      </p>
                    </div>
                  </div>
                  {action.commonErrors?.length > 0 && (
                    <div className="mt-4">
                      <p className="text-xs font-medium text-gray-500 mb-2">Erreurs Communes:</p>
                      <div className="space-y-1">
                        {action.commonErrors.map((error, idx) => (
                          <div key={idx} className="text-xs bg-red-50 p-2 rounded">
                            {error.code}: {error.count} occurrences
                          </div>
                        ))}
                      </div>
                    </div>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    );
  };

  const renderRecommendations = () => {
    return (
      <div className="space-y-6">
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold mb-4">Recommandations d'Amélioration</h3>
          {recommendations.length === 0 ? (
            <p className="text-gray-500">Aucune recommandation disponible</p>
          ) : (
            <div className="space-y-4">
              {recommendations.map((rec, index) => (
                <div
                  key={index}
                  className={`rounded-lg p-4 border-l-4 ${
                    rec.priority === 'high'
                      ? 'border-red-500 bg-red-50'
                      : rec.priority === 'medium'
                      ? 'border-yellow-500 bg-yellow-50'
                      : 'border-blue-500 bg-blue-50'
                  }`}
                >
                  <div className="flex items-start justify-between">
                    <div className="flex-1">
                      <div className="flex items-center gap-2 mb-2">
                        <span className="text-xs font-medium uppercase bg-gray-200 px-2 py-1 rounded">
                          {rec.category}
                        </span>
                        <span
                          className={`text-xs font-medium px-2 py-1 rounded ${
                            rec.priority === 'high'
                              ? 'bg-red-200 text-red-800'
                              : 'bg-yellow-200 text-yellow-800'
                          }`}
                        >
                          {rec.priority}
                        </span>
                      </div>
                      <h4 className="font-semibold text-gray-900">{rec.action}</h4>
                      <p className="text-sm text-gray-600 mt-1">{rec.details}</p>
                      <p className="text-xs text-green-600 mt-2">
                        📈 Impact attendu: {rec.expectedImpact}
                      </p>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    );
  };

  return (
    <div className="min-h-screen bg-gray-100">
      <div className="max-w-7xl mx-auto px-4 py-8">
        {/* Header */}
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900">Dashboard Analytics</h1>
          <p className="text-gray-600 mt-1">Module de diagnostic type PostHog</p>
        </div>

        {/* Date Range Selector */}
        <div className="bg-white rounded-lg shadow p-4 mb-6">
          <div className="flex items-center gap-4">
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
                { id: 'realtime', label: 'Temps Réel' },
                { id: 'flows', label: 'Parcours' },
                { id: 'pain-points', label: 'Points de Douleur' },
                { id: 'actions', label: 'Actions' },
                { id: 'recommendations', label: 'Recommandations' },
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
        {loading && activeTab !== 'realtime' ? (
          <div className="flex justify-center items-center h-64">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
          </div>
        ) : (
          <div>
            {activeTab === 'realtime' && renderRealtimeDashboard()}
            {activeTab === 'flows' && renderUserFlows()}
            {activeTab === 'pain-points' && renderPainPoints()}
            {activeTab === 'actions' && renderActionAnalysis()}
            {activeTab === 'recommendations' && renderRecommendations()}
          </div>
        )}
      </div>
    </div>
  );
};

export default AnalyticsDashboard;
