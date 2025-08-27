// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title IOwnmaliDAO
/// @notice Interface for the OwnmaliDAO on-chain governance contract
interface IOwnmaliDAO {
    /// @notice Emitted when the DAO is initialized
    event DAOInitialized(
        address indexed spv,
        address indexed admin,
        uint48 period,
        uint256 minTokens,
        uint256 thresholdPct,
        uint256 quorumPct
    );

    /// @notice Emitted when a new proposal is created
    event ProposalCreated(uint256 indexed id, address proposer, bytes32 dataHash, uint256 snapshotId);

    /// @notice Emitted when a vote is cast
    event Voted(uint256 indexed id, address indexed voter, bool support, uint256 power);

    /// @notice Emitted when a proposal is executed
    event ProposalExecuted(uint256 indexed id);

    /// @notice Emitted when the implementation is upgraded
    event Upgraded(address impl);

    /// @notice Initializes the DAO with governance parameters
    function initialize(
        address spv,
        address admin,
        uint48 period,
        uint256 minTokens,
        uint256 thresholdPct,
        uint256 quorumPct
    ) external;

    /// @notice Creates a new governance proposal
    function propose(bytes calldata data) external;

    /// @notice Casts a vote for or against a proposal
    function vote(uint256 id, bool support) external;

    /// @notice Executes a successful proposal after voting ends
    function executeProposal(uint256 id) external;

    /// @notice Returns the SPV contract governed by this DAO
    function spvContract() external view returns (address);

    /// @notice Returns the total number of proposals created
    function proposalCount() external view returns (uint256);

    /// @notice Returns full details of a proposal
    function proposalInfo(uint256 id)
        external
        view
        returns (
            address proposer,
            bytes32 dataHash,
            uint48 start,
            uint48 end,
            uint256 forVotes,
            uint256 againstVotes,
            bool executed,
            bool active
        );

    /// @notice Checks if a specific voter has voted on a proposal
    function hasVoted(uint256 id, address voter) external view returns (bool);
}
