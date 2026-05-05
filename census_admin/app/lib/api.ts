import axios from 'axios';

const api = axios.create({
  baseURL: process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000/api',
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('admin_token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

export const authApi = {
  login: (credentials: any) => api.post('/auth/login', credentials),
};

export const adminApi = {
  getStats: () => api.get('/admin/stats'),
  getEnumerators: () => api.get('/admin/enumerators'),
  updateAssignment: (data: any) => api.patch('/admin/assignment', data),
  getMonitoring: () => api.get('/admin/monitoring'),
  getAllHouseholds: () => api.get('/admin/households'),
  deleteHousehold: (id: string) => api.delete(`/admin/households/${id}`),
  getDemographics: () => api.get('/admin/demographics'),
  getExportUrl: (format: 'csv' | 'json' | 'sdmx') => `${api.defaults.baseURL}/admin/export?format=${format}&token=${localStorage.getItem('admin_token')}`,
};

export default api;
