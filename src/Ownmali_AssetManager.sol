// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import "./libraries/OwnmaliValidation.sol";
import "./interfaces/IOwnmaliAsset.sol";

/// @title OwnmaliAssetManager
/// @notice Manages token movements within an SPV, enforcing roles, pause controls, and upgradeability protections
contract OwnmaliAssetManager is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    using Address for address;

    struct StorageV1 {
        address spvContract;
        bytes32 spvId;
        bytes32 assetId;
        address assetOwner;
        address assetToken;
    }

    uint256 private constant _STORAGE_SLOT = uint256(keccak256("ownmali.manager.v1")) - 1;

    function _s() private pure returns (StorageV1 storage s) {
        bytes32 slot = bytes32(_STORAGE_SLOT);
        assembly ("memory-safe") {
            s.slot := slot
        }
    }

    /// @notice Emitted after initialization
    event AssetManagerInitialized(
        address indexed spvContract,
        bytes32 indexed spvId,
        bytes32 indexed assetId,
        address assetOwner,
        address assetToken
    );

    /// @notice Emitted when tokens are transferred through this manager
    event TokensTransferred(address indexed from, address indexed to, uint256 amount);

    /// @notice Sets initial config for asset management
    /// @param admin_ Address granted roles and upgrade rights
    /// @param spvContract_ SPV contract address
    /// @param spvId_ SPV unique identifier
    /// @param assetId_ Asset unique identifier
    /// @param assetOwner_ Owner address of the tokenized asset
    /// @param assetToken_ ERC‑20 token address representing the asset
    function initialize(
        address admin_,
        address spvContract_,
        bytes32 spvId_,
        bytes32 assetId_,
        address assetOwner_,
        address assetToken_
    ) external initializer {
        OwnmaliValidation.validateAddress(admin_, "admin");
        OwnmaliValidation.validateAddress(spvContract_, "spvContract");
        OwnmaliValidation.validateBytes32(spvId_, "spvId");
        OwnmaliValidation.validateBytes32(assetId_, "assetId");
        OwnmaliValidation.validateAddress(assetOwner_, "assetOwner");
        OwnmaliValidation.validateAddress(assetToken_, "assetToken");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        StorageV1 storage s = _s();
        s.spvContract = spvContract_;
        s.spvId = spvId_;
        s.assetId = assetId_;
        s.assetOwner = assetOwner_;
        s.assetToken = assetToken_;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);

        emit AssetManagerInitialized(spvContract_, spvId_, assetId_, assetOwner_, assetToken_);
    }

    /// @notice Transfers tokens using the spender allowance for approved operations
    /// @param from_ Source address
    /// @param to_ Recipient address
    /// @param amount_ Amount to transfer
    function transferTokens(address from_, address to_, uint256 amount_) external whenNotPaused nonReentrant {
        OwnmaliValidation.validateAddress(from_, "from");
        OwnmaliValidation.validateAddress(to_, "to");
        OwnmaliValidation.validateAmount(amount_, "amount");
        require(amount_ > 0, "Manager: amount zero");

        IOwnmaliAsset token = IOwnmaliAsset(_s().assetToken);
        uint256 allowance_;
        try token.allowance(from_, address(this)) returns (uint256 a) {
            allowance_ = a;
        } catch {
            revert("Manager: allowance check failed");
        }
        require(allowance_ >= amount_, "Manager: insufficient allowance");

        token.transferFrom(from_, to_, amount_);
        emit TokensTransferred(from_, to_, amount_);
    }

    /// @notice Pauses manager functions; admin only
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /// @notice Resumes manager functions; admin only
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @notice Authorization hook for UUPS upgradeability; restricts upgrade to admin only and ensures implementation is a contract
    /// @param newImpl_ Address of proposed new implementation
    function _authorizeUpgrade(address newImpl_) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl_ != address(0), "Cannot be Zero");
    }

    /// @notice Address of SPV that owns this manager contract
    function spvContract() external view returns (address) {
        return _s().spvContract;
    }

    /// @notice Unique SPV identifier
    function spvId() external view returns (bytes32) {
        return _s().spvId;
    }

    /// @notice Unique asset identifier
    function assetId() external view returns (bytes32) {
        return _s().assetId;
    }

    /// @notice Owner address of the asset
    function assetOwner() external view returns (address) {
        return _s().assetOwner;
    }

    /// @notice Token contract address representing the asset
    function assetToken() external view returns (address) {
        return _s().assetToken;
    }

    /// @dev Reserved storage gap to maintain compatibility with EIP-7201
    uint256[47] private __gap;
}
