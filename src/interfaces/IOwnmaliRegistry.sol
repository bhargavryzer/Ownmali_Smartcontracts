// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IOwnmaliRegistry {
    /* ───── Structs ───── */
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

    /* ───── Events ───── */
    event SPVRegistered(bytes32 indexed spvId, string name);
    event SPVStatusChanged(bytes32 indexed spvId, bool active);
    event AssetRegistered(bytes32 indexed assetId, bytes32 indexed spvId, string name);
    event AssetStatusChanged(bytes32 indexed assetId, bool active);
    event Upgraded(address indexed implementation);

    /* ───── Initialization ───── */
    function initialize(address admin) external;

    /* ───── SPV Management ───── */
    function registerSPV(bytes32 spvId, string calldata name, bool kyc, string calldata country, bytes32 metadata)
        external;

    function setSPVStatus(bytes32 spvId, bool active) external;
    function getSPV(bytes32 spvId) external view returns (SPV memory);

    /* ───── Asset Management ───── */
    function registerAsset(bytes32 assetId, bytes32 spvId, string calldata name, string calldata typ, bytes32 metadata)
        external;

    function setAssetStatus(bytes32 assetId, bool active) external;
    function getAsset(bytes32 assetId) external view returns (Asset memory);
    function assetsOfSPV(bytes32 spvId) external view returns (bytes32[] memory);

    /* ───── Registry Stats ───── */
    function registryCounts() external view returns (uint256 totalSPVs, uint256 totalAssets);

    /* ───── Pausing Controls ───── */
    function pause() external;
    function unpause() external;

    function grantRole(bytes32 role, address account) external;
}
