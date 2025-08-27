// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IClaimIssuerRegistry {
    function isTrustedIssuer(address issuer) external view returns (bool);
}
