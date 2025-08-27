// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IOwnmaliFinancialLedger {
    /* ───── Structs ───── */
    struct Transaction {
        address from;
        address to;
        uint256 amount;
        bytes32 txType;
        bytes32 metadataCID;
        uint48 timestamp;
    }

    /* ───── Events ───── */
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
    event Upgraded(address indexed implementation);

    /* ───── Core Functions ───── */
    function initialize(address admin) external;

    function recordTransaction(
        address from,
        address to,
        uint256 amount,
        bytes32 txType,
        bytes32 metadataCID,
        bytes32 referenceId
    ) external returns (uint256 txId);

    function recordBatchTransactions(Transaction[] calldata txs, bytes32 referenceId)
        external
        returns (uint256[] memory ids);

    function reverseTransaction(uint256 origId, string calldata reason, bytes32 metadataCID)
        external
        returns (uint256 reversalId);

    function getTransaction(uint256 txId) external view returns (Transaction memory t);

    function getTransactionsByType(bytes32 txType, uint256 offset, uint256 limit)
        external
        view
        returns (uint256[] memory ids, Transaction[] memory txs);

    function getTransactionsByReference(bytes32 referenceId)
        external
        view
        returns (uint256[] memory ids, Transaction[] memory txs);

    function pause() external;
    function unpause() external;

    function grantRole(bytes32 role, address account) external;
}
