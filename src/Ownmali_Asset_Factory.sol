// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/* ─────────────── OpenZeppelin Upgradeable ─────────────── */
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {ReentrancyGuardUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/* ─────────────── Foundry console (remove if not needed) ─────────────── */
import {console} from "forge-std/console.sol";

import "./interfaces/IOwnmaliRegistry.sol";
import "./interfaces/IOwnmaliSPV.sol";
import "./interfaces/IOwnmaliAsset.sol";
import "./interfaces/IOwnmaliAssetManager.sol";
import "./interfaces/IOwnmaliOrderManager.sol";

/* ====================================================================
                           FACTORY CONTRACT
==================================================================== */
contract OwnmaliAssetFactory is
    Initializable,
    AccessControlUpgradeable,
    UUPSUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    /* ---------------------------------------------------- limits */
    uint256 private constant MAX_STRING_LEN = 256;

    /* ---------------------------------------------------- state */
    IOwnmaliRegistry public registry;
    address public assetImpl;
    address public assetMgrImpl;
    address public orderMgrImpl;

    mapping(bytes32 => address[]) public assetsOfSPV; // spvIdHash → asset[]
    mapping(address => bytes32) public spvOfAsset; // asset → spvIdHash

    /* SPV registry – admin sets this once SPVs are deployed elsewhere */
    mapping(bytes32 => address) public spvRegistry;

    /* ---------------------------------------------------- events */
    event AssetSuiteDeployed(
        bytes32 indexed spvIdHash,
        bytes32 indexed assetId,
        address indexed asset,
        address assetManager,
        address orderManager
    );
    event ImplUpdated(string indexed what, address indexed impl);

    /* ---------------------------------------------------- errors */
    error ZeroAddress();
    error EmptyString();
    error StringTooLong();
    error SPVNotFound();
    error DeployFail();
    error BadOrder();

    /* ---------------------------------------------------- initializer */
    function initialize(address _registry, address _asset, address _assetMgr, address _orderMgr, address _admin)
        external
        initializer
    {
        // Initialize parent contracts
        __AccessControl_init();
        __UUPSUpgradeable_init();
        __Pausable_init();
        __ReentrancyGuard_init();

        // Validate inputs
        if (
            _registry == address(0) || _asset == address(0) || _assetMgr == address(0) || _orderMgr == address(0)
                || _admin == address(0)
        ) revert ZeroAddress();

        // Store implementation addresses
        registry = IOwnmaliRegistry(_registry);
        assetImpl = _asset;
        assetMgrImpl = _assetMgr;
        orderMgrImpl = _orderMgr;

        // First grant DEFAULT_ADMIN_ROLE to _admin
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);

        console.log("AssetFactory initialized");
    }

    /* ---------------------------------------------------- admin helpers */
    function setSPVAddress(bytes32 spvIdHash, address spv) external {
        if (spv == address(0)) revert ZeroAddress();
        spvRegistry[spvIdHash] = spv;
    }

    function setImpl(string calldata what, address impl) external {
        if (impl == address(0)) revert ZeroAddress();
        bytes32 w = keccak256(bytes(what));
        if (w == keccak256("asset")) assetImpl = impl;
        else if (w == keccak256("assetMgr")) assetMgrImpl = impl;
        else if (w == keccak256("orderMgr")) orderMgrImpl = impl;
        else revert("Unknown type");
        emit ImplUpdated(what, impl);
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /* ---------------------------------------------------- deploy flow */

    struct DeployCache {
        bytes32 spvIdHash;
        bytes32 assetId;
        string name;
        string symbol;
        uint8 decimals;
        uint256 maxSupply;
        bytes32 metaCID;
    }

    /// @dev cached values are stored in transient storage slot
    DeployCache private _cache;

    /// STEP 1: validate & cache
    function prepareDeploy(
        string calldata spvId,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 assetId,
        bytes32 metaCID
    ) external whenNotPaused {
        _validateString(spvId);
        _validateString(name);
        _validateString(symbol);

        _cache = DeployCache({
            spvIdHash: keccak256(bytes(spvId)),
            assetId: assetId,
            name: name,
            symbol: symbol,
            decimals: decimals,
            maxSupply: maxSupply,
            metaCID: metaCID
        });
    }

    /// STEP 2: execute deployment
    function executeDeploy(
        address identityRegistry,
        address compliance,
        address issuerRegistry,
        address claimRegistry,
        address spv,
        address assetOwner
    ) external whenNotPaused {
        DeployCache memory c = _cache;
        if (c.assetId == bytes32(0)) revert BadOrder();

        if (spv == address(0)) revert SPVNotFound();

        console.log("Deploying under SPV:", spv);

        /* 1. Asset token */
        address asset = _deploy(
            assetImpl,
            abi.encodeCall(
                IOwnmaliAsset.initialize,
                (
                    c.name,
                    c.symbol,
                    c.decimals,
                    c.maxSupply,
                    identityRegistry,
                    compliance,
                    issuerRegistry,
                    claimRegistry,
                    assetOwner
                )
            )
        );
        console.log("Asset deployed:", asset);

        /* 2. Asset manager */
        address assetMgr = _deploy(
            assetMgrImpl,
            abi.encodeCall(
                IOwnmaliAssetManager.initialize,
                (
                    msg.sender, // admin_            – whoever triggered the deployment
                    spv, // spvContract_      – the SPV contract address
                    c.spvIdHash, // spvId_            – the hashed id
                    c.assetId, // assetId_          – the asset id
                    msg.sender, // assetOwner_       – SPV itself (or change if you have a distinct owner)
                    asset // assetToken_       – the freshly-deployed asset token
                )
            )
        );
        console.log("AssetManager deployed:", assetMgr);

        /* 3. Order manager */
        address orderMgr = _deploy(
            orderMgrImpl,
            abi.encodeCall(
                IOwnmaliOrderManager.initialize,
                (
                    asset,     // assetToken_
                    assetMgr,  // assetManager_
                    assetOwner, // assetOwner_ - use the same owner that has the tokens
                    msg.sender  // admin_
                )
            )
        );
        console.log("OrderManager deployed:", orderMgr);

        /* 4. Wire with SPV & registry */
        registry.registerAsset(c.assetId, c.spvIdHash, c.name, "REALESTATE", c.metaCID);
        IOwnmaliSPV(spv).updateAssetToken(asset);

        assetsOfSPV[c.spvIdHash].push(asset);
        spvOfAsset[asset] = c.spvIdHash;

        // Store manager addresses
        _assetManagers[asset] = assetMgr;
        _orderManagers[asset] = orderMgr;

        emit AssetSuiteDeployed(c.spvIdHash, c.assetId, asset, assetMgr, orderMgr);

        /* 5. Clear cache */
        delete _cache;
    }

    /* ---------------------------------------------------- internals */
    function _validateString(string calldata str) private pure {
        uint256 len = bytes(str).length;
        if (len == 0) revert EmptyString();
        if (len > MAX_STRING_LEN) revert StringTooLong();
    }

    function _deploy(address impl, bytes memory init) private returns (address instance) {
        instance = address(new ERC1967Proxy(impl, init));
        if (instance.code.length == 0) revert DeployFail();
    }
    /* ---------------------------------------------------- UUPS authorizer */

    function _authorizeUpgrade(address newImplementation) internal override onlyRole(DEFAULT_ADMIN_ROLE) {}
    /* ---------------------------------------------------- storage gap */

    function getAssetsOfSPV(bytes32 spvIdHash) external view returns (address[] memory) {
        return assetsOfSPV[spvIdHash];
    }

    // Mappings to store AssetManager and OrderManager addresses for each asset
    mapping(address => address) private _assetManagers;
    mapping(address => address) private _orderManagers;

    function assetManagerOf(address asset) external view returns (address) {
        return _assetManagers[asset];
    }

    function orderManagerOf(address asset) external view returns (address) {
        return _orderManagers[asset];
    }

    uint256[47] private __gap;
}
