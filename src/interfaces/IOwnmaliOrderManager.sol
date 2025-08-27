// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title IOwnmaliOrderManager
/// @notice Interface for the OwnmaliOrderManager contract, which manages token purchase orders
interface IOwnmaliOrderManager {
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

    /// @notice Emitted when the order manager is initialized
    event OrderManagerInitialized(address indexed assetToken, address indexed assetManager, address indexed admin);

    /// @notice Emitted when a new order is created
    event OrderCreated(uint256 indexed orderId, address indexed investor, uint256 amount);

    /// @notice Emitted when a pending order is cancelled
    event OrderCancelled(uint256 indexed orderId, address indexed investor);

    /// @notice Emitted when an order is completed
    event OrderCompleted(uint256 indexed orderId, address indexed investor, uint256 amount);

    /// @notice Initializes the OrderManager with token, manager, owner, and admin addresses
    /// @param assetToken_ Address of the ERC20 token contract
    /// @param assetManager_ Address of the asset manager contract
    /// @param assetOwner_ Address of the token owner (usually SPV or treasury)
    /// @param admin_ Address to be granted admin roles
    function initialize(address assetToken_, address assetManager_, address assetOwner_, address admin_) external;

    /// @notice Creates a new order for an investor
    /// @param investor_ Address of the investor placing the order
    /// @param amount_ Number of tokens requested
    /// @return orderId_ ID assigned to the created order
    function createOrder(address investor_, uint256 amount_) external returns (uint256 orderId_);

    /// @notice Cancels a pending order
    /// @param orderId_ ID of the order to cancel
    function cancelOrder(uint256 orderId_) external;

    /// @notice Completes an order by transferring tokens to the investor
    /// @param orderId_ ID of the order to complete
    function completeOrder(uint256 orderId_) external;

    /// @notice Retrieves an order by its ID
    /// @param orderId_ ID of the order
    /// @return investor Address of the investor
    /// @return amount Amount of tokens requested
    /// @return status Status of the order (Pending, Completed, Cancelled)
    /// @return createdAt Timestamp when the order was created
    function getOrder(uint256 orderId_)
        external
        view
        returns (address investor, uint256 amount, OrderStatus status, uint48 createdAt);

    /// @notice Pauses contract functions (only callable by admin)
    function pause() external;

    /// @notice Unpauses contract functions (only callable by admin)
    function unpause() external;
}
