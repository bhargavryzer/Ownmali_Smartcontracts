// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

interface IOwnmaliAsset {
    /* ───── Events ───── */
    event Initialized(bytes32 indexed assetId, address indexed assetOwner);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event ComplianceAdded(address indexed compliance);
    event IdentityRegistryAdded(address indexed registry);
    event Upgraded(address indexed implementation);

    /* ───── View Functions ───── */
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function totalSupply() external view returns (uint256);
    function maxSupply() external view returns (uint256);
    function assetId() external view returns (bytes32);
    function assetOwner() external view returns (address);

    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);

    /* ───── State-Changing Functions ───── */
    function initialize(
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 _maxSupply,
        address _identityRegistry,
        address _compliance,
        address _issuerRegistry,
        address _claimRegistry,
        address _assetOwner
    ) external;

    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);

    function pause() external;
    function unpause() external;
}
