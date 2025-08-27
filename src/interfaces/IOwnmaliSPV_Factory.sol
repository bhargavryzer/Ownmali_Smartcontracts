// SPDX-License-Identifier:MIT
pragma solidity 0.8.24;

interface IOwnmaliSPV_Factory {
    event SPVSuiteDeployed(
        bytes32 indexed idHash, address indexed spv, address indexed dao, address ledger, string spvId
    );
    event ImplUpdated(string indexed what, address indexed impl);

    function initialize(address _registry, address _spv, address _dao, address _ledger, address _admin) external;

    function deploySPV(string calldata spvId, string calldata name, address admin, bytes32 metaCID) external;

    function setImpl(string calldata what, address impl) external;
    function pause() external;
    function unpause() external;

    function registry() external view returns (address);
    function spvImpl() external view returns (address);
    function daoImpl() external view returns (address);
    function ledgerImpl() external view returns (address);
    function spvOf(bytes32) external view returns (address);
    function daoOf(bytes32) external view returns (address);
    function ledgerOf(bytes32) external view returns (address);
}
