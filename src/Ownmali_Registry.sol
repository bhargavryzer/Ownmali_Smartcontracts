// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";

/// @title OwnmaliRegistry
/// @notice Central registry for managing SPVs and their Assets. Upgradeable with EIP‑7201.
contract OwnmaliRegistry is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    using Address for address;

    struct SPV {
        string name;
        bool kyc;
        string country;
        bytes32 metadata;
        bool active;
    }

    struct Asset {
        string name;
        string typ;
        bytes32 metadata;
        bool active;
    }

    /// @custom:storage-location erc7201:ownmali.registry.v1
    struct StorageV1 {
        bool initialized;
        uint256 spvCount;
        uint256 assetCount;
        uint256[47] __gap;
    }

    uint256 private constant _SLOT = uint256(keccak256("ownmali.registry.v1")) - 1;

    function _s() private pure returns (StorageV1 storage s) {
        bytes32 slot = bytes32(_SLOT);
        assembly {
            s.slot := slot
        }
    }

    mapping(bytes32 => SPV) private _spvs;
    mapping(bytes32 => Asset) private _assets;
    mapping(bytes32 => bytes32[]) private _spvAssets;

    event SPVRegistered(bytes32 indexed spvId, string name);
    event SPVStatusChanged(bytes32 indexed spvId, bool active);
    event AssetRegistered(bytes32 indexed assetId, bytes32 indexed spvId, string name);
    event AssetStatusChanged(bytes32 indexed assetId, bool active);

    /// @notice Initializes the registry and admin roles.
    function initialize() external initializer {
        StorageV1 storage s = _s();
        require(!s.initialized, "Already initialized");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);

        s.initialized = true;
    }

    /// @notice Registers a new SPV.
    function registerSPV(bytes32 spvId, string calldata name, bool kyc, string calldata country, bytes32 metadata)
        external
        whenNotPaused
    {
        require(bytes(name).length > 0, "Name empty");
        require(bytes(country).length == 2, "Invalid country code");
        require(bytes(_spvs[spvId].name).length == 0, "SPV exists");

        _spvs[spvId] = SPV({name: name, kyc: kyc, country: country, metadata: metadata, active: true});
        _s().spvCount++;

        emit SPVRegistered(spvId, name);
    }

    /// @notice Sets an SPV’s active status.
    function setSPVStatus(bytes32 spvId, bool active) external whenNotPaused {
        SPV storage spt = _spvs[spvId];
        require(bytes(spt.name).length > 0, "SPV not found");
        spt.active = active;
        emit SPVStatusChanged(spvId, active);
    }

    /// @notice Registers a new Asset under a given SPV.
    function registerAsset(bytes32 assetId, bytes32 spvId, string calldata name, string calldata typ, bytes32 metadata)
        external
        whenNotPaused
    {
        require(bytes(_spvs[spvId].name).length > 0, "SPV not found");
        require(bytes(name).length > 0, "Name empty");
        require(bytes(typ).length > 0, "Type empty");
        require(bytes(_assets[assetId].name).length == 0, "Asset exists");

        _assets[assetId] = Asset({name: name, typ: typ, metadata: metadata, active: true});
        _spvAssets[spvId].push(assetId);
        _s().assetCount++;

        emit AssetRegistered(assetId, spvId, name);
    }

    /// @notice Sets an Asset’s active status.
    function setAssetStatus(bytes32 assetId, bool active) external whenNotPaused {
        Asset storage a = _assets[assetId];
        require(bytes(a.name).length > 0, "Asset not found");
        a.active = active;
        emit AssetStatusChanged(assetId, active);
    }

    /// @notice Returns SPV metadata.
    function getSPV(bytes32 spvId) external view returns (SPV memory) {
        SPV memory spt = _spvs[spvId];
        require(bytes(spt.name).length > 0, "SPV not found");
        return spt;
    }

    /// @notice Returns Asset metadata.
    function getAsset(bytes32 assetId) external view returns (Asset memory) {
        Asset memory a = _assets[assetId];
        require(bytes(a.name).length > 0, "Asset not found");
        return a;
    }

    /// @notice Lists all assets under an SPV.
    function assetsOfSPV(bytes32 spvId) external view returns (bytes32[] memory) {
        return _spvAssets[spvId];
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @dev Authorizes upgrades with admin-only and contract validation.
    function _authorizeUpgrade(address newImpl) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl != address(0), "Cannot be Zero");
    }

    /// @notice Returns total number of SPVs and Assets.
    function registryCounts() external view returns (uint256 totalSPVs, uint256 totalAssets) {
        StorageV1 storage s = _s();
        return (s.spvCount, s.assetCount);
    }

    uint256[48] private __gap;
}
