import React, { useState, useRef, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useHealth } from '../../contexts/HealthContext';
import { healthService } from '../../services/healthService';
import { aiService } from '../../services/aiService';
import { geminiService } from '../../services/geminiService';
import { chatService } from '../../services/chatService';
import { Send, Bot, User, AlertTriangle, Activity } from 'lucide-react';
import './Patient.css';

interface Message { text: string; sender: 'ai' | 'user'; }

export const TriageChatScreen: React.FC = () => {
  const { currentUser }          = useAuth();
  const { loadPatientData }      = useHealth();
  const navigate                 = useNavigate();
  const messagesEndRef           = useRef<HTMLDivElement>(null);

  const [messages, setMessages]     = useState<Message[]>([
    { text: 'Hello! I am the MedSync AI triage assistant. Please describe your symptoms in detail — include how long you have had them and their severity.', sender: 'ai' }
  ]);
  const [input, setInput]           = useState('');
  const [isProcessing, setIsProcessing] = useState(false);
  const [turnCount, setTurnCount]   = useState(0);

  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages]);

  const handleSend = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!input.trim() || !currentUser) return;

    const text = input.trim();
    setInput('');
    setMessages(prev => [...prev, { text, sender: 'user' }]);
    setIsProcessing(true);
    setTurnCount(prev => prev + 1);

    try {
      await chatService.saveAIMessage(currentUser.uid, currentUser.uid, currentUser.name, text);

      if (turnCount >= 2) {
        const analysis = await geminiService.analyzeSymptoms(text, 30, currentUser.conditions?.join(', ') || '');
        await healthService.registerPatient(currentUser.name, 30, text, currentUser.conditions?.join(', ') || '', analysis);
        await loadPatientData();

        const final = `Analysis complete. Priority: ${analysis.priority.toUpperCase()}. ${analysis.meaning} I've updated your medical profile. Redirecting you to specialists…`;
        setMessages(prev => [...prev, { text: final, sender: 'ai' }]);
        await chatService.saveAIMessage(currentUser.uid, 'ai', 'MedSync AI', final);
        setTimeout(() => navigate('/doctors'), 3000);
      } else {
        const reply = await aiService.getAIResponse(text, 'You are a medical triage assistant. Ask one focused follow-up question.');
        setMessages(prev => [...prev, { text: reply, sender: 'ai' }]);
        await chatService.saveAIMessage(currentUser.uid, 'ai', 'MedSync AI', reply);
      }
    } catch {
      setMessages(prev => [...prev, { text: 'Sorry, I encountered an error. Please try again.', sender: 'ai' }]);
    } finally {
      setIsProcessing(false);
    }
  };

  return (
    <div className="triage-shell fade-in">
      {/* Top bar */}
      <div className="triage-topbar">
        <div className="triage-topbar-icon">
          <Activity size={20} />
        </div>
        <div>
          <h2 className="triage-topbar-title">AI Triage Assistant</h2>
          <p className="triage-topbar-sub">Powered by MedSync AI · Not a substitute for emergency care</p>
        </div>
      </div>

      {/* Messages */}
      <div className="triage-messages">
        {/* Disclaimer */}
        <div className="triage-disclaimer">
          <AlertTriangle size={15} />
          <span>This is an AI assistant, not a human doctor. For emergencies, call 911 immediately.</span>
        </div>

        {messages.map((msg, i) => (
          <div key={i} className={`triage-msg ${msg.sender}`}>
            <div className="triage-msg-avatar">
              {msg.sender === 'ai' ? <Bot size={16} /> : <User size={16} />}
            </div>
            <div className="triage-msg-bubble">
              {msg.text}
            </div>
          </div>
        ))}

        {isProcessing && (
          <div className="triage-msg ai">
            <div className="triage-msg-avatar"><Bot size={16} /></div>
            <div className="triage-msg-bubble triage-typing">
              <span /><span /><span />
            </div>
          </div>
        )}
        <div ref={messagesEndRef} />
      </div>

      {/* Input */}
      <form onSubmit={handleSend} className="triage-input-bar">
        <input
          type="text"
          className="triage-input"
          value={input}
          onChange={e => setInput(e.target.value)}
          placeholder="Describe your symptoms in detail…"
          disabled={isProcessing}
          autoComplete="off"
        />
        <button
          type="submit"
          disabled={isProcessing || !input.trim()}
          className="triage-send-btn"
          aria-label="Send"
        >
          <Send size={18} />
        </button>
      </form>
    </div>
  );
};
