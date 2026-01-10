solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

/**
 * Our Cooperative — Recycling Ledger
 *
 * License: Apache 2.0
 * This contract records recyclable contributions from members,
 * tracks categories (organics, plastics, metals, paper, e-waste),
 * and issues cooperative credits or tokens as rewards.
 *
 * IMPORTANT:
 * - Prototype for civic use. Integrate with dashboards and QR-linked guides.
 * - Not a replacement for municipal waste regulations.
 * - Extend with token economics or cooperative governance modules.
 */

contract RecyclingLedger {
    // -----------------------------
    // Roles & Governance
    // -----------------------------
    address public admin;
    mapping(address => bool) public verifier; // barangay/cooperative staff

    // -----------------------------
    // Recycling Categories
    // -----------------------------
    enum Category { Organics, Plastics, Metals, Paper, E_Waste, Hazardous }

    struct Contribution {
        address member;
        Category category;
        uint256 weightKg;        // weight in kilograms
        uint256 timestamp;
        uint256 creditsIssued;
    }

    // -----------------------------
    // Storage
    // -----------------------------
    Contribution[] public contributions;
    mapping(address => uint256) public memberCredits;

    // -----------------------------
    // Events (Audit Trail)
    // -----------------------------
    event AdminChanged(address indexed oldAdmin, address indexed newAdmin);
    event VerifierSet(address indexed account, bool enabled);
    event ContributionLogged(address indexed member, Category category, uint256 weightKg, uint256 creditsIssued, uint256 timestamp);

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
    // Recycling Contributions
    // -----------------------------
    function logContribution(
        address member,
        Category category,
        uint256 weightKg
    ) external onlyVerifier {
        require(member != address(0), "Invalid member");
        require(weightKg > 0, "Weight must be positive");

        // Simple credit system: 1 credit per kg, with multipliers
        uint256 credits = calculateCredits(category, weightKg);

        contributions.push(Contribution({
            member: member,
            category: category,
            weightKg: weightKg,
            timestamp: block.timestamp,
            creditsIssued: credits
        }));

        memberCredits[member] += credits;

        emit ContributionLogged(member, category, weightKg, credits, block.timestamp);
    }

    // -----------------------------
    // Credit Calculation
    // -----------------------------
    function calculateCredits(Category category, uint256 weightKg) public pure returns (uint256) {
        if (category == Category.Organics) return weightKg * 1;       // compost value
        if (category == Category.Plastics) return weightKg * 2;       // higher impact
        if (category == Category.Metals) return weightKg * 3;         // valuable scrap
        if (category == Category.Paper) return weightKg * 1;          // basic reuse
        if (category == Category.E_Waste) return weightKg * 5;        // hazardous, high reward
        if (category == Category.Hazardous) return weightKg * 0;      // no credits, only safe disposal
        return 0;
    }

    // -----------------------------
    // Read Helpers
    // -----------------------------
    function getContribution(uint256 index) external view returns (
        address member,
        Category category,
        uint256 weightKg,
        uint256 timestamp,
        uint256 creditsIssued
    ) {
        Contribution storage c = contributions[index];
        return (c.member, c.category, c.weightKg, c.timestamp, c.creditsIssued);
    }

    function getMemberCredits(address member) external view returns (uint256) {
        return memberCredits[member];
    }

    function totalContributions() external view returns (uint256) {
        return contributions.length;
    }
}


