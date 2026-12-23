import axios from 'axios';

const configuredApiBase = import.meta.env.VITE_API_URL?.replace(/\/+$/, '');
const apiBase = configuredApiBase
  ? /\/api$/i.test(configuredApiBase)
    ? configuredApiBase
    : `${configuredApiBase}/api`
  : import.meta.env.DEV
    ? '/api'
    : '';

if (!apiBase) {
  throw new Error('VITE_API_URL doit être configurée pour l’espace administrateur.');
}

const API_BASE = apiBase;

const api = axios.create({
  baseURL: API_BASE,
  headers: { 'Content-Type': 'application/json' },
});

api.interceptors.request.use(async (config) => {
  const token = localStorage.getItem('admin_token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  } else {
    console.warn('[API] No token found in localStorage for request:', config.url);
  }
  return config;
});

api.interceptors.response.use(
  (response) => response.data,
  (error) => {
    const status = error.response?.status;
    const url = error.config?.url;

    // 401 = token invalide/expiré
    // 404 sur /auth/me = token valide mais utilisateur introuvable (donc aussi déconnexion)
    if (status === 401 || (status === 404 && url === '/auth/me')) {
      localStorage.removeItem('admin_token');
      localStorage.removeItem('admin_user');
      window.location.href = '/login';
    }
    return Promise.reject(error.response?.data?.error || { message: 'Erreur réseau' });
  }
);

export const authApi = {
  // Legacy helper retained for import compatibility: admin login uses Firebase Auth,
  // then GET /auth/me. The backend's POST /auth/admin/login returns 410 AUTH_FLOW_RETIRED.
  login: (data) => api.post('/auth/admin/login', data),
  getProfile: () => api.get('/auth/me'),
};

export const usersApi = {
  create: (data) => api.post('/users', data),
  getAll: (params) => api.get('/users', { params }),
  getById: (id) => api.get(`/users/${id}`),
  update: (id, data) => api.put(`/users/${id}`, data),
  remove: (id) => api.delete(`/users/${id}`),
  getActivity: (id, params) => api.get(`/users/${id}/activity`, { params }),
};

export const businessesApi = {
  getAll: (params) => api.get('/businesses/admin', { params }),
};

export const subscriptionsApi = {
  getAll: (params) => api.get('/subscriptions', { params }),
  getById: (id) => api.get(`/subscriptions/${id}`),
  update: (id, data) => api.put(`/subscriptions/${id}`, data),
  grantPremium: (userId, data) => api.post(`/subscriptions/grant/${userId}`, data),
  revoke: (userId) => api.post(`/subscriptions/revoke/${userId}`),
  getStats: () => api.get('/subscriptions/stats'),
};

export const transactionsApi = {
  getAll: (params) => api.get('/transactions', { params }),
  getStats: (params) => api.get('/transactions/stats', { params }),
};

export const analyticsApi = {
  getDashboard: () => api.get('/analytics/dashboard'),
  getUserGrowth: (params) => api.get('/analytics/user-growth', { params }),
  getRevenue: (params) => api.get('/analytics/revenue', { params }),
  getSystemHealth: () => api.get('/analytics/system-health'),
};

export const adminApi = {
  getAll: (params) => api.get('/admin', { params }),
  create: (data) => api.post('/admin', data),
  update: (id, data) => api.put(`/admin/${id}`, data),
  remove: (id) => api.delete(`/admin/${id}`),
  getAuditLogs: (params) => api.get('/admin/audit-logs', { params }),
  changePassword: (data) => api.put('/admin/change-password', data),
};

export const healthApi = {
  check: () => api.get('/health'),
  getStats: () => api.get('/analytics/dashboard'),
  verifyToken: () => api.get('/auth/me'),
  getTrackingStatus: () => api.get('/tracking/dashboard'),
};

export const trackingApi = {
  getDashboard: () => api.get('/tracking/dashboard'),
  getRealtime: () => api.get('/tracking/realtime'),
  getReport: (params) => api.get('/tracking/report', { params }),
  getFunnel: (data) => api.post('/tracking/funnel', data),
  getHeatmap: (params) => api.get('/tracking/heatmap', { params }),
  getPainPoints: (params) => api.get('/tracking/pain-points', { params }),
  getUserFlows: (params) => api.get('/tracking/user-flows', { params }),
  getActionAnalysis: (params) => api.get('/tracking/action-analysis', { params }),
  getRecommendations: (params) => api.get('/tracking/recommendations', { params }),
};

export { API_BASE };
export default api;
