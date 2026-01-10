#Deploy.js for cooperative contracts

javascript
// scripts/deploy.js
// Usage: npx hardhat run scripts/deploy.js --network <network>

require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  const admin = process.env.ADMIN_ADDRESS;
  if (!admin || admin === ethers.constants.AddressZero) {
    throw new Error("ADMIN_ADDRESS missing or invalid in .env");
  }

  console.log("🚀 Deploying Cooperative Contracts");
  console.log("Admin:", admin);

  // 1) Deploy MemberRegistry
  const MemberRegistry = await ethers.getContractFactory("MemberRegistry");
  const memberRegistry = await MemberRegistry.deploy(admin);
  await memberRegistry.deployed();
  console.log("✅ MemberRegistry deployed at:", memberRegistry.address);

  // 2) Deploy RecyclingLedger (linked to registry via constructor)
  const RecyclingLedger = await ethers.getContractFactory("RecyclingLedger");
  const recyclingLedger = await RecyclingLedger.deploy(admin);
  await recyclingLedger.deployed();
  console.log("✅ RecyclingLedger deployed at:", recyclingLedger.address);

  // 3) Deploy LandTransfer
  const LandTransfer = await ethers.getContractFactory("LandTransfer");
  const landTransfer = await LandTransfer.deploy(admin);
  await landTransfer.deployed();
  console.log("✅ LandTransfer deployed at:", landTransfer.address);

  // 4) Wire governance: set verifiers (optional additional accounts)
  // Example: enable admin as verifier already in constructors; add more if needed
  // await memberRegistry.setVerifier(anotherVerifier, true);

  // 5) Link RecyclingLedger → MemberRegistry for auto credits
  // Add trusted contract mapping in MemberRegistry (extend contract with setTrustedContract)
  // NOTE: Ensure MemberRegistry has: mapping(address => bool) public trustedContracts;
  // and function setTrustedContract(address, bool) external onlyAdmin
  try {
    const setTrustedTx = await memberRegistry.setTrustedContract(recyclingLedger.address, true);
    await setTrustedTx.wait();
    console.log("🔗 MemberRegistry trusted:", recyclingLedger.address);
  } catch (e) {
    console.warn("⚠️ Skipped setTrustedContract (ensure MemberRegistry supports it):", e.message);
  }

  // 6) (Optional) Pre-register sample members/titles for demo
  // Example member
  // const regTx = await memberRegistry.registerMember(admin, "Coop Admin", "Poblacion", 2 /* Role.Admin */);
  // await regTx.wait();
  // console.log("👤 Sample member registered:", admin);

  // Example title (requires verifier role)
  // const titleId = ethers.utils.keccak256(ethers.utils.toUtf8Bytes("Book12-Page45-Lot8-Block3"));
  // const regTitleTx = await landTransfer.registerTitle(titleId, admin, "Book 12, Page 45", "Lot 8, Block 3");
  // await regTitleTx.wait();
  // console.log("📜 Sample title registered:", titleId);

  // 7) Output addresses for frontend env
  const addresses = {
    MEMBER_REGISTRY: memberRegistry.address,
    RECYCLING_LEDGER: recyclingLedger.address,
    LAND_TRANSFER: landTransfer.address,
  };

  console.log("📄 Deployed addresses:", addresses);

  // Write to a JSON file for frontend consumption
  const fs = require("fs");
  const path = require("path");
  const outDir = path.join(__dirname, "..", "frontend");
  const outFile = path.join(outDir, "contracts.json");
  try {
    if (!fs.existsSync(outDir)) fs.mkdirSync(outDir, { recursive: true });
    fs.writeFileSync(outFile, JSON.stringify(addresses, null, 2));
    console.log("📝 Saved addresses to:", outFile);
  } catch (err) {
    console.warn("⚠️ Could not write contracts.json:", err.message);
  }

  console.log("✅ Deployment complete.");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Deployment error:", error);
    process.exit(1);
  });
Hardhat config example
javascript
// hardhat.config.js
require("dotenv").config();
require("@nomicfoundation/hardhat-toolbox");

const { RPC_URL, PRIVATE_KEY } = process.env;

module.exports = {
  solidity: "0.8.20",
  networks: {
    coopnet: {
      url: RPC_URL,
      accounts: PRIVATE_KEY ? [PRIVATE_KEY] : [],
    },
  },
};
MemberRegistry additions (for trusted contracts)
Add these to MemberRegistry.sol:
solidity
mapping(address => bool) public trustedContracts;
event TrustedContractSet(address indexed contractAddr, bool enabled);

function setTrustedContract(address contractAddr, bool enabled) external onlyAdmin {
    require(contractAddr != address(0), "Invalid contract");
    trustedContracts[contractAddr] = enabled;
    emit TrustedContractSet(contractAddr, enabled);
}

function addCredits(address account, uint256 amount) external {
    require(members[account].exists, "Member not found");
    require(trustedContracts[msg.sender], "Caller not authorized");
    members[account].credits += amount;
    emit MemberCreditsUpdated(account, members[account].credits);
}

