import React from 'react';
import { Outlet, useNavigate, useLocation } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { UserRole } from '../../models/UserModel';
import {
  User, MessageSquare, Calendar, Activity, LogOut, Users, ShieldCheck,
  LayoutDashboard, Bell, Menu, X, HeartPulse, Stethoscope, Building2,
  ArrowUpRight
} from 'lucide-react';
import './MainShell.css';

export const MainShell: React.FC = () => {
  const { currentUser, signOut } = useAuth();
  const navigate  = useNavigate();
  const location  = useLocation();
  const [menuOpen, setMenuOpen] = React.useState(false);

  const handleSignOut = async () => {
    await signOut();
    navigate('/login');
  };

  const navItems = () => {
    const role = currentUser?.role || UserRole.patient;
    const common = [
      { label: 'Profile', path: '/profile',  icon: <User size={18} /> },
      { label: 'Chat',    path: '/chat',     icon: <MessageSquare size={18} /> },
    ];

    if (role === UserRole.patient) {
      return [
        { label: 'Dashboard', path: '/dashboard', icon: <LayoutDashboard size={18} /> },
        { label: 'Triage AI', path: '/triage',    icon: <Activity size={18} /> },
        { label: 'Doctors',   path: '/doctors',   icon: <Users size={18} /> },
        ...common,
      ];
    } else if (role === UserRole.doctor) {
      return [
        { label: 'Dashboard', path: '/dashboard', icon: <LayoutDashboard size={18} /> },
        { label: 'Schedule',  path: '/schedule',  icon: <Calendar size={18} /> },
        { label: 'Patients',  path: '/patients',  icon: <Users size={18} /> },
        ...common,
      ];
    } else {
      return [
        { label: 'Dashboard', path: '/dashboard', icon: <LayoutDashboard size={18} /> },
        { label: 'Resources', path: '/resources', icon: <ShieldCheck size={18} /> },
        { label: 'Slots',     path: '/slots',     icon: <Calendar size={18} /> },
        ...common,
      ];
    }
  };

  const isActive = (path: string) =>
    location.pathname === path || location.pathname.startsWith(path + '/');

  const roleWorkspace = () => {
    if (currentUser?.role === UserRole.doctor) {
      return { icon: <Stethoscope size={18} />, label: 'Clinical queue', detail: 'Review the latest patient requests.', action: 'Open schedule', path: '/schedule' };
    }
    if (currentUser?.role === UserRole.hospital) {
      return { icon: <Building2 size={18} />, label: 'Operations status', detail: 'Keep beds, specialists, and slots current.', action: 'Manage resources', path: '/resources' };
    }
    return { icon: <HeartPulse size={18} />, label: 'Health support', detail: 'Start a guided check-in when something changes.', action: 'Open Triage AI', path: '/triage' };
  };

  const workspace = roleWorkspace();

  return (
    <div className="shell">
      <aside className={`sidebar ${menuOpen ? 'open' : ''}`}>
        {/* Logo */}
        <div className="sidebar-logo">
          <button className="mobile-close" onClick={() => setMenuOpen(false)} aria-label="Close navigation"><X size={20} /></button>
          <span className="sidebar-logo-text">
            Med<span>Sync</span>
          </span>
          <span className="sidebar-role-pill">{currentUser?.role}</span>
        </div>

        {/* Nav */}
        <nav className="sidebar-nav">
          {navItems().map(item => (
            <div
              key={item.path}
              className={`nav-item ${isActive(item.path) ? 'active' : ''}`}
              onClick={() => { navigate(item.path); setMenuOpen(false); }}
              role="button"
              tabIndex={0}
              onKeyDown={e => e.key === 'Enter' && navigate(item.path)}
            >
              <span className="nav-item-icon">{item.icon}</span>
              <span className="nav-item-label">{item.label}</span>
            </div>
          ))}
        </nav>

        <section className="sidebar-workspace">
          <div className="sidebar-workspace-icon">{workspace.icon}</div>
          <span className="sidebar-workspace-label">{workspace.label}</span>
          <p>{workspace.detail}</p>
          <button onClick={() => navigate(workspace.path)}>
            {workspace.action}<ArrowUpRight size={14} />
          </button>
        </section>

        {/* Footer */}
        <div className="sidebar-footer">
          <div className="sidebar-user">
            <div className="sidebar-avatar">
              {currentUser?.name.charAt(0).toUpperCase()}
            </div>
            <div className="sidebar-user-info">
              <span className="sidebar-user-name">{currentUser?.name}</span>
              <span className="sidebar-user-email">{currentUser?.email}</span>
            </div>
          </div>
          <button className="signout-btn" onClick={handleSignOut}>
            <LogOut size={16} />
            Sign Out
          </button>
        </div>
      </aside>
      {menuOpen && <button className="shell-backdrop" onClick={() => setMenuOpen(false)} aria-label="Close navigation" />}

      <main className="content-area">
        <header className="workspace-bar">
          <button className="mobile-menu" onClick={() => setMenuOpen(true)} aria-label="Open navigation"><Menu size={21} /></button>
          <div className="workspace-context">
            <span className="workspace-kicker">MedSync workspace</span>
            <span className="workspace-title">{currentUser?.role ?? 'Patient'} portal</span>
          </div>
          <div className="workspace-actions">
            <button className="notification-button" aria-label="Notifications"><Bell size={19} /><span /></button>
            <div className="workspace-avatar">{currentUser?.name?.charAt(0).toUpperCase()}</div>
          </div>
        </header>
        <div className="content-inner">
          <Outlet />
        </div>
      </main>
    </div>
  );
};
