// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title IOwnmaliAssetManager
/// @notice Interface for the OwnmaliAssetManager contract, managing secure token transfers within an SPV context
interface IOwnmaliAssetManager {
    /// @notice Emitted when the AssetManager is initialized
    event AssetManagerInitialized(
        address indexed spvContract,
        bytes32 indexed spvId,
        bytes32 indexed assetId,
        address assetOwner,
        address assetToken
    );

    /// @notice Emitted when tokens are successfully transferred
    event TokensTransferred(address indexed from, address indexed to, uint256 amount);

    /// @notice Initializes the AssetManager with SPV and asset details
    /// @param admin_ Address granted admin and manager roles
    /// @param spvContract_ Address of the SPV contract
    /// @param spvId_ Unique identifier for the SPV
    /// @param assetId_ Unique identifier for the asset
    /// @param assetOwner_ Owner of the tokenized asset
    /// @param assetToken_ ERC20 token address representing the asset
    function initialize(
        address admin_,
        address spvContract_,
        bytes32 spvId_,
        bytes32 assetId_,
        address assetOwner_,
        address assetToken_
    ) external;

    /// @notice Transfers tokens using `transferFrom` after verifying allowance
    /// @param from_ Source address
    /// @param to_ Destination address
    /// @param amount_ Number of tokens to transfer
    function transferTokens(address from_, address to_, uint256 amount_) external;

    /// @notice Pauses all manager functionality (admin only)
    function pause() external;

    /// @notice Unpauses manager functionality (admin only)
    function unpause() external;

    /// @notice Returns the SPV contract address this manager belongs to
    function spvContract() external view returns (address);

    /// @notice Returns the unique SPV ID
    function spvId() external view returns (bytes32);

    /// @notice Returns the unique Asset ID
    function assetId() external view returns (bytes32);

    /// @notice Returns the address of the asset owner
    function assetOwner() external view returns (address);

    /// @notice Returns the address of the asset token
    function assetToken() external view returns (address);
}
