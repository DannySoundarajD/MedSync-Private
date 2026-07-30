import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { Heart, Shield, Users, AlertCircle } from 'lucide-react';
import './Auth.css';

export const LoginScreen: React.FC = () => {
  const [email, setEmail]       = useState('');
  const [password, setPassword] = useState('');
  const { signIn, errorMessage, isLoading } = useAuth();
  const navigate = useNavigate();

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    const ok = await signIn(email, password);
    if (ok) navigate('/dashboard');
  };

  return (
    <div className="auth-root">
      {/* ── Left brand panel ─────────── */}
      <aside className="auth-panel">
        <div className="auth-panel-logo">
          Med<span>Sync</span>
        </div>

        <div className="auth-panel-body">
          <h1 className="auth-panel-tagline">
            Healthcare that&nbsp;works&nbsp;for&nbsp;you
          </h1>
          <p className="auth-panel-desc">
            One secure platform for patients, doctors, and hospitals — appointments, records, and AI-powered triage in one place.
          </p>

          <div className="auth-features">
            <div className="auth-feature">
              <div className="auth-feature-icon"><Heart size={20} /></div>
              <div className="auth-feature-text">
                <h4>Patient-First Care</h4>
                <p>Access records, book appointments, connect with providers.</p>
              </div>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon"><Shield size={20} /></div>
              <div className="auth-feature-text">
                <h4>HIPAA-Compliant Security</h4>
                <p>Bank-level encryption and audit logging built in.</p>
              </div>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon"><Users size={20} /></div>
              <div className="auth-feature-text">
                <h4>Connected Care Team</h4>
                <p>Doctors, specialists, and hospitals on one network.</p>
              </div>
            </div>
          </div>
        </div>

        <p className="auth-panel-footer">© 2026 MedSync. All rights reserved.</p>
      </aside>

      {/* ── Right form area ───────────── */}
      <div className="auth-form-area">
        <div className="auth-form-box fade-in">
          <div className="auth-form-logo">Med<span style={{ color: 'var(--teal-600)' }}>Sync</span></div>

          <h2 className="auth-form-heading">Welcome back</h2>
          <p className="auth-form-subheading">Sign in to your account to continue</p>

          {errorMessage && (
            <div className="alert alert-danger" style={{ marginBottom: 'var(--s5)' }}>
              <AlertCircle size={16} />
              <span>{errorMessage}</span>
            </div>
          )}

          <form onSubmit={handleLogin} className="auth-form">
            <div className="form-group">
              <label className="form-label" htmlFor="email">Email address</label>
              <input
                id="email"
                type="email"
                className="form-input"
                value={email}
                onChange={e => setEmail(e.target.value)}
                required
                placeholder="you@example.com"
                autoComplete="email"
              />
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="password">Password</label>
              <input
                id="password"
                type="password"
                className="form-input"
                value={password}
                onChange={e => setPassword(e.target.value)}
                required
                placeholder="Enter your password"
                autoComplete="current-password"
              />
            </div>

            <button
              type="submit"
              disabled={isLoading}
              className="btn btn-primary btn-full btn-lg"
            >
              {isLoading
                ? <><span className="spinner" style={{ borderTopColor: 'white', borderColor: 'rgba(255,255,255,.3)' }} /> Signing in…</>
                : 'Sign in'}
            </button>
          </form>

          <p className="auth-footer-text">
            Don't have an account?{' '}
            <span className="auth-link" onClick={() => navigate('/signup')}>
              Create one now
            </span>
          </p>
        </div>
      </div>
    </div>
  );
};
