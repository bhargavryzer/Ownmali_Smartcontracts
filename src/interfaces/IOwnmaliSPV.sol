// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/* ───── OpenZeppelin Imports ───── */

interface IOwnmaliSPV {
    /* ───── Events ───── */
    event SPVInitialized(
        string indexed spvId, address indexed dao, address indexed registry, address ledger, address assetToken
    );
    event InvestorAdded(address indexed investor);
    event InvestorRemoved(address indexed investor);
    event AssetTokenUpdated(address indexed newAssetToken);
    event Upgraded(address indexed implementation);

    /* ───── View Functions ───── */
    function spvId() external view returns (string memory);
    function daoAddress() external view returns (address);
    function registryContract() external view returns (address);
    function financialLedger() external view returns (address);
    function assetTokenContract() external view returns (address);

    function isInvestor(address investor) external view returns (bool);
    function getInvestors() external view returns (address[] memory);
    function owner() external view returns (address);

    /* ───── Initialization ───── */
    function initialize(
        string memory _spvId,
        address _daoAddress,
        address _registryContract,
        address _financialLedger,
        address _assetTokenContract,
        address admin
    ) external;

    /* ───── Investor Management ───── */
    function addInvestor(address investor) external;
    function removeInvestor(address investor) external;

    /* ───── Asset Token Update ───── */
    function updateAssetToken(address newToken) external;
    function updateDAO(address _dao) external;
    function updateLedger(address _ledger) external;

    /* ───── Pausing Controls ───── */
    function pause() external;
    function unpause() external;

    /* ───── Role Management ───── */
    function SPV_ADMIN_ROLE() external view returns (bytes32);
    function DEFAULT_ADMIN_ROLE() external view returns (bytes32);
    function grantRole(bytes32 role, address account) external;
    function renounceRole(bytes32 role, address account) external;
    function hasRole(bytes32 role, address account) external view returns (bool);
}
