// SPDX-License-Identifier:MIT
pragma solidity 0.8.24;

interface IOwnmaliAsset_Factory {
    event AssetSuiteDeployed(
        bytes32 indexed spvIdHash,
        bytes32 indexed assetId,
        address indexed asset,
        address assetManager,
        address orderManager
    );
    event ImplUpdated(string indexed what, address indexed impl);

    function initialize(address _registry, address _asset, address _assetMgr, address _orderMgr, address _admin)
        external;

    function setSPVAddress(bytes32 spvIdHash, address spv) external;
    function setImpl(string calldata what, address impl) external;
    function pause() external;
    function unpause() external;

    function prepareDeploy(
        string calldata spvId,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint256 maxSupply,
        bytes32 assetId,
        bytes32 metaCID
    ) external;

    function executeDeploy(
        address identityRegistry,
        address compliance,
        address issuerRegistry,
        address claimRegistry,
        address assetOwner
    ) external;

    function registry() external view returns (address);
    function assetImpl() external view returns (address);
    function assetMgrImpl() external view returns (address);
    function orderMgrImpl() external view returns (address);
    function assetsOfSPV(bytes32 spvIdHash) external view returns (address[] memory);
    function spvOfAsset(address asset) external view returns (bytes32);
    function spvRegistry(bytes32 spvIdHash) external view returns (address);
    function paused() external view returns (bool);
}
