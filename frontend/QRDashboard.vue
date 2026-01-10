vue
<template>
  <div class="dashboard">
    <h1>Our Cooperative QR Dashboard</h1>

    <section class="qr-scan">
      <label for="qrInput">Scan or Enter Member QR Code:</label>
      <input v-model="qrCode" id="qrInput" placeholder="e.g. 0xABC123..." />
      <button @click="loadMemberData">Load Dashboard</button>
    </section>

    <section v-if="member" class="member-info">
      <h2>👤 Member Info</h2>
      <p><strong>Name:</strong> {{ member.name }}</p>
      <p><strong>Barangay:</strong> {{ member.barangay }}</p>
      <p><strong>Role:</strong> {{ member.role }}</p>
      <p><strong>Verified:</strong> <span :class="statusColor(member.verified)">{{ member.verified ? 'Yes' : 'No' }}</span></p>
    </section>

    <section v-if="recycling.length" class="recycling-log">
      <h2>♻️ Recycling Contributions</h2>
      <ul>
        <li v-for="(entry, index) in recycling" :key="index">
          {{ entry.category }} — {{ entry.weightKg }} kg — {{ entry.creditsIssued }} credits
        </li>
      </ul>
    </section>

    <section v-if="title" class="land-title">
      <h2>📜 Land Title Status</h2>
      <p><strong>Registry Ref:</strong> {{ title.registryRef }}</p>
      <p><strong>Parcel:</strong> {{ title.parcelDescription }}</p>
      <p><strong>Qualified for One-Day Transfer:</strong> <span :class="statusColor(titleQualified)">{{ titleQualified ? 'Yes' : 'No' }}</span></p>
    </section>

    <section v-if="member" class="credits">
      <h2>💰 Cooperative Credits</h2>
      <p><strong>Total Credits:</strong> {{ member.credits }}</p>
    </section>
  </div>
</template>

<script>
export default {
  data() {
    return {
      qrCode: '',
      member: null,
      recycling: [],
      title: null,
    };
  },
  computed: {
    titleQualified() {
      if (!this.title) return false;
      return this.title.isFreeFromDispute &&
             this.title.isCompleteAndVerified &&
             this.title.auditComplete &&
             this.title.partiesVerified &&
             this.title.landTaxUpdated;
    }
  },
  methods: {
    loadMemberData() {
      // Replace with actual API calls or smart contract reads
      this.member = {
        name: "Juan Dela Cruz",
        barangay: "Poblacion",
        role: "Member",
        verified: true,
        credits: 125
      };
      this.recycling = [
        { category: "Plastics", weightKg: 2.5, creditsIssued: 5 },
        { category: "E-Waste", weightKg: 1.0, creditsIssued: 5 }
      ];
      this.title = {
        registryRef: "Book 12, Page 45",
        parcelDescription: "Lot 8, Block 3",
        isFreeFromDispute: true,
        isCompleteAndVerified: true,
        auditComplete: true,
        partiesVerified: true,
        landTaxUpdated: true
      };
    },
    statusColor(status) {
      return status ? 'green' : 'red';
    }
  }
};
</script>

<style scoped>
.dashboard {
  font-family: sans-serif;
  padding: 1rem;
  background: #f9f9f9;
}
h1 {
  color: #2c3e50;
}
section {
  margin-top: 1.5rem;
  padding: 1rem;
  background: #fff;
  border-radius: 8px;
  box-shadow: 0 0 5px rgba(0,0,0,0.1);
}
.green {
  color: green;
}
.red {
  color: red;
}
</style>

