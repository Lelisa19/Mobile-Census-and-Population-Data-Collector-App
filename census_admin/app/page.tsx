"use client";

import { useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { adminApi } from "./lib/api";
import { 
  Users, 
  Home, 
  RefreshCw, 
  CheckCircle, 
  AlertTriangle,
  Activity,
  MapPin,
  Clock,
  LogOut,
  Trash2,
  ChevronRight,
  Database,
  Plus,
  BarChart3,
  Map as MapIcon,
  Download,
  PieChart as PieChartIcon
} from "lucide-react";
import { 
  BarChart, 
  Bar, 
  XAxis, 
  YAxis, 
  CartesianGrid, 
  Tooltip, 
  ResponsiveContainer, 
  PieChart, 
  Pie, 
  Cell,
  Legend
} from 'recharts';

// Dynamic import for Leaflet (client-side only)
import dynamic from 'next/dynamic';
const MapContainer = dynamic(() => import('react-leaflet').then(mod => mod.MapContainer), { ssr: false });
const TileLayer = dynamic(() => import('react-leaflet').then(mod => mod.TileLayer), { ssr: false });
const Marker = dynamic(() => import('react-leaflet').then(mod => mod.Marker), { ssr: false });
const Popup = dynamic(() => import('react-leaflet').then(mod => mod.Popup), { ssr: false });

import 'leaflet/dist/leaflet.css';
import L from 'leaflet';

// Fix Leaflet icon issue
if (typeof window !== 'undefined') {
  // @ts-ignore
  delete L.Icon.Default.prototype._getIconUrl;
  L.Icon.Default.mergeOptions({
    iconRetinaUrl: 'https://unpkg.com/leaflet@1.7.1/dist/images/marker-icon-2x.png',
    iconUrl: 'https://unpkg.com/leaflet@1.7.1/dist/images/marker-icon.png',
    shadowUrl: 'https://unpkg.com/leaflet@1.7.1/dist/images/marker-shadow.png',
  });
}

export default function AdminDashboard() {
  const [activeTab, setActiveTab] = useState<"overview" | "households" | "enumerators" | "analytics" | "map">("overview");
  const [stats, setStats] = useState<any>(null);
  const [monitoring, setMonitoring] = useState<any>(null);
  const [enumerators, setEnumerators] = useState<any[]>([]);
  const [allHouseholds, setAllHouseholds] = useState<any[]>([]);
  const [demographics, setDemographics] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [user, setUser] = useState<any>(null);
  const router = useRouter();

  useEffect(() => {
    const token = localStorage.getItem("admin_token");
    const storedUser = localStorage.getItem("admin_user");
    
    if (!token || !storedUser) {
      router.push("/login");
      return;
    }

    setUser(JSON.parse(storedUser));

    const fetchData = async () => {
      try {
        const [statsRes, monRes, enumRes, houseRes, demoRes] = await Promise.all([
          adminApi.getStats(),
          adminApi.getMonitoring(),
          adminApi.getEnumerators(),
          adminApi.getAllHouseholds(),
          adminApi.getDemographics()
        ]);
        setStats(statsRes.data);
        setMonitoring(monRes.data);
        setEnumerators(enumRes.data);
        setAllHouseholds(houseRes.data);
        setDemographics(demoRes.data);
      } catch (err: any) {
        console.error("Failed to fetch dashboard data", err);
        if (err.response?.status === 401) {
          localStorage.removeItem("admin_token");
          router.push("/login");
        }
      } finally {
        setLoading(false);
      }
    };
    fetchData();
  }, [router]);

  const handleLogout = () => {
    localStorage.removeItem("admin_token");
    localStorage.removeItem("admin_user");
    router.push("/login");
  };

  const deleteHousehold = async (id: string) => {
    if (!confirm("Are you sure you want to delete this census record permanently?")) return;
    try {
      await adminApi.deleteHousehold(id);
      setAllHouseholds(allHouseholds.filter(h => h._id !== id));
      // Refresh stats
      const statsRes = await adminApi.getStats();
      setStats(statsRes.data);
    } catch (err) {
      alert("Failed to delete record");
    }
  };

  const COLORS = ['#0088FE', '#00C49F', '#FFBB28', '#FF8042', '#8884d8'];

  if (loading) return (
    <div className="flex items-center justify-center min-h-screen">
      <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-blue-600"></div>
    </div>
  );

  return (
    <div className="min-h-screen bg-gray-50 flex">
      {/* Sidebar */}
      <aside className="w-64 bg-white border-r border-gray-200 hidden lg:flex flex-col">
        <div className="p-6 border-b border-gray-100">
          <div className="bg-blue-600 text-white p-2 rounded-lg w-fit mb-4">
            <Database className="w-6 h-6" />
          </div>
          <h2 className="text-xl font-bold text-gray-900">Census Control</h2>
        </div>
        <nav className="flex-1 p-4 space-y-2">
          <SidebarLink 
            icon={<Activity className="w-5 h-5" />} 
            label="Overview" 
            active={activeTab === "overview"} 
            onClick={() => setActiveTab("overview")}
          />
          <SidebarLink 
            icon={<BarChart3 className="w-5 h-5" />} 
            label="Analytics" 
            active={activeTab === "analytics"} 
            onClick={() => setActiveTab("analytics")}
          />
          <SidebarLink 
            icon={<MapIcon className="w-5 h-5" />} 
            label="GIS Mapping" 
            active={activeTab === "map"} 
            onClick={() => setActiveTab("map")}
          />
          <SidebarLink 
            icon={<Home className="w-5 h-5" />} 
            label="Households" 
            active={activeTab === "households"} 
            onClick={() => setActiveTab("households")}
          />
          <SidebarLink 
            icon={<Users className="w-5 h-5" />} 
            label="Enumerators" 
            active={activeTab === "enumerators"} 
            onClick={() => setActiveTab("enumerators")}
          />
        </nav>
        <div className="p-4 border-t border-gray-100">
          <button 
            onClick={handleLogout}
            className="flex items-center gap-3 text-gray-500 hover:text-red-600 font-medium p-3 rounded-lg w-full transition-colors"
          >
            <LogOut className="w-5 h-5" /> Logout
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <main className="flex-1 p-8 overflow-y-auto">
        <header className="mb-8 flex justify-between items-center">
          <div>
            <h1 className="text-3xl font-bold text-gray-900 capitalize">{activeTab} Dashboard</h1>
            <p className="text-gray-500">Managing {user?.fullName || "Supervisor"}'s Zone</p>
          </div>
          <div className="flex gap-4">
            <a 
              href={adminApi.getExportUrl('csv')}
              className="bg-white px-4 py-2 rounded-lg border border-gray-200 text-sm font-bold flex items-center gap-2 hover:bg-gray-50"
            >
              <Download className="w-4 h-4" /> CSV
            </a>
            <a 
              href={adminApi.getExportUrl('sdmx')}
              className="bg-white px-4 py-2 rounded-lg border border-gray-200 text-sm font-bold flex items-center gap-2 hover:bg-gray-50"
            >
              <Download className="w-4 h-4" /> SDMX
            </a>
            <div className="bg-white p-4 rounded-lg shadow-sm flex items-center gap-3 border border-gray-100">
              <div className="bg-green-100 p-2 rounded-full">
                <Activity className="text-green-600 w-5 h-5" />
              </div>
              <div>
                <p className="text-xs text-gray-500 uppercase font-bold">Live Status</p>
                <p className="text-xl font-bold text-gray-900">{monitoring?.activeNow || 0} Online</p>
              </div>
            </div>
          </div>
        </header>

        {activeTab === "overview" && (
          <>
            {/* Stats Grid */}
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-8">
              <StatCard 
                icon={<Users className="w-6 h-6 text-blue-600" />} 
                title="Enumerators" 
                value={stats?.totalEnumerators || 0}
                color="blue"
              />
              <StatCard 
                icon={<Home className="w-6 h-6 text-purple-600" />} 
                title="Households" 
                value={stats?.totalHouseholds || 0}
                color="purple"
              />
              <StatCard 
                icon={<RefreshCw className="w-6 h-6 text-amber-600" />} 
                title="Pending" 
                value={stats?.pendingSync || 0}
                color="amber"
              />
              <StatCard 
                icon={<CheckCircle className="w-6 h-6 text-green-600" />} 
                title="Synced" 
                value={stats?.syncedCount || 0}
                color="green"
              />
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
              <div className="lg:col-span-2 space-y-8">
                {/* Recent Activity */}
                <div className="bg-white rounded-xl shadow-sm border border-gray-100 p-6">
                  <h2 className="text-xl font-bold text-gray-900 mb-6">Real-time Feed</h2>
                  <div className="space-y-6">
                    {stats?.recentActivity?.map((act: any) => (
                      <div key={act.id} className="flex gap-4 items-center p-3 hover:bg-gray-50 rounded-lg transition-colors">
                        <div className="bg-blue-100 p-2 rounded-full">
                          <RefreshCw className="w-4 h-4 text-blue-600" />
                        </div>
                        <div className="flex-1">
                          <p className="text-sm text-gray-900 font-medium">
                            <span className="font-bold text-blue-600">{act.enumerator}</span> synced household {act.householdId}
                          </p>
                          <p className="text-xs text-gray-500 flex items-center gap-1 mt-1">
                            <MapPin className="w-3 h-3" /> {act.area}
                          </p>
                        </div>
                        <span className="text-xs text-gray-400 font-medium">{new Date(act.time).toLocaleTimeString()}</span>
                      </div>
                    ))}
                  </div>
                </div>
              </div>

                  {/* Alerts */}
                  <div className="bg-white rounded-xl shadow-sm border border-gray-100 p-6">
                    <div className="flex items-center justify-between mb-6">
                      <h2 className="text-xl font-bold text-gray-900">System Alerts</h2>
                      <span className="bg-red-100 text-red-600 text-xs px-2 py-1 rounded-full font-bold">
                        {(monitoring?.alerts?.length || 0) + (demographics?.anomalies?.length || 0)} New
                      </span>
                    </div>
                    <div className="space-y-4 max-h-[400px] overflow-y-auto pr-2">
                      {/* Operational Alerts */}
                      {monitoring?.alerts?.map((alert: any, idx: number) => (
                        <div key={`op-${idx}`} className="flex gap-4 p-4 bg-red-50 rounded-lg border border-red-100">
                          <div className="bg-red-100 p-2 rounded-lg h-fit">
                            <AlertTriangle className="text-red-600 w-5 h-5" />
                          </div>
                          <div>
                            <p className="font-bold text-red-900 text-sm">Inactive Enumerator</p>
                            <p className="text-xs text-red-700 mt-1">{alert.enumerator} has not synced data for 24h.</p>
                          </div>
                        </div>
                      ))}
                      
                      {/* AI Anomaly Detection Alerts */}
                      {demographics?.anomalies?.map((anomaly: any, idx: number) => (
                        <div key={`ai-${idx}`} className="flex gap-4 p-4 bg-amber-50 rounded-lg border border-amber-100">
                          <div className="bg-amber-100 p-2 rounded-lg h-fit">
                            <Activity className="text-amber-600 w-5 h-5" />
                          </div>
                          <div>
                            <p className="font-bold text-amber-900 text-sm">AI: {anomaly.type}</p>
                            <p className="text-[10px] text-amber-800 font-mono mt-0.5">{anomaly.householdId}</p>
                            <p className="text-xs text-amber-700 mt-1">{anomaly.message}</p>
                          </div>
                        </div>
                      ))}

                      {(!monitoring?.alerts?.length && !demographics?.anomalies?.length) && (
                        <p className="text-center text-gray-400 py-8 italic text-sm">No active alerts</p>
                      )}
                    </div>
                  </div>
            </div>
          </>
        )}

        {activeTab === "analytics" && (
          <div className="space-y-8">
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
              {/* Age Distribution */}
              <div className="bg-white p-6 rounded-xl border border-gray-100 shadow-sm">
                <h3 className="text-lg font-bold text-gray-900 mb-6">Age Distribution</h3>
                <div className="h-80">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart data={Object.entries(demographics?.ageGroups || {}).map(([key, value]) => ({ name: key, value }))}>
                      <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f0f0f0" />
                      <XAxis dataKey="name" axisLine={false} tickLine={false} />
                      <YAxis axisLine={false} tickLine={false} />
                      <Tooltip cursor={{fill: '#f9fafb'}} contentStyle={{borderRadius: '8px', border: 'none', boxShadow: '0 4px 6px -1px rgb(0 0 0 / 0.1)'}} />
                      <Bar dataKey="value" fill="#3b82f6" radius={[4, 4, 0, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              </div>

              {/* Gender Split */}
              <div className="bg-white p-6 rounded-xl border border-gray-100 shadow-sm">
                <h3 className="text-lg font-bold text-gray-900 mb-6">Gender Distribution</h3>
                <div className="h-80">
                  <ResponsiveContainer width="100%" height="100%">
                    <PieChart>
                      <Pie
                        data={Object.entries(demographics?.gender || {}).map(([key, value]) => ({ name: key, value }))}
                        cx="50%"
                        cy="50%"
                        innerRadius={60}
                        outerRadius={100}
                        paddingAngle={5}
                        dataKey="value"
                      >
                        {Object.entries(demographics?.gender || {}).map((entry, index) => (
                          <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                        ))}
                      </Pie>
                      <Tooltip />
                      <Legend verticalAlign="bottom" height={36}/>
                    </PieChart>
                  </ResponsiveContainer>
                </div>
              </div>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
              {/* Water Sources */}
              <div className="bg-white p-6 rounded-xl border border-gray-100 shadow-sm">
                <h3 className="text-lg font-bold text-gray-900 mb-6">Water Sources</h3>
                <div className="h-80">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart layout="vertical" data={Object.entries(demographics?.waterSources || {}).map(([key, value]) => ({ name: key, value }))}>
                      <CartesianGrid strokeDasharray="3 3" horizontal={false} stroke="#f0f0f0" />
                      <XAxis type="number" axisLine={false} tickLine={false} />
                      <YAxis dataKey="name" type="category" axisLine={false} tickLine={false} width={100} />
                      <Tooltip />
                      <Bar dataKey="value" fill="#10b981" radius={[0, 4, 4, 0]} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              </div>

              {/* Housing Types */}
              <div className="bg-white p-6 rounded-xl border border-gray-100 shadow-sm">
                <h3 className="text-lg font-bold text-gray-900 mb-6">Housing Types</h3>
                <div className="h-80">
                  <ResponsiveContainer width="100%" height="100%">
                    <PieChart>
                      <Pie
                        data={Object.entries(demographics?.housingTypes || {}).map(([key, value]) => ({ name: key, value }))}
                        cx="50%"
                        cy="50%"
                        outerRadius={100}
                        dataKey="value"
                        label
                      >
                        {Object.entries(demographics?.housingTypes || {}).map((entry, index) => (
                          <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                        ))}
                      </Pie>
                      <Tooltip />
                      <Legend />
                    </PieChart>
                  </ResponsiveContainer>
                </div>
              </div>
            </div>
          </div>
        )}

        {activeTab === "map" && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden h-[600px] relative">
            <div className="absolute top-4 left-4 z-[1000] bg-white p-3 rounded-lg shadow-md border border-gray-100 max-w-xs">
              <h3 className="font-bold text-sm text-gray-900 mb-1">GIS Visualization</h3>
              <p className="text-[10px] text-gray-500">Showing all {allHouseholds.length} household GPS coordinates.</p>
            </div>
            {typeof window !== 'undefined' && (
              <MapContainer 
                center={[9.03, 38.74]} 
                zoom={12} 
                style={{ height: '100%', width: '100%' }}
                scrollWheelZoom={true}
              >
                <TileLayer
                  attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
                  url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
                />
                {allHouseholds.map((h) => {
                  const coords = h.gpsLocation?.split(',').map(Number);
                  if (!coords || coords.length !== 2 || isNaN(coords[0]) || isNaN(coords[1])) return null;
                  return (
                    <Marker key={h._id} position={[coords[0], coords[1]]}>
                      <Popup>
                        <div className="p-1">
                          <p className="font-bold text-blue-600 text-sm mb-1">{h.householdId}</p>
                          <p className="text-xs text-gray-600 mb-1"><b>Village:</b> {h.villageArea}</p>
                          <p className="text-xs text-gray-600 mb-1"><b>Family:</b> {h.familySize}</p>
                          <p className="text-xs text-gray-600"><b>By:</b> {h.createdBy?.fullName}</p>
                        </div>
                      </Popup>
                    </Marker>
                  );
                })}
              </MapContainer>
            )}
          </div>
        )}

        {activeTab === "households" && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="p-6 border-b border-gray-50 flex justify-between items-center">
              <h2 className="text-xl font-bold text-gray-900">All Census Records</h2>
              <div className="flex gap-2">
                <a 
                  href={adminApi.getExportUrl('csv')}
                  className="bg-blue-600 text-white px-4 py-2 rounded-lg text-sm font-bold flex items-center gap-2"
                >
                  <Plus className="w-4 h-4" /> Export CSV
                </a>
              </div>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full text-left">
                <thead className="bg-gray-50 text-gray-500 text-xs uppercase font-bold tracking-wider">
                  <tr>
                    <th className="px-6 py-4">ID</th>
                    <th className="px-6 py-4">Village/Area</th>
                    <th className="px-6 py-4">Enumerator</th>
                    <th className="px-6 py-4">Size</th>
                    <th className="px-6 py-4">Status</th>
                    <th className="px-6 py-4 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-50">
                  {allHouseholds.map((h) => (
                    <tr key={h._id} className="hover:bg-gray-50 transition-colors">
                      <td className="px-6 py-4">
                        <span className="font-mono text-xs font-bold text-gray-900">{h.householdId}</span>
                      </td>
                      <td className="px-6 py-4 text-sm text-gray-600">{h.villageArea}</td>
                      <td className="px-6 py-4">
                        <div className="text-sm font-semibold text-gray-900">{h.createdBy?.fullName}</div>
                        <div className="text-[10px] text-gray-400 font-bold uppercase">{h.createdBy?.employeeId}</div>
                      </td>
                      <td className="px-6 py-4 text-sm text-gray-900 font-bold">{h.familySize}</td>
                      <td className="px-6 py-4">
                        <span className={`px-2 py-1 rounded-full text-[10px] font-bold uppercase ${
                          h.status === "synced" ? "bg-green-100 text-green-600" : "bg-amber-100 text-amber-600"
                        }`}>
                          {h.status}
                        </span>
                      </td>
                      <td className="px-6 py-4 text-right">
                        <button 
                          onClick={() => deleteHousehold(h._id)}
                          className="text-gray-400 hover:text-red-600 transition-colors"
                        >
                          <Trash2 className="w-5 h-5" />
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {activeTab === "enumerators" && (
          <div className="bg-white rounded-xl shadow-sm border border-gray-100 overflow-hidden">
            <div className="p-6 border-b border-gray-50 flex justify-between items-center">
              <h2 className="text-xl font-bold text-gray-900">Field Personnel</h2>
              <button className="bg-blue-600 text-white px-4 py-2 rounded-lg text-sm font-bold flex items-center gap-2 hover:bg-blue-700 transition-all">
                <Plus className="w-4 h-4" /> Add New Enumerator
              </button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full text-left">
                <thead className="bg-gray-50 text-gray-500 text-xs uppercase font-bold tracking-wider">
                  <tr>
                    <th className="px-6 py-4">Enumerator</th>
                    <th className="px-6 py-4">Assigned Area</th>
                    <th className="px-6 py-4">Status</th>
                    <th className="px-6 py-4">Efficiency</th>
                    <th className="px-6 py-4 text-right">Manage</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-50">
                  {enumerators.map((e) => (
                    <tr key={e.id} className="hover:bg-gray-50 transition-colors">
                      <td className="px-6 py-4">
                        <div className="font-bold text-gray-900">{e.fullName}</div>
                        <div className="text-[10px] text-gray-400 font-bold uppercase">{e.employeeId}</div>
                      </td>
                      <td className="px-6 py-4 text-sm text-gray-600 font-medium">{e.assignedDistrict}</td>
                      <td className="px-6 py-4">
                        <StatusBadge date={e.lastActive} />
                      </td>
                      <td className="px-6 py-4">
                        <div className="flex items-center gap-3">
                          <div className="flex-1 w-24 h-2 bg-gray-100 rounded-full overflow-hidden">
                            <div 
                              className="h-full bg-blue-500 rounded-full" 
                              style={{ width: `${e.performance.rate}%` }}
                            />
                          </div>
                          <span className="text-xs font-black text-gray-700">{e.performance.rate}%</span>
                        </div>
                      </td>
                      <td className="px-6 py-4 text-right">
                        <button className="text-blue-600 hover:bg-blue-50 p-2 rounded-lg transition-all">
                          <ChevronRight className="w-5 h-5" />
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}

function SidebarLink({ icon, label, active, onClick }: any) {
  return (
    <button 
      onClick={onClick}
      className={`w-full flex items-center gap-3 p-3 rounded-xl transition-all font-semibold ${
        active 
          ? "bg-blue-50 text-blue-600" 
          : "text-gray-500 hover:bg-gray-50 hover:text-gray-900"
      }`}
    >
      {icon}
      <span>{label}</span>
      {active && <div className="ml-auto w-1.5 h-1.5 bg-blue-600 rounded-full" />}
    </button>
  );
}

function StatCard({ icon, title, value, color }: any) {
  const colorMap: any = {
    blue: "bg-blue-50 border-blue-100 text-blue-600",
    purple: "bg-purple-50 border-purple-100 text-purple-600",
    amber: "bg-amber-50 border-amber-100 text-amber-600",
    green: "bg-green-50 border-green-100 text-green-600",
  };

  return (
    <div className="bg-white p-6 rounded-2xl shadow-sm border border-gray-100 flex items-center gap-4 transition-all hover:shadow-md cursor-default">
      <div className={`p-4 rounded-xl ${colorMap[color].split(' ')[0]}`}>
        {icon}
      </div>
      <div>
        <p className="text-xs text-gray-400 font-black uppercase tracking-widest mb-1">{title}</p>
        <p className="text-2xl font-black text-gray-900">{value}</p>
      </div>
    </div>
  );
}

function StatusBadge({ date }: { date: string }) {
  const isOnline = new Date(date).getTime() > Date.now() - 5 * 60 * 1000;
  
  return (
    <div className={`inline-flex items-center gap-2 px-2 py-1 rounded-full ${isOnline ? "bg-green-50 text-green-600" : "bg-gray-50 text-gray-400"}`}>
      <div className={`w-1.5 h-1.5 rounded-full ${isOnline ? "bg-green-500 animate-pulse" : "bg-gray-300"}`} />
      <span className="text-[10px] font-black uppercase tracking-tighter">
        {isOnline ? "Active" : "Offline"}
      </span>
    </div>
  );
}

