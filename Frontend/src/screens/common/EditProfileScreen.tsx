import React, { useState } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { useNavigate } from 'react-router-dom';
import { authService } from '../../services/authService';
import { User, Phone } from 'lucide-react';
import './Profile.css';

export const EditProfileScreen: React.FC = () => {
  const { currentUser } = useAuth();
  const navigate = useNavigate();
  const [name,  setName]  = useState(currentUser?.name  || '');
  const [phone, setPhone] = useState(currentUser?.phone || '');
  const [isSaving, setIsSaving] = useState(false);

  if (!currentUser) return null;

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsSaving(true);
    try {
      await authService.updateUserData({ ...currentUser, name, phone });
      navigate('/profile');
    } catch (err) {
      console.error(err);
    } finally {
      setIsSaving(false);
    }
  };

  return (
    <div className="edit-profile-page fade-in">
      <div className="profile-page-header">
        <h1 className="profile-page-title">Edit Profile</h1>
      </div>

      <form onSubmit={handleSave}>
        <div className="edit-form-card">
          <div className="edit-form-header">
            <h3>Personal Information</h3>
          </div>
          <div className="edit-form-body">
            <div className="form-group">
              <label className="form-label" htmlFor="name">
                Full Name
              </label>
              <input
                id="name"
                type="text"
                className="form-input"
                value={name}
                onChange={e => setName(e.target.value)}
                required
                placeholder="Your full name"
              />
            </div>

            <div className="form-group">
              <label className="form-label" htmlFor="phone">
                Phone Number
              </label>
              <input
                id="phone"
                type="tel"
                className="form-input"
                value={phone}
                onChange={e => setPhone(e.target.value)}
                placeholder="+1 (555) 000-0000"
              />
            </div>
          </div>
          <div className="edit-form-footer">
            <button
              type="button"
              className="btn btn-secondary"
              onClick={() => navigate('/profile')}
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isSaving}
              className="btn btn-primary"
            >
              {isSaving
                ? <><span className="spinner" style={{ borderTopColor:'white', borderColor:'rgba(255,255,255,.3)', width:16, height:16 }} /> Saving…</>
                : 'Save Changes'}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
};
