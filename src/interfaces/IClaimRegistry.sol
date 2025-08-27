// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IClaimRegistry {
    function hasClaim(address identity, uint256 claimTopic) external view returns (bool);
}
