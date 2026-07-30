import React from 'react';
import { TriageChatScreen } from './TriageChatScreen';

// AIChatScreen is structurally identical to TriageChatScreen in this demo, 
// just used for general Q&A instead of symptom collection.
export const AIChatScreen: React.FC = () => {
  return (
    <div style={{height: '100%'}}>
      <TriageChatScreen />
    </div>
  );
};
