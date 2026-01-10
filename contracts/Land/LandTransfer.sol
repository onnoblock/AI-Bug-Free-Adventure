solidity
// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;

/**
 * Our Cooperative — Torrens Title Transfer (One-Day Fit) on Blockchain
 *
 * License: Apache 2.0
 * This contract models a dignity-first, audit-friendly process for Torrens Title transfer,
 * designed for barangay/cooperative deployment. It encodes qualifying checks, transparent
 * audit trails, and a gated “one-day transfer” path when all criteria are satisfied.
 *
 * IMPORTANT:
 * - This is a civic prototype. It does NOT replace statutory processes or court orders.
 * - Integrate with off-chain verification (registrar, tax office, identity checks).
 * - Add role-based integrations to your cooperative governance and dashboards.
 */

contract LandTransfer {
    // -----------------------------
    // Roles & Governance
    // -----------------------------
    address public admin;            // Cooperative admin (can assign verifiers)
    mapping(address => bool) public verifier; // Authorized verifiers (e.g., registrar, tax officer)

    // -----------------------------
    // Title Model
    // -----------------------------
    struct Title {
        // Core identity
        bytes32 titleId;             // Hash/ID of Torrens Title (e.g., keccak256 of registry ref)
        address currentOwner;        // On-chain owner address (mapped to off-chain identity)
        string registryRef;          // Human-readable registry reference (book/page/lot)
        string parcelDescription;    // Lot/block/area description

        // Qualification flags (must be true for one-day transfer)
        bool isFreeFromDispute;      // No active dispute or adverse claim
        bool isCompleteAndVerified;  // Title docs verified by authorized verifier
        bool auditComplete;          // Timeliness/completeness/transparency checks passed
        bool partiesVerified;        // Parties identity verified (off-chain KYC/biometric)
        bool landTaxUpdated;         // Real property tax updated/paid

        // Status
        bool exists;                 // Title registered on-chain
        bool transferLocked;         // Prevents concurrent transfers
    }

    // -----------------------------
    // Transfer Request Model
    // -----------------------------
    enum TransferStatus {
        None,
        Requested,
        Qualified,
        Approved,
        Finalized,
        Rejected,
        Cancelled
    }

    struct TransferRequest {
        bytes32 titleId;
        address fromOwner;
        address toOwner;
        uint256 requestedAt;
        uint256 qualifiedAt;
        uint256 approvedAt;
        uint256 finalizedAt;
        string notes;                // Optional notes (e.g., off-chain references)
        TransferStatus status;
    }

    // -----------------------------
    // Storage
    // -----------------------------
    mapping(bytes32 => Title) public titles;
    mapping(bytes32 => TransferRequest) public transfers; // key: transferId
    mapping(bytes32 => bool) public usedTransferIds;      // prevent collisions

    // -----------------------------
    // Events (Audit Trail)
    // -----------------------------
    event AdminChanged(address indexed oldAdmin, address indexed newAdmin);
    event VerifierSet(address indexed account, bool enabled);

    event TitleRegistered(bytes32 indexed titleId, address indexed owner, string registryRef);
    event TitleQualified(bytes32 indexed titleId, bool freeFromDispute, bool completeAndVerified, bool auditComplete, bool partiesVerified, bool landTaxUpdated);

    event TransferRequested(bytes32 indexed transferId, bytes32 indexed titleId, address indexed fromOwner, address toOwner, uint256 requestedAt, string notes);
    event TransferQualified(bytes32 indexed transferId, bytes32 indexed titleId, uint256 qualifiedAt);
    event TransferApproved(bytes32 indexed transferId, bytes32 indexed titleId, address indexed approver, uint256 approvedAt);
    event TransferFinalized(bytes32 indexed transferId, bytes32 indexed titleId, address indexed newOwner, uint256 finalizedAt);
    event TransferRejected(bytes32 indexed transferId, bytes32 indexed titleId, address indexed by, string reason);
    event TransferCancelled(bytes32 indexed transferId, bytes32 indexed titleId, address indexed by, string reason);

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

    modifier onlyOwner(bytes32 titleId) {
        require(titles[titleId].exists, "Title not found");
        require(titles[titleId].currentOwner == msg.sender, "Not title owner");
        _;
    }

    // -----------------------------
    // Constructor
    // -----------------------------
    constructor(address _admin) {
        require(_admin != address(0), "Admin required");
        admin = _admin;
        verifier[_admin] = true; // bootstrap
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
    // Title Lifecycle
    // -----------------------------
    function registerTitle(
        bytes32 titleId,
        address owner,
        string calldata registryRef,
        string calldata parcelDescription
    ) external onlyVerifier {
        require(!titles[titleId].exists, "Title exists");
        require(owner != address(0), "Invalid owner");

        titles[titleId] = Title({
            titleId: titleId,
            currentOwner: owner,
            registryRef: registryRef,
            parcelDescription: parcelDescription,
            isFreeFromDispute: false,
            isCompleteAndVerified: false,
            auditComplete: false,
            partiesVerified: false,
            landTaxUpdated: false,
            exists: true,
            transferLocked: false
        });

        emit TitleRegistered(titleId, owner, registryRef);
    }

    /**
     * Qualify title for one-day transfer — set all required flags.
     * Only authorized verifiers can set these flags after off-chain checks.
     */
    function qualifyTitle(
        bytes32 titleId,
        bool freeFromDispute,
        bool completeAndVerified,
        bool auditComplete,
        bool partiesVerified,
        bool landTaxUpdated
    ) external onlyVerifier {
        Title storage t = titles[titleId];
        require(t.exists, "Title not found");

        t.isFreeFromDispute = freeFromDispute;
        t.isCompleteAndVerified = completeAndVerified;
        t.auditComplete = auditComplete;
        t.partiesVerified = partiesVerified;
        t.landTaxUpdated = landTaxUpdated;

        emit TitleQualified(
            titleId,
            freeFromDispute,
            completeAndVerified,
            auditComplete,
            partiesVerified,
            landTaxUpdated
        );
    }

    // -----------------------------
    // Transfer Lifecycle
    // -----------------------------

    /**
     * Request transfer by current owner — creates a transferId and locks the title.
     * Use a precomputed transferId (e.g., keccak256 of titleId + nonce) to avoid collisions.
     */
    function requestTransfer(
        bytes32 transferId,
        bytes32 titleId,
        address toOwner,
        string calldata notes
    ) external onlyOwner(titleId) {
        require(!usedTransferIds[transferId], "TransferId used");
        require(toOwner != address(0), "Invalid recipient");

        Title storage t = titles[titleId];
        require(!t.transferLocked, "Title locked");

        transfers[transferId] = TransferRequest({
            titleId: titleId,
            fromOwner: t.currentOwner,
            toOwner: toOwner,
            requestedAt: block.timestamp,
            qualifiedAt: 0,
            approvedAt: 0,
            finalizedAt: 0,
            notes: notes,
            status: TransferStatus.Requested
        });

        usedTransferIds[transferId] = true;
        t.transferLocked = true;

        emit TransferRequested(transferId, titleId, t.currentOwner, toOwner, block.timestamp, notes);
    }

    /**
     * Mark transfer as qualified if title meets all YES criteria.
     * Only verifiers can perform this step.
     */
    function qualifyTransfer(bytes32 transferId) external onlyVerifier {
        TransferRequest storage tr = transfers[transferId];
        require(tr.status == TransferStatus.Requested, "Invalid status");

        Title storage t = titles[tr.titleId];
        require(t.exists, "Title not found");

        bool allYes = (
            t.isFreeFromDispute &&
            t.isCompleteAndVerified &&
            t.auditComplete &&
            t.partiesVerified &&
            t.landTaxUpdated
        );

        require(allYes, "Title not fully qualified");

        tr.qualifiedAt = block.timestamp;
        tr.status = TransferStatus.Qualified;

        emit TransferQualified(transferId, tr.titleId, tr.qualifiedAt);
    }

    /**
     * Approve transfer — e.g., registrar/cooperative approval.
     */
    function approveTransfer(bytes32 transferId) external onlyVerifier {
        TransferRequest storage tr = transfers[transferId];
        require(tr.status == TransferStatus.Qualified, "Not qualified");
        tr.approvedAt = block.timestamp;
        tr.status = TransferStatus.Approved;

        emit TransferApproved(transferId, tr.titleId, msg.sender, tr.approvedAt);
    }

    /**
     * Finalize transfer — updates on-chain owner and unlocks title.
     * Intended to be completed within one day after approval (enforced by check).
     */
    function finalizeTransfer(bytes32 transferId) external onlyVerifier {
        TransferRequest storage tr = transfers[transferId];
        require(tr.status == TransferStatus.Approved, "Not approved");

        // Enforce one-day window (24 hours = 86400 seconds) from approval to finalization
        require(block.timestamp <= tr.approvedAt + 86400, "Finalization window passed");

        Title storage t = titles[tr.titleId];
        require(t.exists, "Title not found");

        t.currentOwner = tr.toOwner;
        t.transferLocked = false;

        tr.finalizedAt = block.timestamp;
        tr.status = TransferStatus.Finalized;

        emit TransferFinalized(transferId, tr.titleId, tr.toOwner, tr.finalizedAt);
    }

    /**
     * Reject transfer — e.g., if a dispute arises or qualification fails later.
     */
    function rejectTransfer(bytes32 transferId, string calldata reason) external onlyVerifier {
        TransferRequest storage tr = transfers[transferId];
        require(
            tr.status == TransferStatus.Requested ||
            tr.status == TransferStatus.Qualified ||
            tr.status == TransferStatus.Approved,
            "Cannot reject"
        );

        Title storage t = titles[tr.titleId];
        t.transferLocked = false;

        tr.status = TransferStatus.Rejected;
        emit TransferRejected(transferId, tr.titleId, msg.sender, reason);
    }

    /**
     * Cancel transfer — owner can cancel before finalization.
     */
    function cancelTransfer(bytes32 transferId, string calldata reason) external {
        TransferRequest storage tr = transfers[transferId];
        require(tr.fromOwner == msg.sender, "Not requester");
        require(
            tr.status == TransferStatus.Requested ||
            tr.status == TransferStatus.Qualified ||
            tr.status == TransferStatus.Approved,
            "Cannot cancel"
        );

        Title storage t = titles[tr.titleId];
        t.transferLocked = false;

        tr.status = TransferStatus.Cancelled;
        emit TransferCancelled(transferId, tr.titleId, msg.sender, reason);
    }

    // -----------------------------
    // Read Helpers
    // -----------------------------
    function isTitleQualified(bytes32 titleId) external view returns (bool) {
        Title storage t = titles[titleId];
        if (!t.exists) return false;
        return (
            t.isFreeFromDispute &&
            t.isCompleteAndVerified &&
            t.auditComplete &&
            t.partiesVerified &&
            t.landTaxUpdated
        );
    }

    function getTitle(bytes32 titleId) external view returns (
        address owner,
        string memory registryRef,
        string memory parcelDescription,
        bool freeFromDispute,
        bool completeAndVerified,
        bool auditComplete,
        bool partiesVerified,
        bool landTaxUpdated,
        bool transferLocked
    ) {
        Title storage t = titles[titleId];
        require(t.exists, "Title not found");
        return (
            t.currentOwner,
            t.registryRef,
            t.parcelDescription,
            t.isFreeFromDispute,
            t.isCompleteAndVerified,
            t.auditComplete,
            t.partiesVerified,
            t.landTaxUpdated,
            t.transferLocked
        );
    }

    function getTransfer(bytes32 transferId) external view returns (
        bytes32 titleId,
        address fromOwner,
        address toOwner,
        uint256 requestedAt,
        uint256 qualifiedAt,
        uint256 approvedAt,
        uint256 finalizedAt,
        string memory notes,
        TransferStatus status
    ) {
        TransferRequest storage tr = transfers[transferId];
        return (
            tr.titleId,
            tr.fromOwner,
            tr.toOwner,
            tr.requestedAt,
            tr.qualifiedAt,
            tr.approvedAt,
            tr.finalizedAt,
            tr.notes,
            tr.status
        );
    }
}


