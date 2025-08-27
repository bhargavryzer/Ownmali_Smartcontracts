// SPDX-License-Identifier:MIT
pragma solidity 0.8.24;

import "@onchain-id/solidity/contracts/interface/IIdentity.sol";
import "./ITrustedIssuersRegistry.sol";
import "./IClaimTopicsRegistry.sol";
import "./IIdentityRegistryStorage.sol";

interface IOwnmaliIdentityRegistry {
    event IdentityRegistered(address indexed user, uint16 indexed country);
    event IdentityRemoved(address indexed user);
    event IdentityUpdated(address indexed user, IIdentity indexed identity);

    function initialize() external;

    function registerIdentity(address user_, IIdentity identity_, uint16[] calldata countries_) external;

    function batchRegisterIdentity(
        address[] calldata users_,
        IIdentity[] calldata identities_,
        uint16[] calldata countries_
    ) external;

    function updateIdentity(address user_, IIdentity identity_) external;
    function deleteIdentity(address user_) external;
    function updateCountry(address user_, uint16 country_) external;

    function isVerified(address user_) external view returns (bool);
    function contains(address wallet_) external view returns (bool);
    function investorCountry(address wallet_) external view returns (uint16);

    function identity(address) external pure returns (IIdentity);
    function issuersRegistry() external pure returns (ITrustedIssuersRegistry);
    function topicsRegistry() external pure returns (IClaimTopicsRegistry);
    function identityStorage() external pure returns (IIdentityRegistryStorage);

    function setIdentityRegistryStorage(address) external;
    function setClaimTopicsRegistry(address) external;
    function setTrustedIssuersRegistry(address) external;
    function transferOwnershipOnIdentityRegistryContract(address newOwner_) external;
}
