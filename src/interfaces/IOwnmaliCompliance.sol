// SPDX-License-Identifier:MIT
pragma solidity 0.8.24;

interface IOwnmaliCompliance {
    event TokenBound(address token_);
    event TokenUnbound(address token_);
    event ModuleAdded(address module_);
    event ModuleRemoved(address module_);
    event ModuleInteraction(address module_, bytes4 selector_);

    function bindToken(address token_) external;
    function unbindToken(address token_) external;
    function addModule(address module_) external;
    function removeModule(address module_) external;
    function transferred(address from_, address to_, uint256 value_) external;
    function created(address to_, uint256 value_) external;
    function destroyed(address from_, uint256 value_) external;
    function callModuleFunction(bytes calldata callData_, address module_) external;
    function canTransfer(address from_, address to_, uint256 value_) external view returns (bool);
    function isModuleBound(address module_) external view returns (bool);
    function getModules() external view returns (address[] memory);
    function getTokenBound() external view returns (address);
}
