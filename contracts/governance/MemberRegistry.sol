solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

/**
 * Our Cooperative — Member Registry
 *
 * License: Apache 2.0
 * This contract manages cooperative membership records:
 * - Register new members
 * - Verify identities (off-chain KYC/biometric attestations)
 * - Track roles (member, verifier, admin)
 * - Maintain credits and participation logs
 *
 * IMPORTANT:
 * - Prototype for civic use. Integrate with dashboards and QR-linked guides.
 * - Not a replacement for government registries.
 * - Extend with cooperative governance modules.
 */

contract MemberRegistry {
    // -----------------------------
    // Roles & Governance
    // -----------------------------
    address public admin;
    mapping(address => bool) public verifier; // barangay/cooperative staff

    // -----------------------------
    // Member Model
    // -----------------------------
    enum Role { Member, Staff, Admin }

    struct Member {
        address account;
        string name;
        string barangay;
        Role role;
        bool verified;          // identity verified off-chain
        uint256 credits;        // cooperative credits (e.g., from RecyclingLedger)
        uint256 joinedAt;
        bool exists;
    }

    // -----------------------------
    // Storage
    // -----------------------------
    mapping(address => Member) public members;
    address[] public memberList;

    // -----------------------------
    // Events (Audit Trail)
    // -----------------------------
    event AdminChanged(address indexed oldAdmin, address indexed newAdmin);
    event VerifierSet(address indexed account, bool enabled);
    event MemberRegistered(address indexed account, string name, string barangay, Role role, uint256 joinedAt);
    event MemberVerified(address indexed account, bool verified);
    event MemberCreditsUpdated(address indexed account, uint256 newCredits);
    event MemberRoleUpdated(address indexed account, Role newRole);

    // -----------------------------
    // Modifiers
    // -----------------------------
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not admin");
        _;
    }

    modifier onlyVerifier() {
        require(verifier[msg.sender], "Not verifier");
        _;
    }

    modifier memberExists(address account) {
        require(members[account].exists, "Member not found");
        _;
    }

    // -----------------------------
    // Constructor
    // -----------------------------
    constructor(address _admin) {
        require(_admin != address(0), "Admin required");
        admin = _admin;
        verifier[_admin] = true;
        emit AdminChanged(address(0), _admin);
        emit VerifierSet(_admin, true);
    }

    // -----------------------------
    // Governance
    // -----------------------------
    function setAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Invalid admin");
        address old = admin;
        admin = newAdmin;
        emit AdminChanged(old, newAdmin);
    }

    function setVerifier(address account, bool enabled) external onlyAdmin {
        require(account != address(0), "Invalid account");
        verifier[account] = enabled;
        emit VerifierSet(account, enabled);
    }

    // -----------------------------
    // Member Lifecycle
    // -----------------------------
    function registerMember(
        address account,
        string calldata name,
        string calldata barangay,
        Role role
    ) external onlyVerifier {
        require(account != address(0), "Invalid account");
        require(!members[account].exists, "Already registered");

        members[account] = Member({
            account: account,
            name: name,
            barangay: barangay,
            role: role,
            verified: false,
            credits: 0,
            joinedAt: block.timestamp,
            exists: true
        });

        memberList.push(account);

        emit MemberRegistered(account, name, barangay, role, block.timestamp);
    }

    function verifyMember(address account, bool status) external onlyVerifier memberExists(account) {
        members[account].verified = status;
        emit MemberVerified(account, status);
    }

    function updateCredits(address account, uint256 newCredits) external onlyVerifier memberExists(account) {
        members[account].credits = newCredits;
        emit MemberCreditsUpdated(account, newCredits);
    }

    function updateRole(address account, Role newRole) external onlyAdmin memberExists(account) {
        members[account].role = newRole;
        emit MemberRoleUpdated(account, newRole);
    }

    // -----------------------------
    // Read Helpers
    // -----------------------------
    function getMember(address account) external view returns (
        string memory name,
        string memory barangay,
        Role role,
        bool verified,
        uint256 credits,
        uint256 joinedAt
    ) {
        Member storage m = members[account];
        require(m.exists, "Member not found");
        return (m.name, m.barangay, m.role, m.verified, m.credits, m.joinedAt);
    }

    function totalMembers() external view returns (uint256) {
        return memberList.length;
    }

    function listMembers() external view returns (address[] memory) {
        return memberList;
    }
}


