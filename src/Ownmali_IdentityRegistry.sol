// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "./interfaces/ITrustedIssuersRegistry.sol";
import "./interfaces/IClaimTopicsRegistry.sol";
import "./interfaces/IIdentityRegistryStorage.sol";

/**
 * @title IdentityRegistry
 * @notice Lightweight, upgradeable identity registry for testing
 */
contract IdentityRegistry is Initializable, OwnableUpgradeable {
    /* ----------------------- STORAGE ----------------------- */
    mapping(address => bool) private _verified;
    mapping(address => uint16) private _userCountry;

    /* ----------------------- EVENTS ------------------------ */
    event IdentityRegistered(address indexed user, uint16 indexed country);
    event IdentityRemoved(address indexed user);
    event IdentityUpdated(address indexed user, IIdentity indexed identity);

    /* ----------------------- INITIALIZER ------------------- */
    function initialize() external initializer {
        __Ownable_init(msg.sender);
    }

    /* ----------------------- ADMIN METHODS ----------------- */
    function registerIdentity(address user_, IIdentity identity_, uint16[] calldata countries_) external onlyOwner {
        require(user_ != address(0), "Zero user");
        _verified[user_] = true;
        if (countries_.length != 0) _userCountry[user_] = countries_[0];
        emit IdentityRegistered(user_, countries_.length != 0 ? countries_[0] : 0);
    }

    function batchRegisterIdentity(
        address[] calldata users_,
        IIdentity[] calldata identities_,
        uint16[] calldata countries_
    ) external onlyOwner {
        uint256 len = users_.length;
        require(len == identities_.length && len == countries_.length, "Length mismatch");

        for (uint256 i; i < len;) {
            address user = users_[i];
            require(user != address(0), "Zero user");
            _verified[user] = true;
            _userCountry[user] = countries_[i];
            emit IdentityRegistered(user, countries_[i]);
            unchecked {
                ++i;
            }
        }
    }

    function updateIdentity(address user_, IIdentity identity_) external onlyOwner {
        require(user_ != address(0), "Zero user");
        _verified[user_] = true;
        emit IdentityUpdated(user_, identity_);
    }

    function deleteIdentity(address user_) external onlyOwner {
        require(user_ != address(0), "Zero user");
        delete _verified[user_];
        delete _userCountry[user_];
        emit IdentityRemoved(user_);
    }

    function updateCountry(address user_, uint16 country_) external onlyOwner {
        require(user_ != address(0), "Zero user");
        _userCountry[user_] = country_;
    }

    /* ----------------------- VIEW FUNCTIONS ---------------- */
    function isVerified(address user_) external view returns (bool) {
        return _verified[user_];
    }

    function contains(address wallet_) external view returns (bool) {
        return _verified[wallet_];
    }

    function investorCountry(address wallet_) external view returns (uint16) {
        return _userCountry[wallet_];
    }

    /* ----------------------- STUB RETURNS ------------------ */
    function identity(address) external pure returns (IIdentity) {
        return IIdentity(address(0));
    }

    function issuersRegistry() external pure returns (ITrustedIssuersRegistry) {
        return ITrustedIssuersRegistry(address(0));
    }

    function topicsRegistry() external pure returns (IClaimTopicsRegistry) {
        return IClaimTopicsRegistry(address(0));
    }

    function identityStorage() external pure returns (IIdentityRegistryStorage) {
        return IIdentityRegistryStorage(address(0));
    }

    /* ----------------------- ADMIN STUBS ------------------- */
    function setIdentityRegistryStorage(address) external onlyOwner {}
    function setClaimTopicsRegistry(address) external onlyOwner {}
    function setTrustedIssuersRegistry(address) external onlyOwner {}

    function transferOwnershipOnIdentityRegistryContract(address newOwner_) external onlyOwner {
        _transferOwnership(newOwner_);
    }
}
