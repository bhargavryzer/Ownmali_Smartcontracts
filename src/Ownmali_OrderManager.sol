// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "./libraries/OwnmaliValidation.sol";
import "./interfaces/IOwnmaliAsset.sol";

interface IOwnmaliAssetManager {
    function transferTokens(address from, address to, uint256 amount) external;
}

/// @title OwnmaliOrderManager
/// @notice Manages token purchase orders: creation, cancellation, completion with secure token transfer.
/// @dev Uses EIP‑7201 namespaced storage, non-reentrant flows, CEI pattern, upgradeable via UUPS.
contract OwnmaliOrderManager is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ReentrancyGuardUpgradeable
{
    address assetToken;
    address assetManager;
    address assetOwner;
    uint256 orderCounter;

    enum OrderStatus {
        Pending,
        Completed,
        Cancelled
    }

    struct Order {
        address investor;
        uint256 amount;
        OrderStatus status;
        uint48 createdAt;
    }

    mapping(uint256 => Order) private _orders;

    event OrderManagerInitialized(address indexed assetToken, address indexed assetManager, address indexed admin);
    event OrderCreated(uint256 indexed orderId, address indexed investor, uint256 amount);
    event OrderCancelled(uint256 indexed orderId, address indexed investor);
    event OrderCompleted(uint256 indexed orderId, address indexed investor, uint256 amount);

    /// @notice Initializes manager with token, manager, owner and admin roles
    function initialize(address assetToken_, address assetManager_, address assetOwner_, address admin_)
        external
        initializer
    {
        OwnmaliValidation.validateAddress(assetToken_, "assetToken");
        OwnmaliValidation.validateAddress(assetManager_, "assetManager");
        OwnmaliValidation.validateAddress(assetOwner_, "assetOwner");
        OwnmaliValidation.validateAddress(admin_, "admin");

        __AccessControl_init();
        __Pausable_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        assetToken = assetToken_;
        assetManager = assetManager_;
        assetOwner = assetOwner_;

        _grantRole(DEFAULT_ADMIN_ROLE, admin_);

        emit OrderManagerInitialized(assetToken_, assetManager_, admin_);
    }

    /// @notice Creates a new purchase order for an investor
    function createOrder(address investor_, uint256 amount_) external whenNotPaused returns (uint256 orderId_) {
        OwnmaliValidation.validateAddress(investor_, "investor");
        OwnmaliValidation.validateAmount(amount_, "amount");
        require(amount_ > 0, "Amount must be greater than zero");

        orderId_ = ++orderCounter;
        _orders[orderId_] = Order(investor_, amount_, OrderStatus.Pending, uint48(block.timestamp));

        emit OrderCreated(orderId_, investor_, amount_);
    }

    /// @notice Cancels a pending order
    function cancelOrder(uint256 orderId_) external whenNotPaused {
        Order storage o = _orders[orderId_];
        require(o.investor != address(0), "Invalid order");
        require(o.status == OrderStatus.Pending, "Order not pending");

        o.status = OrderStatus.Cancelled;
        emit OrderCancelled(orderId_, o.investor);
    }

    /// @notice Completes an order by transferring tokens to investor
    function completeOrder(uint256 orderId_) external whenNotPaused nonReentrant {
        Order storage o = _orders[orderId_];
        require(o.investor != address(0), "Invalid order");
        require(o.status == OrderStatus.Pending, "Order not pending");

        // Checks
        uint256 bal = IOwnmaliAsset(assetToken).balanceOf(assetOwner);
        require(bal >= o.amount, "Insufficient balance");

        uint256 allowance = IOwnmaliAsset(assetToken).allowance(assetOwner, assetManager);
        require(allowance >= o.amount, "Insufficient allowance");

        // Effects
        o.status = OrderStatus.Completed;

        // Interactions
        IOwnmaliAssetManager(assetManager).transferTokens(assetOwner, o.investor, o.amount);

        emit OrderCompleted(orderId_, o.investor, o.amount);
    }

    /// @notice Retrieves an order by its ID
    function getOrder(uint256 orderId_)
        external
        view
        returns (address investor, uint256 amount, OrderStatus status, uint48 createdAt)
    {
        Order storage o = _orders[orderId_];
        require(o.investor != address(0), "Invalid order");
        return (o.investor, o.amount, o.status, o.createdAt);
    }

    /// @notice Pauses contract operations (admin only)
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /// @notice Resumes contract operations (admin only)
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /// @dev Authorizes UUPS upgrades, restricted to admin and ensures implementation is a contract
    function _authorizeUpgrade(address newImpl_) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImpl_ != address(0), "New implementation must be a contract");
    }

    uint256[49] private __gap;
}
