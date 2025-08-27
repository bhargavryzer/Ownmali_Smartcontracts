// SPDX-License-Identifier: GPL-3.0
pragma solidity 0.8.24;

/* ────────── OpenZeppelin (upgrade-safe) ────────── */
import "@openzeppelin/contracts-upgradeable/access/Ownable2StepUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/* ────────── Tokeny ERC-3643 interfaces ────────── */
import "./interfaces/IModularCompliance.sol";
import "./interfaces/IModule.sol";
import "./modules/MCStorage.sol";

/**
 * @title ModularCompliance
 * @notice ERC-3643 modular compliance engine
 * @dev   Upgradeable, owner-controlled, gas-optimised
 */
contract ModularCompliance is IModularCompliance, Initializable, Ownable2StepUpgradeable, MCStorage {
    /* ------------- CONSTANTS ------------- */
    uint256 private constant _MAX_MODULES = 25;

    /* ------------- INITIALIZER ------------- */
    /// @custom:oz-upgrades-validate-init
    function init() external initializer {
        __Ownable2Step_init();
    }

    /* ------------- MODIFIERS ------------- */
    modifier onlyToken() {
        require(msg.sender == _tokenBound, "Not token");
        _;
    }

    /* ------------- TOKEN BINDING ------------- */
    function bindToken(address token_) external override {
        require(owner() == msg.sender || (_tokenBound == address(0) && msg.sender == token_), "Bind rejected");
        require(token_ != address(0), "Zero token");
        _tokenBound = token_;
        emit TokenBound(token_);
    }

    function unbindToken(address token_) external override {
        require(owner() == msg.sender || msg.sender == token_, "Unbind rejected");
        require(token_ == _tokenBound, "Not bound");
        _tokenBound = address(0);
        emit TokenUnbound(token_);
    }

    /* ------------- MODULE MANAGEMENT ------------- */
    function addModule(address module_) external override onlyOwner {
        require(module_ != address(0), "Zero module");
        require(!_moduleBound[module_], "Already bound");
        require(_modules.length < _MAX_MODULES, "Too many");

        IModule m = IModule(module_);
        if (!m.isPlugAndPlay()) {
            require(m.canComplianceBind(address(this)), "Cannot bind");
        }

        m.bindCompliance(address(this));
        _modules.push(module_);
        _moduleBound[module_] = true;
        emit ModuleAdded(module_);
    }

    function removeModule(address module_) external override onlyOwner {
        require(module_ != address(0), "Zero module");
        require(_moduleBound[module_], "Not bound");

        uint256 len = _modules.length;
        for (uint256 i; i < len;) {
            if (_modules[i] == module_) {
                IModule(module_).unbindCompliance(address(this));
                _modules[i] = _modules[len - 1];
                _modules.pop();
                _moduleBound[module_] = false;
                emit ModuleRemoved(module_);
                break;
            }
            unchecked {
                ++i;
            }
        }
    }

    /* ------------- TOKEN CALLBACKS ------------- */
    function transferred(address from_, address to_, uint256 value_) external override onlyToken {
        require(from_ != address(0) && to_ != address(0), "Zero addr");
        require(value_ != 0, "Zero value");

        uint256 len = _modules.length;
        address self = address(this);
        for (uint256 i; i < len;) {
            IModule(_modules[i]).moduleTransferAction(from_, to_, value_);
            unchecked {
                ++i;
            }
        }
    }

    function created(address to_, uint256 value_) external override onlyToken {
        require(to_ != address(0), "Zero addr");
        require(value_ != 0, "Zero value");

        uint256 len = _modules.length;
        for (uint256 i; i < len;) {
            IModule(_modules[i]).moduleMintAction(to_, value_);
            unchecked {
                ++i;
            }
        }
    }

    function destroyed(address from_, uint256 value_) external override onlyToken {
        require(from_ != address(0), "Zero addr");
        require(value_ != 0, "Zero value");

        uint256 len = _modules.length;
        for (uint256 i; i < len;) {
            IModule(_modules[i]).moduleBurnAction(from_, value_);
            unchecked {
                ++i;
            }
        }
    }

    /* ------------- MODULE INTERACTION ------------- */
    function callModuleFunction(bytes calldata callData_, address module_) external override onlyOwner {
        require(_moduleBound[module_], "Not bound");

        assembly {
            let ptr := mload(0x40)
            calldatacopy(ptr, callData_.offset, callData_.length)
            if iszero(call(gas(), module_, 0, ptr, callData_.length, 0, 0)) {
                returndatacopy(0, 0, returndatasize())
                revert(0, returndatasize())
            }
        }
        emit ModuleInteraction(module_, _selector(callData_));
    }

    /* ------------- VIEW HELPERS ------------- */
    function canTransfer(address from_, address to_, uint256 value_) external view override returns (bool) {
        uint256 len = _modules.length;
        address self = address(this);
        for (uint256 i; i < len;) {
            if (!IModule(_modules[i]).moduleCheck(from_, to_, value_, self)) {
                return false;
            }
            unchecked {
                ++i;
            }
        }
        return true;
    }

    function isModuleBound(address module_) external view override returns (bool) {
        return _moduleBound[module_];
    }

    function getModules() external view override returns (address[] memory) {
        return _modules;
    }

    function getTokenBound() external view override returns (address) {
        return _tokenBound;
    }

    /* ------------- INTERNAL ------------- */
    function _selector(bytes calldata _data) internal pure returns (bytes4 sel_) {
        if (_data.length >= 4) {
            assembly {
                sel_ := calldataload(_data.offset)
            }
        }
    }
}
