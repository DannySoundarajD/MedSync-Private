import { 
  collection, 
  doc, 
  addDoc, 
  setDoc, 
  query, 
  where, 
  orderBy,
  onSnapshot,
  serverTimestamp,
  Timestamp 
} from 'firebase/firestore';
import { db } from '../config/firebase';

export interface ChatMessage {
  id: string;
  senderId: string;
  senderName: string;
  text: string;
  timestamp: Date;
}

export const chatService = {
  getRoomId(uid1: string, uid2: string): string {
    const sorted = [uid1, uid2].sort();
    return `${sorted[0]}_${sorted[1]}`;
  },

  getMessages(currentUid: string, otherUserId: string, onUpdate: (messages: ChatMessage[]) => void): () => void {
    const roomId = this.getRoomId(currentUid, otherUserId);
    const messagesRef = collection(db, 'chats', roomId, 'messages');
    const q = query(messagesRef, orderBy('timestamp', 'asc'));

    return onSnapshot(q, (snapshot) => {
      const messages = snapshot.docs.map(docSnap => {
        const data = docSnap.data();
        return {
          id: docSnap.id,
          senderId: data.senderId || '',
          senderName: data.senderName || 'Unknown',
          text: data.text || '',
          timestamp: data.timestamp ? (data.timestamp as Timestamp).toDate() : new Date(),
        };
      });
      onUpdate(messages);
    });
  },

  async sendMessage(currentUid: string, otherUserId: string, senderName: string, text: string): Promise<void> {
    const roomId = this.getRoomId(currentUid, otherUserId);
    
    // Add message
    await addDoc(collection(db, 'chats', roomId, 'messages'), {
      senderId: currentUid,
      senderName,
      text,
      timestamp: serverTimestamp(),
    });

    // Update room metadata
    await setDoc(doc(db, 'chats', roomId), {
      participants: [currentUid, otherUserId],
      lastMessage: text,
      lastUpdated: serverTimestamp(),
    }, { merge: true });
  },

  getMyChats(currentUid: string, onUpdate: (chats: any[]) => void): () => void {
    const q = query(
      collection(db, 'chats'),
      where('participants', 'array-contains', currentUid)
      // Note: orderBy('lastUpdated') omitted — requires composite index.
      // Sorting is done client-side below.
    );

    return onSnapshot(q, (snapshot) => {
      const chats = snapshot.docs
        .map(d => ({ id: d.id, ...d.data() }))
        .sort((a: any, b: any) => {
          // Sort newest-first using Firestore Timestamp or fallback to 0
          const aTime = a.lastUpdated?.toMillis?.() ?? 0;
          const bTime = b.lastUpdated?.toMillis?.() ?? 0;
          return bTime - aTime;
        });
      onUpdate(chats);
    });
  },

  getAIMessages(currentUid: string, onUpdate: (messages: ChatMessage[]) => void): () => void {
    const messagesRef = collection(db, 'patients', currentUid, 'ai_chats');
    const q = query(messagesRef, orderBy('timestamp', 'asc'));

    return onSnapshot(q, (snapshot) => {
      const messages = snapshot.docs.map(docSnap => {
        const data = docSnap.data();
        return {
          id: docSnap.id,
          senderId: data.senderId || '',
          senderName: data.senderName || 'Unknown',
          text: data.text || '',
          timestamp: data.timestamp ? (data.timestamp as Timestamp).toDate() : new Date(),
        };
      });
      onUpdate(messages);
    });
  },

  async saveAIMessage(currentUid: string, senderId: string, senderName: string, text: string): Promise<void> {
    await addDoc(collection(db, 'patients', currentUid, 'ai_chats'), {
      senderId,
      senderName,
      text,
      timestamp: serverTimestamp(),
    });
  }
};
