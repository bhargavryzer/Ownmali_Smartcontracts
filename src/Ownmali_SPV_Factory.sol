// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/* ─────────────── OpenZeppelin Upgradeable ─────────────── */
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/* ─────────────── Debug logging ─────────────── */
import {console} from "forge-std/console.sol";

/* ================================================================
                               INTERFACES
================================================================ */
interface IOwnmaliRegistry {
    function registerSPV(bytes32 idHash, string calldata name, bool kyc, string calldata country, bytes32 metaCID)
        external;
}

interface IOwnmaliSPV {
    function initialize(
        string calldata spvId,
        address dao,
        address registry,
        address ledger,
        address assetToken,
        address admin
    ) external;

    function updateDAO(address dao) external;
    function updateLedger(address ledger) external;
}

interface IOwnmaliDAO {
    function initialize(
        address spv,
        address admin,
        uint48 votePeriod,
        uint256 minVotes,
        uint256 quorumPercent,
        uint256 thresholdPercent
    ) external;

    function setSPV(address spv) external;
}

interface IOwnmaliFinancialLedger {
    function initialize(address owner) external;
}

/* ================================================================
                           FACTORY CONTRACT
================================================================ */
contract OwnmaliSPVFactory is
    Initializable,
    AccessControlUpgradeable,
    UUPSUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    /* ------------------------------------------------ constants */
    uint256 private constant MAX_STRING = 256;
    uint48 private constant VOTE_PERIOD = 7 days;
    uint256 private constant QUORUM = 50;
    uint256 private constant THRESHOLD = 20;

    /* ------------------------------------------------ state */
    IOwnmaliRegistry public registry;
    address public spvImpl;
    address public daoImpl;
    address public ledgerImpl;

    mapping(bytes32 => address) public spvOf;
    mapping(bytes32 => address) public daoOf;
    mapping(bytes32 => address) public ledgerOf;

    /* ------------------------------------------------ events / errors */
    event SPVSuiteDeployed(
        bytes32 indexed idHash, address indexed spv, address indexed dao, address ledger, string spvId
    );
    event ImplUpdated(string indexed what, address indexed impl);

    error EmptyString();
    error AlreadyExists();
    error DeployFail();

    /* ============================================================
                            INITIALIZER
    ============================================================ */
    function initialize(address _registry, address _spv, address _dao, address _ledger, address _admin)
        external
        initializer
    {
        __AccessControl_init();
        __UUPSUpgradeable_init();
        __Pausable_init();
        __ReentrancyGuard_init();

        registry = IOwnmaliRegistry(_registry);
        spvImpl = _spv;
        daoImpl = _dao;
        ledgerImpl = _ledger;

        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        console.log("Factory initialized");
    }

    /* ============================================================
                        DEPLOYMENT – FULLY LOGGED
    ============================================================ */
    function deploySPV(string calldata spvId, string calldata name, address admin, bytes32 metaCID)
        external
        whenNotPaused
        nonReentrant
    {
        bytes32 idHash = keccak256(bytes(spvId));

        console.log("=== deploySPV start ===");
        console.log("spvId  :", spvId);
        console.log("name   :", name);
        console.log("admin  :", admin);

        /* 1. Revert guards */
        if (spvOf[idHash] != address(0)) revert AlreadyExists();
        if (bytes(spvId).length == 0 || bytes(spvId).length > MAX_STRING) revert EmptyString();
        if (bytes(name).length == 0 || bytes(name).length > MAX_STRING) revert EmptyString();

        /* 2. Ledger proxy */
        console.log("Deploying Ledger...");
        address ledger = _deploy(ledgerImpl, abi.encodeCall(IOwnmaliFinancialLedger.initialize, (admin)));
        console.log("Ledger deployed at :", ledger);

        /* 3. DAO proxy (initialized with spv = 0) */
        console.log("Deploying DAO...");
        address dao = _deploy(
            daoImpl, abi.encodeCall(IOwnmaliDAO.initialize, (address(0), admin, VOTE_PERIOD, 1, QUORUM, THRESHOLD))
        );
        console.log("DAO deployed at    :", dao);

        /* 4. SPV proxy (already receives real DAO address) */
        console.log("Deploying SPV...");
        address spv = _deploy(
            spvImpl, abi.encodeCall(IOwnmaliSPV.initialize, (spvId, dao, address(registry), ledger, address(0), admin))
        );
        console.log("SPV deployed at    :", spv);
        /* 5. DAO setter – final reference */
        console.log("Calling DAO.setSPV...");
        IOwnmaliDAO(dao).setSPV(spv);

        /* 6. SPV wiring */
        console.log("Calling SPV.updateLedger...");
        IOwnmaliSPV(spv).updateLedger(ledger);

        /* 7. Global registry */
        console.log("Registering with registry...");
        registry.registerSPV(idHash, name, true, "KE", metaCID);

        /* 8. Persist mappings */
        spvOf[idHash] = spv;
        daoOf[idHash] = dao;
        ledgerOf[idHash] = ledger;

        emit SPVSuiteDeployed(idHash, spv, dao, ledger, spvId);
        console.log("=== deploySPV done ===");
    }

    /* ============================================================
                               ADMIN
    ============================================================ */
    function setImpl(string calldata what, address impl) external {
        bytes32 w = keccak256(bytes(what));
        if (w == keccak256("spv")) spvImpl = impl;
        else if (w == keccak256("dao")) daoImpl = impl;
        else if (w == keccak256("ledger")) ledgerImpl = impl;
        else revert("Bad type");
        emit ImplUpdated(what, impl);
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /* ============================================================
                          UUPS UPGRADES
    ============================================================ */
    function _authorizeUpgrade(address newImpl) internal view override {
        if (msg.sender != _msgSender()) revert("Unauthorized");
    }

    /* ============================================================
                        INTERNAL DEPLOY HELPER
    ============================================================ */
    function _deploy(address impl, bytes memory init) internal returns (address instance) {
        instance = address(new ERC1967Proxy(impl, init));
        if (instance.code.length == 0) revert DeployFail();
    }

    /* storage gap */
    uint256[49] private __gap;
}
