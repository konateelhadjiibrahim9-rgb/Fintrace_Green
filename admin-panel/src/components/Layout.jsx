import { useState, useEffect } from 'react';
import { Outlet, NavLink, useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import {
  LayoutDashboard, Users, CreditCard, ArrowLeftRight,
  ShieldCheck, ScrollText, Settings, LogOut, Menu, X, ChevronDown,
  Activity, BarChart3, Building2
} from 'lucide-react';

const navItems = [
  { to: '/', icon: LayoutDashboard, label: 'Tableau de bord' },
  { to: '/users', icon: Users, label: 'Utilisateurs' },
  { to: '/businesses', icon: Building2, label: 'Entreprises' },
  { to: '/subscriptions', icon: CreditCard, label: 'Abonnements' },
  { to: '/transactions', icon: ArrowLeftRight, label: 'Transactions' },
  { to: '/admins', icon: ShieldCheck, label: 'Administrateurs' },
  { to: '/audit-log', icon: ScrollText, label: 'Journal d\'audit' },
  { to: '/diagnostic', icon: Activity, label: 'Diagnostic' },
  { to: '/analytics', icon: BarChart3, label: 'Analytics' },
  { to: '/settings', icon: Settings, label: 'Paramètres' },
];

export default function Layout() {
  const { admin, logout } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [profileOpen, setProfileOpen] = useState(false);

  // Close mobile menu on route change
  useEffect(() => {
    setMobileMenuOpen(false);
  }, [location.pathname]);

  // Close mobile menu on escape key
  useEffect(() => {
    const handleEscape = (e) => {
      if (e.key === 'Escape') setMobileMenuOpen(false);
    };
    window.addEventListener('keydown', handleEscape);
    return () => window.removeEventListener('keydown', handleEscape);
  }, []);

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const SidebarContent = () => (
    <>
      {/* Logo */}
      <div className="h-16 flex items-center px-4 border-b border-dark-700">
        <div className="flex items-center gap-3">
          <div className="w-9 h-9 rounded-lg bg-gradient-to-br from-primary-400 to-primary-600 flex items-center justify-center font-bold text-dark-900 text-lg shrink-0">F</div>
          {(sidebarOpen || mobileMenuOpen) && (
            <span className="font-bold text-lg whitespace-nowrap">
              FinTrace <span className="text-primary-400 text-xs font-normal">Admin</span>
            </span>
          )}
        </div>
      </div>

      {/* Navigation */}
      <nav className="flex-1 py-4 px-3 space-y-1 overflow-y-auto">
        {navItems.map(({ to, icon: Icon, label }) => (
          <NavLink
            key={to}
            to={to}
            end={to === '/'}
            onClick={() => setMobileMenuOpen(false)}
            className={({ isActive }) =>
              `flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm font-medium transition-colors ${
                isActive
                  ? 'bg-primary-500/10 text-primary-400'
                  : 'text-dark-300 hover:bg-dark-800 hover:text-dark-100'
              }`
            }
          >
            <Icon size={20} className="shrink-0" />
            {(sidebarOpen || mobileMenuOpen) && <span className="whitespace-nowrap">{label}</span>}
          </NavLink>
        ))}
      </nav>

      {/* Toggle - Desktop only */}
      <button
        onClick={() => setSidebarOpen(!sidebarOpen)}
        className="hidden lg:flex p-3 border-t border-dark-700 text-dark-400 hover:text-dark-100 transition-colors items-center justify-center"
      >
        {sidebarOpen ? <X size={20} /> : <Menu size={20} />}
      </button>
    </>
  );

  return (
    <div className="flex h-screen overflow-hidden">
      {/* Desktop Sidebar */}
      <aside className={`hidden lg:flex ${sidebarOpen ? 'w-64' : 'w-20'} bg-dark-900 border-r border-dark-700 flex-col transition-all duration-300 shrink-0`}>
        <SidebarContent />
      </aside>

      {/* Mobile Sidebar Overlay */}
      {mobileMenuOpen && (
        <>
          {/* Backdrop */}
          <div 
            className="fixed inset-0 bg-black/50 z-40 lg:hidden"
            onClick={() => setMobileMenuOpen(false)}
          />
          {/* Mobile Drawer */}
          <aside className="fixed left-0 top-0 h-full w-64 bg-dark-900 border-r border-dark-700 flex flex-col z-50 lg:hidden">
            <div className="flex items-center justify-between p-4 border-b border-dark-700">
              <span className="font-bold text-lg">Menu</span>
              <button 
                onClick={() => setMobileMenuOpen(false)}
                className="p-2 hover:bg-dark-800 rounded-lg"
              >
                <X size={20} />
              </button>
            </div>
            <div className="flex-1 flex flex-col">
              <SidebarContent />
            </div>
          </aside>
        </>
      )}

      {/* Main Content */}
      <div className="flex-1 flex flex-col overflow-hidden min-w-0">
        {/* Top Bar */}
        <header className="h-16 bg-dark-900 border-b border-dark-700 flex items-center justify-between px-4 sm:px-6 shrink-0">
          <div className="flex items-center gap-4">
            {/* Mobile Menu Button */}
            <button
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-2 hover:bg-dark-800 rounded-lg text-dark-400 hover:text-dark-100"
            >
              <Menu size={24} />
            </button>
            <h2 className="text-lg font-semibold text-dark-100 truncate">Administration</h2>
          </div>

          {/* Profile Dropdown */}
          <div className="relative">
            <button
              onClick={() => setProfileOpen(!profileOpen)}
              className="flex items-center gap-2 sm:gap-3 hover:bg-dark-800 rounded-lg px-2 sm:px-3 py-2 transition-colors"
            >
              <div className="w-8 h-8 rounded-full bg-gradient-to-br from-primary-400 to-primary-600 flex items-center justify-center text-dark-900 font-bold text-sm shrink-0">
                {admin?.fullName?.charAt(0) || 'A'}
              </div>
              <div className="text-left hidden sm:block">
                <p className="text-sm font-medium text-dark-100 truncate max-w-[120px]">{admin?.fullName || 'Admin'}</p>
                <p className="text-xs text-dark-400">{admin?.role || 'admin'}</p>
              </div>
              <ChevronDown size={16} className="text-dark-400 shrink-0" />
            </button>

            {profileOpen && (
              <div className="absolute right-0 top-full mt-2 w-48 bg-dark-800 border border-dark-600 rounded-lg shadow-xl z-50 py-1">
                <div className="px-4 py-2 border-b border-dark-600">
                  <p className="text-sm font-medium">{admin?.fullName}</p>
                  <p className="text-xs text-dark-400">{admin?.email}</p>
                </div>
                <NavLink to="/settings" onClick={() => setProfileOpen(false)} className="flex items-center gap-2 px-4 py-2 text-sm text-dark-300 hover:bg-dark-700 hover:text-dark-100">
                  <Settings size={16} /> Paramètres
                </NavLink>
                <button onClick={handleLogout} className="w-full flex items-center gap-2 px-4 py-2 text-sm text-red-400 hover:bg-dark-700">
                  <LogOut size={16} /> Déconnexion
                </button>
              </div>
            )}
          </div>
        </header>

        {/* Page Content */}
        <main className="flex-1 overflow-y-auto p-4 sm:p-6 bg-dark-950">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
