import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { UserRole } from '../../models/UserModel';
import { Heart, Shield, Clock, AlertCircle } from 'lucide-react';
import './Auth.css';

export const SignupScreen: React.FC = () => {
  const [email, setEmail]       = useState('');
  const [password, setPassword] = useState('');
  const [name, setName]         = useState('');
  const [role, setRole]         = useState<UserRole>(UserRole.patient);

  const { signUp, errorMessage, isLoading } = useAuth();
  const navigate = useNavigate();

  const handleSignup = async (e: React.FormEvent) => {
    e.preventDefault();
    const ok = await signUp(email, password, name, role);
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
            Join thousands in better healthcare
          </h1>
          <p className="auth-panel-desc">
            Create your free account and get instant access to AI-powered triage, appointment booking, and your secure health record.
          </p>

          <div className="auth-features">
            <div className="auth-feature">
              <div className="auth-feature-icon"><Heart size={20} /></div>
              <div className="auth-feature-text">
                <h4>Patient-Centered Care</h4>
                <p>Manage your health journey in one place.</p>
              </div>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon"><Shield size={20} /></div>
              <div className="auth-feature-text">
                <h4>Secure & Private</h4>
                <p>HIPAA-compliant data protection, always.</p>
              </div>
            </div>
            <div className="auth-feature">
              <div className="auth-feature-icon"><Clock size={20} /></div>
              <div className="auth-feature-text">
                <h4>24/7 Access</h4>
                <p>Connect with healthcare anytime, anywhere.</p>
              </div>
            </div>
          </div>
        </div>

        <p className="auth-panel-footer">© 2026 MedSync. HIPAA Compliant.</p>
      </aside>

      {/* ── Right form area ───────────── */}
      <div className="auth-form-area">
        <div className="auth-form-box fade-in">
          <div className="auth-form-logo">Med<span style={{ color: 'var(--teal-600)' }}>Sync</span></div>

          <h2 className="auth-form-heading">Create your account</h2>
          <p className="auth-form-subheading">Free to join — get started in seconds</p>

          {errorMessage && (
            <div className="alert alert-danger" style={{ marginBottom: 'var(--s5)' }}>
              <AlertCircle size={16} />
              <span>{errorMessage}</span>
            </div>
          )}

          <form onSubmit={handleSignup} className="auth-form">
            <div className="form-group">
              <label className="form-label" htmlFor="name">Full Name</label>
              <input
                id="name"
                type="text"
                className="form-input"
                value={name}
                onChange={e => setName(e.target.value)}
                required
                placeholder="John Doe"
                autoComplete="name"
              />
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="email">Email Address</label>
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
                placeholder="Create a secure password"
                autoComplete="new-password"
              />
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="role">I am a</label>
              <select
                id="role"
                className="form-input form-select"
                value={role}
                onChange={e => setRole(e.target.value as UserRole)}
              >
                <option value={UserRole.patient}>Patient</option>
                <option value={UserRole.doctor}>Doctor</option>
                <option value={UserRole.hospital}>Hospital Administrator</option>
              </select>
            </div>

            <button
              type="submit"
              disabled={isLoading}
              className="btn btn-primary btn-full btn-lg"
            >
              {isLoading
                ? <><span className="spinner" style={{ borderTopColor: 'white', borderColor: 'rgba(255,255,255,.3)' }} /> Creating account…</>
                : 'Create Account'}
            </button>
          </form>

          <p className="auth-footer-text">
            Already have an account?{' '}
            <span className="auth-link" onClick={() => navigate('/login')}>
              Sign in
            </span>
          </p>
        </div>
      </div>
    </div>
  );
};
