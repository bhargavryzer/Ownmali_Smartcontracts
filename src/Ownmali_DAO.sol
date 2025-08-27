// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "./interfaces/IOwnmaliSPV.sol";
import "./interfaces/IOwnmaliAsset.sol";

/// @title OwnmaliDAO
/// @notice On-chain governance module for Ownmali SPVs — handles proposals, voting, and execution according to weighted token governance
/// @custom:security-contact admin@ownmali.org
contract OwnmaliDAO is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    bytes32 public constant PROPOSER_ROLE = keccak256("PROPOSER_ROLE");
    bytes32 public constant VOTER_ROLE = keccak256("VOTER_ROLE");

    struct Proposal {
        address proposer;
        bytes32 dataHash;
        uint48 start;
        uint48 end;
        uint256 forVotes;
        uint256 againstVotes;
        bool executed;
        bool active;
        uint256 snapshotId;
    }

    uint256 private constant _SLOT = uint256(keccak256("ownmali.dao.v1")) - 1;

    struct Storage {
        address spv;
        uint48 votePeriod;
        uint256 minTokens;
        uint256 thresholdPct;
        uint256 quorumPct;
        uint256 counter;
    }

    function _s() private pure returns (Storage storage s) {
        bytes32 slot = bytes32(_SLOT);
        assembly ("memory-safe") {
            s.slot := slot
        }
    }

    mapping(uint256 => Proposal) private _proposals;
    mapping(uint256 => mapping(address => bool)) private _voted;

    /// @notice Emitted when DAO is initialized
    /// @param spv SPV contract address governed
    /// @param admin Admin address granted proposer role
    /// @param period Voting period duration in seconds
    /// @param minTokens Minimum tokens needed to vote
    /// @param thresholdPct Approval threshold percentage
    /// @param quorumPct Required quorum percentage of total token supply
    event DAOInitialized(
        address indexed spv,
        address indexed admin,
        uint48 period,
        uint256 minTokens,
        uint256 thresholdPct,
        uint256 quorumPct
    );

    /// @notice Emitted when a new proposal is created
    /// @param id Unique proposal ID
    /// @param proposer Address that created the proposal
    /// @param dataHash Hash of proposal payload
    /// @param snapshotId Snapshot index used for voting
    event ProposalCreated(uint256 indexed id, address proposer, bytes32 dataHash, uint256 snapshotId);

    /// @notice Emitted when a vote is cast
    /// @param id Proposal ID
    /// @param voter Address casting the vote
    /// @param support Vote support flag (for/against)
    /// @param power Voting power at snapshot
    event Voted(uint256 indexed id, address indexed voter, bool support, uint256 power);

    /// @notice Emitted when a proposal is executed successfully
    /// @param id Executed proposal ID
    event ProposalExecuted(uint256 indexed id);

    /// @notice Sets up the DAO with governance parameters
    /// @param spv Address of governed SPV contract
    /// @param admin Admin address (also proposer)
    /// @param period Voting period duration in seconds
    /// @param minTokens Minimum token holdings required to vote
    /// @param thresholdPct Minimum percent of votes in favor to pass
    /// @param quorumPct Minimum percent of total token supply required for quorum
    function initialize(
        address spv,
        address admin,
        uint48 period,
        uint256 minTokens,
        uint256 thresholdPct,
        uint256 quorumPct
    ) external initializer {
        require(period > 0 && minTokens > 0 && thresholdPct <= 100 && quorumPct <= 100, "bad params");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        Storage storage s = _s();
        s.spv = spv;
        s.votePeriod = period;
        s.minTokens = minTokens;
        s.thresholdPct = thresholdPct;
        s.quorumPct = quorumPct;

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(PROPOSER_ROLE, admin);

        emit DAOInitialized(spv, admin, period, minTokens, thresholdPct, quorumPct);
    }

    /// @notice Creates a governance proposal (external payload referenced off-chain)
    /// @param data ABI-encoded proposal details (hashed on-chain only)
    function propose(bytes calldata data) external onlyRole(PROPOSER_ROLE) whenNotPaused {
        Storage storage s = _s();
        uint256 id = ++s.counter;
        Proposal storage p = _proposals[id];
        require(!p.active, "id in use");

        p.proposer = msg.sender;
        p.dataHash = keccak256(data);
        p.start = uint48(block.timestamp);
        p.end = p.start + s.votePeriod;
        p.snapshotId = id;
        p.active = true;

        emit ProposalCreated(id, msg.sender, p.dataHash, p.snapshotId);
    }

    /// @notice Cast vote on an active proposal
    /// @param id Proposal ID
    /// @param support True to vote for, false to vote against
    function vote(uint256 id, bool support) external onlyRole(VOTER_ROLE) whenNotPaused {
        Proposal storage p = _proposals[id];
        require(p.active && block.timestamp <= p.end, "vote closed");
        require(!_voted[id][msg.sender], "already voted");

        uint256 bal = IOwnmaliAsset(IOwnmaliAsset(IOwnmaliSPV(_s().spv).assetTokenContract())).balanceOf(msg.sender);
        require(bal >= _s().minTokens, "too few tokens");

        _voted[id][msg.sender] = true;
        if (support) {
            p.forVotes += bal;
        } else {
            p.againstVotes += bal;
        }

        emit Voted(id, msg.sender, support, bal);
    }

    /// @notice Executes an approved proposal after voting period
    /// @param id ID of proposal to execute
    function executeProposal(uint256 id) external onlyRole(PROPOSER_ROLE) whenNotPaused nonReentrant {
        Proposal storage p = _proposals[id];
        require(p.active && block.timestamp > p.end && !p.executed, "not executable");

        p.executed = true;
        p.active = false;

        uint256 totalVotes = p.forVotes + p.againstVotes;
        require(totalVotes > 0, "no votes");

        uint256 totalSupply =
            IOwnmaliAsset(IOwnmaliAsset(IOwnmaliSPV(_s().spv).assetTokenContract())).balanceOf(address(this));
        require((totalVotes * 100) / totalSupply >= _s().quorumPct, "quorum not reached");

        if ((p.forVotes * 100) / totalVotes >= _s().thresholdPct) {
            emit ProposalExecuted(id);
        }
    }

    /// @notice Returns the SPV contract governed by this DAO
    function spvContract() external view returns (address) {
        return _s().spv;
    }

    /// @notice Returns the total number of proposals created
    function proposalCount() external view returns (uint256) {
        return _s().counter;
    }

    /// @notice Fetches proposal metadata and voting state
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
        )
    {
        Proposal memory p = _proposals[id];
        return (p.proposer, p.dataHash, p.start, p.end, p.forVotes, p.againstVotes, p.executed, p.active);
    }

    /// @notice Checks if a given voter has already voted on the proposal
    /// @param id Proposal ID
    /// @param voter Voter address
    function hasVoted(uint256 id, address voter) external view returns (bool) {
        return _voted[id][voter];
    }

    /// @notice Updates the SPV contract address (can be called by admin, SPV itself, or during initial setup)
    /// @param newSPV New SPV contract address
    function setSPV(address newSPV) external {
        require(newSPV != address(0), "Invalid SPV address");
        // Allow admin, SPV itself, or if this is the initial setup (current SPV is zero)
        require(
            hasRole(DEFAULT_ADMIN_ROLE, msg.sender) || msg.sender == _s().spv || _s().spv == address(0),
            "Caller is not authorized"
        );
        _s().spv = newSPV;
    }

    /* ───── Upgrade Authorization ───── */
    function _authorizeUpgrade(address newImplementation) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImplementation != address(0), "SPV: invalid implementation");
    }

    uint256[50] private __gap;
}
