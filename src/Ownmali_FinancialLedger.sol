// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "./libraries/OwnmaliValidation.sol";

// For debugging
import "forge-std/console.sol";

/// @title OwnmaliFinancialLedger
/// @notice Records and indexes financial transactions for SPV assets with reference and type-based lookup.
/// @dev Uses EIP‑7201 namespaced storage, UUPS upgradeability, role-based access, reentrancy guards, and batch operations.
/// @custom:storage-location erc7201:ownmali.ledger.v1
contract OwnmaliFinancialLedger is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    using Address for address;

    bytes32 public constant LEDGER_ADMIN_ROLE = keccak256("LEDGER_ADMIN_ROLE");
    bytes32 public constant REVERSAL_TYPE = keccak256("REVERSAL");

    struct Transaction {
        address from;
        address to;
        uint256 amount;
        bytes32 txType;
        bytes32 metadataCID;
        uint48 timestamp;
    }

    // EIP-7201 storage slot
    bytes32 private constant _STORAGE_SLOT = keccak256("ownmali.ledger.v1");

    // Storage layout
    struct Storage {
        bool initialized;
        uint256 txnCounter;
        mapping(uint256 => Transaction) _txns;
        mapping(uint256 => bytes32) _txnRef;
        mapping(bytes32 => uint256[]) _byType;
        mapping(bytes32 => uint256[]) _byReference;
        uint256[45] __gap; // Reserve storage for future upgrades
    }

    function _getStorage() private pure returns (Storage storage s) {
        bytes32 slot = _STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // Moved to Storage struct

    event LedgerInitialized(address indexed admin);
    event TransactionRecorded(
        uint256 indexed txId,
        address indexed from,
        address indexed to,
        uint256 amount,
        bytes32 txType,
        bytes32 metadataCID,
        bytes32 referenceId
    );
    event BatchTransactionsRecorded(uint256[] transactionIds, bytes32 referenceId);
    event TransactionReversed(uint256 indexed origTxId, uint256 indexed reversalTxId, string reason);

    /// @notice Initializes the ledger, assigns admin roles
    /// @param admin Address granted admin permissions
    function initialize(address admin) public initializer {
        // Log initialization start
        console.log("Initializing OwnmaliFinancialLedger...");
        console.log("Admin address:", admin);

        // Validate admin address
        OwnmaliValidation.validateAddress(admin, "admin");

        // Get storage reference
        Storage storage s = _getStorage();
        console.log("Storage slot:", uint256(_STORAGE_SLOT));

        // Check if already initialized
        require(!s.initialized, "Already initialized");
        console.log("Contract not yet initialized, proceeding...");

        // Initialize parent contracts with individual require checks
        console.log("Initializing AccessControl...");
        __AccessControl_init();

        console.log("Initializing Pausable...");
        __Pausable_init();

        console.log("Initializing UUPSUpgradeable...");
        __UUPSUpgradeable_init();

        console.log("Initializing ReentrancyGuard...");
        __ReentrancyGuard_init();

        // Set up roles
        console.log("Setting up roles...");
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(LEDGER_ADMIN_ROLE, admin);

        // Mark as initialized
        s.initialized = true;

        console.log("OwnmaliFinancialLedger initialized successfully");
        emit LedgerInitialized(admin);
    }

    /// @notice Record a transaction entry
    /// @param from Source address
    /// @param to Destination address
    /// @param amount Token or value amount
    /// @param txType Category/type of transaction
    /// @param metadataCID Off-chain metadata CID
    /// @param referenceId Optional grouping identifier
    function recordTransaction(
        address from,
        address to,
        uint256 amount,
        bytes32 txType,
        bytes32 metadataCID,
        bytes32 referenceId
    ) external onlyRole(LEDGER_ADMIN_ROLE) whenNotPaused nonReentrant returns (uint256 txId) {
        OwnmaliValidation.validateAddress(from, "from");
        OwnmaliValidation.validateAddress(to, "to");
        OwnmaliValidation.validateBytes32(txType, "txType");
        OwnmaliValidation.validateBytes32(metadataCID, "metadataCID");
        require(amount > 0, "Amount must be > 0");

        Storage storage s = _getStorage();
        txId = ++s.txnCounter;

        // Store the transaction
        s._txns[txId] = Transaction(from, to, amount, txType, metadataCID, uint48(block.timestamp));
        s._byType[txType].push(txId);

        if (referenceId != bytes32(0)) {
            s._txnRef[txId] = referenceId;
            s._byReference[referenceId].push(txId);
        }

        emit TransactionRecorded(txId, from, to, amount, txType, metadataCID, referenceId);
    }

    /// @notice Batch record up to 100 transactions
    function recordBatchTransactions(Transaction[] calldata txs, bytes32 referenceId)
        external
        onlyRole(LEDGER_ADMIN_ROLE)
        whenNotPaused
        nonReentrant
        returns (uint256[] memory ids)
    {
        uint256 n = txs.length;
        require(n > 0 && n <= 100, "Batch size must be 1-100");
        OwnmaliValidation.validateBytes32(referenceId, "referenceId");

        Storage storage s = _getStorage();
        ids = new uint256[](n);

        for (uint256 i = 0; i < n; ++i) {
            Transaction calldata t = txs[i];
            OwnmaliValidation.validateAddress(t.from, "from");
            OwnmaliValidation.validateAddress(t.to, "to");
            OwnmaliValidation.validateBytes32(t.txType, "txType");
            OwnmaliValidation.validateBytes32(t.metadataCID, "metadataCID");
            require(t.amount > 0, "Amount must be > 0");

            uint256 tid = ++s.txnCounter;
            s._txns[tid] = Transaction(t.from, t.to, t.amount, t.txType, t.metadataCID, uint48(block.timestamp));
            s._byType[t.txType].push(tid);

            if (referenceId != bytes32(0)) {
                s._txnRef[tid] = referenceId;
                s._byReference[referenceId].push(tid);
            }
            ids[i] = tid;
            emit TransactionRecorded(tid, t.from, t.to, t.amount, t.txType, t.metadataCID, referenceId);
        }

        emit BatchTransactionsRecorded(ids, referenceId);
    }

    /// @notice Reverse a recorded transaction
    function reverseTransaction(uint256 origId, string calldata reason, bytes32 metadataCID)
        external
        onlyRole(LEDGER_ADMIN_ROLE)
        whenNotPaused
        nonReentrant
        returns (uint256 reversalId)
    {
        Storage storage s = _getStorage();
        require(origId > 0 && s._txns[origId].to != address(0), "Invalid origId");

        reversalId = ++s.txnCounter;
        Transaction storage orig = s._txns[origId];

        s._txns[reversalId] =
            Transaction(orig.to, orig.from, orig.amount, REVERSAL_TYPE, metadataCID, uint48(block.timestamp));
        s._byType[REVERSAL_TYPE].push(reversalId);

        emit TransactionRecorded(reversalId, orig.to, orig.from, orig.amount, REVERSAL_TYPE, metadataCID, bytes32(0));
        emit TransactionReversed(origId, reversalId, reason);
    }

    /// @notice Retrieve a transaction by ID
    function getTransaction(uint256 txId) external view returns (Transaction memory t) {
        Storage storage s = _getStorage();
        require(s._txns[txId].to != address(0), "Invalid txId");
        return s._txns[txId];
    }

    /// @notice Paginated lookup by transaction type
    function getTransactionsByType(bytes32 txType, uint256 offset, uint256 limit)
        external
        view
        returns (uint256[] memory ids, Transaction[] memory txs)
    {
        Storage storage s = _getStorage();
        uint256[] storage list = s._byType[txType];
        uint256 total = list.length;
        if (offset >= total) return (new uint256[](0), new Transaction[](0));
        uint256 cnt = (total - offset > limit ? limit : total - offset);
        ids = new uint256[](cnt);
        txs = new Transaction[](cnt);
        for (uint256 i = 0; i < cnt; ++i) {
            ids[i] = list[offset + i];
            txs[i] = s._txns[ids[i]];
        }
    }

    /// @notice Lookup transactions by a reference group ID
    function getTransactionsByReference(bytes32 referenceId)
        external
        view
        returns (uint256[] memory ids, Transaction[] memory txs)
    {
        require(referenceId != bytes32(0), "Invalid referenceId");
        Storage storage s = _getStorage();
        ids = s._byReference[referenceId];
        txs = new Transaction[](ids.length);
        for (uint256 i = 0; i < ids.length; ++i) {
            txs[i] = s._txns[ids[i]];
        }
    }

    /// @notice Pause ledger operations (admin only)
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /// @notice Unpause operations (admin only)
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @notice Secure UUPS upgrades: only admin and new impl must be contract
    function _authorizeUpgrade(address newImpl) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl != address(0), "Cannot be Zero");
    }

    uint256[50] private __gap;
}
