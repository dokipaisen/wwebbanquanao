<template>
  <div class="chat-widget-container">
    <!-- Floating Chat Button -->
    <button v-if="!isOpen" @click="toggleChat" class="chat-toggle-btn" aria-label="Mở hộp thoại chat">
      <div class="chat-badge-dot"></div>
      <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="chat-toggle-svg"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"></path></svg>
    </button>

    <!-- Chat Box Window -->
    <div v-else class="chat-window card">
      <div class="chat-header">
        <div class="chat-header-info">
          <div class="chat-avatar-wrapper">
            <div class="chat-avatar">🤖</div>
            <span class="online-pulse"></span>
          </div>
          <div>
            <h3>Trendify AI Support</h3>
            <span class="status-indicator" :class="chatMode.toLowerCase()">
              {{ chatMode === 'AI' ? 'Trợ lý AI trực tuyến' : 'Nhân viên Live' }}
            </span>
          </div>
        </div>
        <button @click="toggleChat" class="chat-close-btn">&times;</button>
      </div>

      <!-- Messages Body -->
      <div class="chat-body" ref="messageBodyRef">
        <div class="chat-message-list">
          <!-- Welcome message if empty -->
          <div v-if="messages.length === 0 && !isAiTyping" class="chat-welcome-box">
            <p class="welcome-title">👋 Chào mừng bạn đến với Trendify!</p>
            <p class="welcome-sub">Mình là trợ lý ảo AI. Bạn cần tìm trang phục hoặc cần hỗ trợ gì cứ nhắn mình nhé!</p>
          </div>

          <div 
            v-for="msg in messages" 
            :key="msg.id" 
            class="msg-bubble-wrapper"
            :class="msg.sender.toLowerCase()"
          >
            <div class="msg-sender-name">{{ msg.senderName }}</div>
            <div class="msg-bubble">
              <p>{{ msg.message }}</p>
            </div>
            <div class="msg-time">{{ formatTime(msg.createdAt) }}</div>
          </div>

          <!-- Typing Indicator Animation -->
          <div v-if="isAiTyping" class="msg-bubble-wrapper ai typing-wrapper">
            <div class="msg-sender-name">Trendify AI đang nhập...</div>
            <div class="typing-indicator">
              <span class="typing-dot"></span>
              <span class="typing-dot"></span>
              <span class="typing-dot"></span>
            </div>
          </div>
        </div>
      </div>

      <!-- Action Panel -->
      <div class="chat-actions-bar" v-if="chatMode === 'AI'">
        <button @click="connectToStaff" class="btn btn-outline btn-sm staff-connect-btn">
          💬 Gặp nhân viên tư vấn
        </button>
      </div>

      <!-- Input Footer -->
      <form @submit.prevent="sendChatMessage" class="chat-footer">
        <input 
          type="text" 
          v-model="inputMsg" 
          placeholder="Nhập tin nhắn của bạn..."
          maxlength="500"
          class="form-control chat-input"
          :disabled="isAiTyping || isTypewriterRunning"
          required
        >
        <button type="submit" class="btn btn-primary chat-send-btn" :disabled="isAiTyping || isTypewriterRunning || !inputMsg.trim()">
          <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="22" y1="2" x2="11" y2="13"></line><polygon points="22 2 15 22 11 13 2 9 22 2"></polygon></svg>
        </button>
      </form>
    </div>
  </div>
</template>

<script>
import { ref, onMounted, onUnmounted, watch, nextTick } from 'vue';
import { useAuthStore } from '../stores/auth';
import axios from 'axios';

export default {
  name: 'ChatWidget',
  setup() {
    const authStore = useAuthStore();
    const isOpen = ref(false);
    const messages = ref([]);
    const inputMsg = ref('');
    const chatMode = ref('AI'); // 'AI' or 'STAFF'
    const chatSessionId = ref('');
    const messageBodyRef = ref(null);
    const isAiTyping = ref(false);
    const isTypewriterRunning = ref(false);
    let pollTimer = null;

    // Get or generate session ID
    const initSession = () => {
      if (authStore.user) {
        chatSessionId.value = 'user_' + authStore.user.username;
      } else {
        let guestId = localStorage.getItem('guestChatSessionId');
        if (!guestId) {
          guestId = 'guest_' + Math.random().toString(36).substring(2, 11);
          localStorage.setItem('guestChatSessionId', guestId);
        }
        chatSessionId.value = guestId;
      }
    };

    const fetchMessages = async () => {
      if (!chatSessionId.value || isAiTyping.value || isTypewriterRunning.value) return;
      try {
        const response = await axios.get(`/api/chat/messages/${chatSessionId.value}`);
        // If message list count changed
        if (response.data.length !== messages.value.length) {
          messages.value = response.data;
          
          if (messages.value.length > 0) {
            const lastMsg = messages.value[messages.value.length - 1];
            if (lastMsg.mode === 'STAFF') {
              chatMode.value = 'STAFF';
            }
          }
          scrollToBottom();
        }
      } catch (err) {
        console.error(err);
      }
    };

    const toggleChat = () => {
      isOpen.value = !isOpen.value;
      if (isOpen.value) {
        initSession();
        fetchMessages();
        startPolling();
      } else {
        stopPolling();
      }
    };

    // Realistic Typewriter character by character effect
    const typeMessage = async (fullText, msgObj) => {
      isTypewriterRunning.value = true;
      msgObj.message = '';
      messages.value.push(msgObj);
      scrollToBottom();

      const chars = Array.from(fullText);
      for (let i = 0; i < chars.length; i++) {
        msgObj.message += chars[i];
        if (i % 3 === 0) {
          scrollToBottom();
        }
        await new Promise(resolve => setTimeout(resolve, 18));
      }
      isTypewriterRunning.value = false;
      scrollToBottom();
    };

    const sendChatMessage = async () => {
      if (!inputMsg.value.trim() || isAiTyping.value || isTypewriterRunning.value) return;

      const userText = inputMsg.value.trim();
      inputMsg.value = '';

      // 1. Immediately show user's message
      const tempUserMsg = {
        id: 'user_temp_' + Date.now(),
        chatSessionId: chatSessionId.value,
        sender: 'USER',
        senderName: authStore.user ? authStore.user.fullName : 'Khách hàng',
        message: userText,
        mode: chatMode.value,
        createdAt: new Date().toISOString()
      };
      messages.value.push(tempUserMsg);
      scrollToBottom();

      // 2. Show typing indicator for AI
      if (chatMode.value === 'AI') {
        isAiTyping.value = true;
        scrollToBottom();
      }

      const payload = {
        chatSessionId: chatSessionId.value,
        message: userText,
        senderName: authStore.user ? authStore.user.fullName : 'Khách hàng',
        mode: chatMode.value
      };

      try {
        const res = await axios.post('/api/chat/send', payload);
        if (res.data && res.data.length > 0) {
          const aiMsgData = res.data.find(m => m.sender === 'AI');
          const userMsgData = res.data.find(m => m.sender === 'USER');
          
          if (userMsgData) {
            tempUserMsg.id = userMsgData.id;
          }

          if (aiMsgData) {
            isAiTyping.value = false;
            // 3. Trigger typewriter animation
            await typeMessage(aiMsgData.message, {
              id: aiMsgData.id,
              chatSessionId: aiMsgData.chatSessionId,
              sender: 'AI',
              senderName: aiMsgData.senderName || 'Trendify AI',
              message: '',
              mode: 'AI',
              createdAt: aiMsgData.createdAt || new Date().toISOString()
            });
          } else {
            isAiTyping.value = false;
          }
        }
      } catch (err) {
        console.error(err);
        isAiTyping.value = false;
      }
    };

    const connectToStaff = async () => {
      try {
        await axios.post(`/api/chat/switch-mode/${chatSessionId.value}`);
        chatMode.value = 'STAFF';
        fetchMessages();
      } catch (err) {
        console.error(err);
      }
    };

    const scrollToBottom = () => {
      nextTick(() => {
        if (messageBodyRef.value) {
          messageBodyRef.value.scrollTop = messageBodyRef.value.scrollHeight;
        }
      });
    };

    const startPolling = () => {
      stopPolling();
      pollTimer = setInterval(fetchMessages, 3000);
    };

    const stopPolling = () => {
      if (pollTimer) {
        clearInterval(pollTimer);
        pollTimer = null;
      }
    };

    const formatTime = (dateStr) => {
      if (!dateStr) return '';
      const d = new Date(dateStr);
      return d.toLocaleTimeString('vi-VN', { hour: '2-digit', minute: '2-digit' });
    };

    // Watch for user login changes to update chat session id
    watch(() => authStore.user, () => {
      initSession();
      if (isOpen.value) {
        fetchMessages();
      }
    });

    onMounted(() => {
      initSession();
    });

    onUnmounted(() => {
      stopPolling();
    });

    return {
      isOpen,
      messages,
      inputMsg,
      chatMode,
      messageBodyRef,
      isAiTyping,
      isTypewriterRunning,
      toggleChat,
      sendChatMessage,
      connectToStaff,
      formatTime
    };
  }
};
</script>

<style scoped>
.chat-widget-container {
  position: fixed;
  bottom: 30px;
  right: 30px;
  z-index: 10000;
}

.chat-toggle-btn {
  background: var(--dark);
  color: var(--white);
  border: 2px solid var(--primary);
  border-radius: 50%;
  width: 60px;
  height: 60px;
  display: flex;
  align-items: center;
  justify-content: center;
  cursor: pointer;
  box-shadow: 0 10px 25px rgba(0,0,0,0.3);
  transition: all 0.3s cubic-bezier(0.175, 0.885, 0.32, 1.275);
  position: relative;
  padding: 0;
}

.chat-toggle-btn:hover {
  background: var(--primary);
  color: var(--dark);
  transform: scale(1.08);
}

.chat-toggle-svg {
  width: 26px;
  height: 26px;
  color: var(--primary);
}

.chat-toggle-btn:hover .chat-toggle-svg {
  color: var(--dark);
}

.chat-badge-dot {
  position: absolute;
  top: 4px;
  right: 4px;
  width: 12px;
  height: 12px;
  background: #2ecc71;
  border: 2px solid var(--white);
  border-radius: 50%;
  animation: pulseDot 2s infinite;
}

@keyframes pulseDot {
  0% { box-shadow: 0 0 0 0 rgba(46, 204, 113, 0.7); }
  70% { box-shadow: 0 0 0 8px rgba(46, 204, 113, 0); }
  100% { box-shadow: 0 0 0 0 rgba(46, 204, 113, 0); }
}

.chat-window {
  width: 380px;
  height: 520px;
  display: flex;
  flex-direction: column;
  box-shadow: 0 15px 40px rgba(0, 0, 0, 0.25);
  border: 1px solid var(--border);
  border-radius: 16px;
  background: var(--white);
  padding: 0;
  overflow: hidden;
  animation: slideUpFade 0.3s cubic-bezier(0.16, 1, 0.3, 1);
}

@keyframes slideUpFade {
  from { opacity: 0; transform: translateY(20px) scale(0.95); }
  to { opacity: 1; transform: translateY(0) scale(1); }
}

.chat-header {
  background: linear-gradient(135deg, #1a1a1a 0%, #2d2d2d 100%);
  color: var(--white);
  padding: 16px 18px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  border-bottom: 2px solid var(--primary);
}

.chat-header-info {
  display: flex;
  align-items: center;
  gap: 12px;
}

.chat-avatar-wrapper {
  position: relative;
}

.chat-avatar {
  width: 36px;
  height: 36px;
  background: rgba(255, 255, 255, 0.1);
  border: 1px solid var(--primary);
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 18px;
}

.online-pulse {
  position: absolute;
  bottom: 0;
  right: 0;
  width: 10px;
  height: 10px;
  background: #2ecc71;
  border: 2px solid #1a1a1a;
  border-radius: 50%;
}

.chat-header-info h3 {
  font-size: 15px;
  font-weight: 700;
  margin: 0;
  color: var(--white);
}

.status-indicator {
  font-size: 11px;
  font-weight: 500;
  display: inline-block;
  margin-top: 2px;
}

.status-indicator.ai {
  color: #f1c40f;
}

.status-indicator.staff {
  color: #2ecc71;
}

.chat-close-btn {
  background: transparent;
  border: none;
  color: rgba(255,255,255,0.7);
  font-size: 24px;
  cursor: pointer;
  padding: 0;
  line-height: 1;
  transition: var(--transition);
}

.chat-close-btn:hover {
  color: var(--white);
}

.chat-body {
  flex: 1;
  overflow-y: auto;
  padding: 18px;
  background: #fbf9f5;
}

.chat-welcome-box {
  background: #ffffff;
  border: 1px dashed var(--border);
  border-radius: 12px;
  padding: 16px;
  text-align: center;
  margin-bottom: 12px;
}

.welcome-title {
  font-weight: 700;
  font-size: 13px;
  color: var(--dark);
  margin-bottom: 6px;
}

.welcome-sub {
  font-size: 12px;
  color: var(--gray);
  line-height: 1.4;
}

.chat-message-list {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.msg-bubble-wrapper {
  max-width: 82%;
  display: flex;
  flex-direction: column;
  animation: fadeInMsg 0.25s ease forwards;
}

@keyframes fadeInMsg {
  from { opacity: 0; transform: translateY(6px); }
  to { opacity: 1; transform: translateY(0); }
}

.msg-bubble-wrapper.user {
  align-self: flex-end;
  align-items: flex-end;
}

.msg-bubble-wrapper.ai, .msg-bubble-wrapper.staff {
  align-self: flex-start;
  align-items: flex-start;
}

.msg-sender-name {
  font-size: 10px;
  font-weight: 700;
  color: var(--gray);
  margin-bottom: 4px;
}

.msg-bubble {
  padding: 10px 14px;
  border-radius: 14px;
  font-size: 13px;
  line-height: 1.5;
  word-break: break-word;
}

.user .msg-bubble {
  background: var(--dark);
  color: var(--white);
  border-top-right-radius: 2px;
}

.ai .msg-bubble, .staff .msg-bubble {
  background: #f0ece3;
  color: #1e1e1e;
  border-top-left-radius: 2px;
  box-shadow: 0 1px 3px rgba(0,0,0,0.05);
}

.msg-time {
  font-size: 9px;
  color: var(--gray);
  margin-top: 4px;
}

/* Typing Indicator Animation */
.typing-wrapper .msg-sender-name {
  color: var(--primary);
  font-style: italic;
}

.typing-indicator {
  display: flex;
  align-items: center;
  gap: 5px;
  padding: 10px 14px;
  background: #f0ece3;
  border-radius: 14px;
  border-top-left-radius: 2px;
  width: fit-content;
}

.typing-dot {
  width: 7px;
  height: 7px;
  background: #7f8c8d;
  border-radius: 50%;
  animation: typingBounce 1.4s infinite ease-in-out both;
}

.typing-dot:nth-child(1) { animation-delay: -0.32s; }
.typing-dot:nth-child(2) { animation-delay: -0.16s; }
.typing-dot:nth-child(3) { animation-delay: 0s; }

@keyframes typingBounce {
  0%, 80%, 100% { transform: scale(0.6); opacity: 0.3; }
  40% { transform: scale(1.15); opacity: 1; background: var(--primary); }
}

.chat-actions-bar {
  padding: 8px 18px;
  border-top: 1px solid var(--border);
  background: #ffffff;
}

.staff-connect-btn {
  width: 100%;
  font-size: 12px;
  font-weight: 600;
  padding: 7px 12px;
  border-radius: 8px;
}

.chat-footer {
  padding: 12px 18px;
  border-top: 1px solid var(--border);
  background: var(--white);
  display: flex;
  gap: 10px;
}

.chat-input {
  flex: 1;
  font-size: 13px;
  height: 40px;
  border-radius: 20px;
  padding: 0 16px;
}

.chat-send-btn {
  height: 40px;
  width: 40px;
  padding: 0;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
</style>
