import React from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useNavigate } from 'react-router-dom';
import { Mail, Phone, MapPin, Briefcase, Activity, Edit2 } from 'lucide-react';
import './Profile.css';

export const ProfileScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();

  if (!currentUser) return null;

  return (
    <div className="profile-page fade-in">
      {/* Header */}
      <div className="profile-page-header">
        <h1 className="profile-page-title">My Profile</h1>
        <button className="btn btn-secondary btn-sm" onClick={() => navigate('/profile/edit')}>
          <Edit2 size={15} /> Edit Profile
        </button>
      </div>

      {/* Hero */}
      <div className="profile-hero">
        <div className="profile-avatar-wrap">
          <div className="profile-avatar-circle">
            {currentUser.name.charAt(0).toUpperCase()}
          </div>
        </div>
        <div className="profile-hero-info">
          <h2 className="profile-hero-name">{currentUser.name}</h2>
          <span className="profile-hero-role">{currentUser.role}</span>
          <p className="profile-hero-email">{currentUser.email}</p>
        </div>
      </div>

      <div className="profile-details-grid">
        {/* Contact Info */}
        <div className="profile-section">
          <div className="profile-section-header">
            <Mail size={17} />
            <span className="profile-section-title">Contact Information</span>
          </div>
          <div className="profile-section-body">
            <div className="profile-field">
              <div className="profile-field-left">
                <Mail size={16} />
                <span className="profile-field-label">Email</span>
              </div>
              <span className="profile-field-value">{currentUser.email}</span>
            </div>

            <div className="profile-field">
              <div className="profile-field-left">
                <Phone size={16} />
                <span className="profile-field-label">Phone</span>
              </div>
              <span className={`profile-field-value ${!currentUser.phone ? 'muted' : ''}`}>
                {currentUser.phone || 'Not provided'}
              </span>
            </div>

            <div className="profile-field">
              <div className="profile-field-left">
                <MapPin size={16} />
                <span className="profile-field-label">Location</span>
              </div>
              <span className={`profile-field-value ${!currentUser.address?.city ? 'muted' : ''}`}>
                {currentUser.address?.city || 'Not provided'}
              </span>
            </div>
          </div>
        </div>

        {/* Role-specific Info */}
        {currentUser.role === 'patient' && (
          <div className="profile-section">
          <div className="profile-section-header">
            <Activity size={17} />
            <span className="profile-section-title">Health Information</span>
          </div>
          <div className="profile-section-body">
            <div className="profile-field">
              <div className="profile-field-left">
                <Activity size={16} />
                <span className="profile-field-label">Date of Birth</span>
              </div>
              <span className={`profile-field-value ${!currentUser.dob ? 'muted' : ''}`}>
                {currentUser.dob || 'Not provided'}
              </span>
            </div>
          </div>
          </div>
        )}

        {currentUser.role === 'doctor' && (
          <div className="profile-section">
          <div className="profile-section-header">
            <Briefcase size={17} />
            <span className="profile-section-title">Professional Information</span>
          </div>
          <div className="profile-section-body">
            <div className="profile-field">
              <div className="profile-field-left">
                <Briefcase size={16} />
                <span className="profile-field-label">Specialization</span>
              </div>
              <span className={`profile-field-value ${!currentUser.specialization ? 'muted' : ''}`}>
                {currentUser.specialization || 'Not provided'}
              </span>
            </div>
          </div>
          </div>
        )}
      </div>
    </div>
  );
};
