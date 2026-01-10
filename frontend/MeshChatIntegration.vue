#  ✅ Extended MeshChatIntegration.vue

vue
<template>
  <div class="mesh-chat">
    <h1>📡 Mesh Chat — Our Cooperative</h1>

    <!-- QR-linked Member Identity -->
    <section class="member-info">
      <label for="memberId">Enter/Scan Member ID:</label>
      <input v-model="memberId" id="memberId" placeholder="e.g. 0xABC123..." />
      <button @click="connectMember">Connect</button>
    </section>

    <!-- Chat Window -->
    <section v-if="connected" class="chat-window">
      <h2>💬 Cooperative Mesh Messages</h2>
      <div class="messages">
        <div v-for="(msg, index) in messages" :key="index" class="message">
          <strong>{{ msg.sender }}:</strong> {{ msg.text }}
          <span class="timestamp">{{ formatTime(msg.timestamp) }}</span>
        </div>
      </div>

      <!-- Message Input -->
      <div class="chat-input">
        <input v-model="newMessage" placeholder="Type your message..." @keyup.enter="sendMessage" />
        <button @click="sendMessage">Send</button>
      </div>
    </section>

    <!-- Mesh Node Status Panel -->
    <section v-if="connected" class="mesh-status">
      <h2>🌐 Mesh Node Status</h2>
      <ul>
        <li v-for="node in nodes" :key="node.name" class="node-item">
          <span>{{ node.name }}</span>
          <span :class="node.online ? 'online' : 'offline'">
            {{ node.online ? 'Online' : 'Offline' }}
          </span>
        </li>
      </ul>
    </section>
  </div>
</template>

<script>
export default {
  data() {
    return {
      memberId: "",
      connected: false,
      newMessage: "",
      messages: [
        { sender: "Verifier", text: "Welcome to MeshChat! Stay connected even offline.", timestamp: Date.now() }
      ],
      nodes: [
        { name: "Barangay Poblacion", online: true },
        { name: "Barangay New Isabela", online: false },
        { name: "Barangay San Emmanuel", online: true },
        { name: "Barangay Baras", online: true },
        { name: "Barangay Upper Katungal", online: false }
      ]
    };
  },
  methods: {
    connectMember() {
      if (this.memberId.trim() !== "") {
        this.connected = true;
        this.messages.push({
          sender: "System",
          text: `Member ${this.memberId} connected to mesh network.`,
          timestamp: Date.now()
        });
      }
    },
    sendMessage() {
      if (this.newMessage.trim() !== "") {
        this.messages.push({
          sender: this.memberId || "Anonymous",
          text: this.newMessage,
          timestamp: Date.now()
        });
        this.newMessage = "";
      }
    },
    formatTime(ts) {
      const d = new Date(ts);
      return d.toLocaleTimeString();
    }
  }
};
</script>

<style scoped>
.mesh-chat {
  font-family: sans-serif;
  padding: 1rem;
  background: #f4f9f9;
}
h1 {
  color: #2c3e50;
}
.member-info, .chat-window, .mesh-status {
  margin-top: 1.5rem;
  padding: 1rem;
  background: #fff;
  border-radius: 8px;
  box-shadow: 0 0 5px rgba(0,0,0,0.1);
}
.messages {
  max-height: 300px;
  overflow-y: auto;
  margin-bottom: 1rem;
}
.message {
  padding: 0.5rem;
  border-bottom: 1px solid #eee;
}
.timestamp {
  font-size: 0.8rem;
  color: #888;
  margin-left: 0.5rem;
}
.chat-input {
  display: flex;
  gap: 0.5rem;
}
.chat-input input {
  flex: 1;
  padding: 0.5rem;
}
.chat-input button {
  padding: 0.5rem 1rem;
  background: #2c3e50;
  color: #fff;
  border: none;
  border-radius: 4px;
}
.mesh-status ul {
  list-style: none;
  padding: 0;
}
.node-item {
  display: flex;
  justify-content: space-between;
  padding: 0.5rem;
  border-bottom: 1px solid #eee;
}
.online {
  color: green;
  font-weight: bold;
}
.offline {
  color: red;
  font-weight: bold;
}
</style>
