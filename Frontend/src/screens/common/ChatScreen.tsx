import React, { useState, useEffect, useRef } from 'react';
import { useAuth } from '../../contexts/AuthContext';
import { chatService, ChatMessage } from '../../services/chatService';
import { Send, MessageSquare, Users } from 'lucide-react';
import './Profile.css';

export const ChatScreen: React.FC = () => {
  const { currentUser }                     = useAuth();
  const [chats, setChats]                   = useState<any[]>([]);
  const [activeChatId, setActiveChatId]     = useState<string | null>(null);
  const [messages, setMessages]             = useState<ChatMessage[]>([]);
  const [input, setInput]                   = useState('');
  const messagesEndRef                      = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!currentUser?.uid) return;
    const unsub = chatService.getMyChats(currentUser.uid, setChats);
    return () => unsub();
  }, [currentUser]);

  useEffect(() => {
    if (!currentUser?.uid || !activeChatId) return;
    const unsub = chatService.getMessages(currentUser.uid, activeChatId, setMessages);
    return () => unsub();
  }, [currentUser, activeChatId]);

  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages]);

  const handleSend = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!input.trim() || !currentUser || !activeChatId) return;
    await chatService.sendMessage(currentUser.uid, activeChatId, currentUser.name, input);
    setInput('');
  };

  if (!currentUser) return null;

  return (
    <div className="chat-shell fade-in">
      {/* Sidebar */}
      <div className="chat-sidebar">
        <div className="chat-sidebar-header">
          <Users size={16} />
          <span>Conversations</span>
        </div>
        <div className="chat-sidebar-list">
          {chats.length === 0 ? (
            <div className="chat-sidebar-empty">
              <MessageSquare size={24} />
              <p>No active chats yet.</p>
            </div>
          ) : chats.map(chat => {
            const otherId = chat.participants?.find((p: string) => p !== currentUser.uid);
            const isActive = activeChatId === otherId;
            return (
              <div
                key={chat.id}
                className={`chat-thread ${isActive ? 'active' : ''}`}
                onClick={() => setActiveChatId(otherId)}
              >
                <div className="chat-thread-avatar">
                  {(chat.participantNames?.[otherId] || 'U').charAt(0).toUpperCase()}
                </div>
                <div className="chat-thread-info">
                  <span className="chat-thread-name">
                    {chat.participantNames?.[otherId] || `User ${otherId?.substring(0, 6)}`}
                  </span>
                  <span className="chat-thread-last">{chat.lastMessage || 'No messages yet'}</span>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Main area */}
      <div className="chat-main">
        {!activeChatId ? (
          <div className="chat-empty-state">
            <div className="chat-empty-icon"><MessageSquare size={32} /></div>
            <h3>Select a conversation</h3>
            <p>Choose a chat from the left to start messaging</p>
          </div>
        ) : (
          <>
            {/* Messages */}
            <div className="chat-messages-area">
              {messages.map(msg => {
                const isMe = msg.senderId === currentUser.uid;
                const time = msg.timestamp?.toLocaleTimeString?.([], { hour: '2-digit', minute: '2-digit' }) ?? '';
                return (
                  <div key={msg.id} className={`chat-msg-row ${isMe ? 'sent' : 'recv'}`}>
                    {!isMe && (
                      <div className="chat-msg-avatar">
                        {msg.senderName?.charAt(0) || 'U'}
                      </div>
                    )}
                    <div className="chat-msg-col">
                      {!isMe && <span className="chat-msg-name">{msg.senderName}</span>}
                      <div className="chat-msg-bubble">{msg.text}</div>
                      <span className="chat-msg-time">{time}</span>
                    </div>
                  </div>
                );
              })}
              <div ref={messagesEndRef} />
            </div>

            {/* Input */}
            <form onSubmit={handleSend} className="chat-input-row">
              <input
                type="text"
                className="chat-input-field"
                value={input}
                onChange={e => setInput(e.target.value)}
                placeholder="Type a message…"
                autoComplete="off"
              />
              <button type="submit" disabled={!input.trim()} className="chat-send-btn" aria-label="Send">
                <Send size={18} />
              </button>
            </form>
          </>
        )}
      </div>
    </div>
  );
};
