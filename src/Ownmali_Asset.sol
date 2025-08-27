// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/ReentrancyGuardUpgradeable.sol";
import "./interfaces/IModularCompliance.sol";
import "./interfaces/IClaimIssuerRegistry.sol";
import "./interfaces/IClaimRegistry.sol";
import "./interfaces/IToken.sol";
import {OwnmaliToken} from "./project/token/OwnmaliToken.sol";

/// @title OwnmaliAsset (ERC‑3643 Standard)
contract OwnmaliAsset is
    Initializable,
    AccessControlUpgradeable,
    UUPSUpgradeable,
    ReentrancyGuardUpgradeable,
    OwnmaliToken
{
    bytes32 public assetId;
    address public assetOwner;
    IClaimIssuerRegistry public issuerRegistry;
    IClaimRegistry public claimRegistry;

    event Initialized(bytes32 indexed assetId, address indexed assetOwner);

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
    ) external initializer {
        require(_assetOwner != address(0), "Zero owner");
        require(_identityRegistry != address(0), "Zero identity");
        require(_compliance != address(0), "Zero compliance");

        __AccessControl_init();
        __UUPSUpgradeable_init();
        __ReentrancyGuard_init();

        // Initialize parent contracts
        super.init(
            _identityRegistry,
            _compliance,
            _name,
            _symbol,
            _decimals,
            _maxSupply,
            address(this), // factory is this contract
            _assetOwner // project owner is asset owner
        );

        assetOwner = _assetOwner;
        issuerRegistry = IClaimIssuerRegistry(_issuerRegistry);
        claimRegistry = IClaimRegistry(_claimRegistry);

        assetId = keccak256(abi.encodePacked(blockhash(block.number - 1), assetOwner, _name));

        // Grant required roles
        _grantRole(DEFAULT_ADMIN_ROLE, assetOwner);

        // Pre-mint the entire token supply to the asset owner
        require(_maxSupply > 0, "Invalid max supply");
        require(_totalSupply == 0, "Supply exists");

        // Use proper minting function from parent contract
        _mint(assetOwner, _maxSupply);

        emit Initialized(assetId, assetOwner);
    }

    function transfer(address _to, uint256 _amount) public virtual override whenNotPaused nonReentrant returns (bool) {
        _transfer(msg.sender, _to, _amount);
        return true;
    }

    function transferFrom(address _from, address _to, uint256 _amount)
        public
        virtual
        override
        whenNotPaused
        nonReentrant
        returns (bool)
    {
        require(OwnmaliToken(address(this)).identityRegistry().isVerified(_from), "Sender not verified");
        require(OwnmaliToken(address(this)).identityRegistry().isVerified(_to), "Recipient not verified");
        require(claimRegistry.hasClaim(_from, 1) && issuerRegistry.isTrustedIssuer(msg.sender), "Missing claim");
        require(OwnmaliToken(address(this)).compliance().canTransfer(_from, _to, _amount), "Transfer not compliant");

        if (_from != msg.sender) {
            require(allowance(_from, msg.sender) >= _amount, "Allowance exceeded");
            _approve(_from, msg.sender, allowance(_from, msg.sender) - _amount);
        }

        _transfer(_from, _to, _amount);
        OwnmaliToken(address(this)).compliance().transferred(_from, _to, _amount);
        return true;
    }

    function approve(address _spender, uint256 _amount) public virtual override whenNotPaused returns (bool) {
        _approve(msg.sender, _spender, _amount);
        return true;
    }

    function balanceOf(address _account) public view virtual override returns (uint256) {
        return _balances[_account];
    }

    function allowance(address _owner, address _spender) public view virtual override returns (uint256) {
        return _allowances[_owner][_spender];
    }

    function _transfer(address _from, address _to, uint256 _amount) internal virtual override {
        require(_from != address(0), "ERC20: transfer from the zero address");
        require(_to != address(0), "ERC20: transfer to the zero address");

        _beforeTokenTransfer(_from, _to, _amount);

        uint256 fromBalance = _balances[_from];
        require(fromBalance >= _amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[_from] = fromBalance - _amount;
            _balances[_to] += _amount;
        }

        emit Transfer(_from, _to, _amount);

        _afterTokenTransfer(_from, _to, _amount);
    }

    function _approve(address _owner, address _spender, uint256 _amount) internal virtual override {
        require(_owner != address(0), "ERC20: approve from the zero address");
        require(_spender != address(0), "ERC20: approve to the zero address");

        _allowances[_owner][_spender] = _amount;
        emit Approval(_owner, _spender, _amount);
    }

    function _beforeTokenTransfer(address _from, address _to, uint256 _amount) internal virtual override {}

    function _afterTokenTransfer(address _from, address _to, uint256 _amount) internal virtual {}

    function pause() external virtual onlyRole(DEFAULT_ADMIN_ROLE) {
        _tokenPaused = true;
        emit Paused(msg.sender);
    }

    function unpause() external virtual onlyRole(DEFAULT_ADMIN_ROLE) {
        _tokenPaused = false;
        emit Unpaused(msg.sender);
    }

    function paused() public view virtual override returns (bool) {
        return _tokenPaused;
    }

    /* ───── Upgrade Authorization ───── */
    function _authorizeUpgrade(address newImplementation) internal view override onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newImplementation != address(0), "SPV: invalid implementation");
    }

    uint256[48] private __gap;
}
