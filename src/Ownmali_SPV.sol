// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/* ────────────────────────────── *
 *  Upgradeability & Security     *
 * ────────────────────────────── */
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

contract OwnmaliSPV is Initializable, UUPSUpgradeable, PausableUpgradeable {
    using EnumerableSet for EnumerableSet.AddressSet;

    /* ------------ State ----------- */
    string public spvId;
    address public daoAddress;
    address public registryContract;
    address public financialLedger;
    address public assetTokenContract;
    address public admin;

    EnumerableSet.AddressSet private _investors;

    /* ------------ Events ---------- */
    event SPVInitialized(
        string indexed spvId, address indexed dao, address indexed registry, address ledger, address assetToken
    );
    event InvestorAdded(address indexed investor);
    event InvestorRemoved(address indexed investor);
    event AssetTokenUpdated(address indexed newAssetToken);
    event DAOUpdated(address indexed newDAO);
    event LedgerUpdated(address indexed newLedger);
    event Upgraded(address indexed implementation);

    /* ------------ Modifiers ------- */

    /* ════════════════════════════════════════════════
     *  Initializer
     * ════════════════════════════════════════════════ */
    function initialize(
        string calldata _spvId,
        address _dao,
        address _registry,
        address _ledger,
        address _assetToken,
        address _admin
    ) external initializer {
        __Pausable_init();
        __UUPSUpgradeable_init();

        spvId = _spvId;
        daoAddress = _dao;
        registryContract = _registry;
        financialLedger = _ledger;
        assetTokenContract = _assetToken;
        admin = _admin;

        emit SPVInitialized(_spvId, _dao, _registry, _ledger, _assetToken);
    }

    /* ════════════════════════════════════════════════
     *  Investor Management
     * ════════════════════════════════════════════════ */
    function addInvestor(address investor) external whenNotPaused {
        _investors.add(investor);
        emit InvestorAdded(investor);
    }

    function removeInvestor(address investor) external whenNotPaused {
        _investors.remove(investor);
        emit InvestorRemoved(investor);
    }

    function isInvestor(address account) external view returns (bool) {
        return _investors.contains(account);
    }

    function getInvestors() external view returns (address[] memory) {
        return _investors.values();
    }

    /* ════════════════════════════════════════════════
     *  State Updaters
     * ════════════════════════════════════════════════ */
    function updateAssetToken(address newToken) external whenNotPaused {
        assetTokenContract = newToken;
        emit AssetTokenUpdated(newToken);
    }

    function updateDAO(address newDAO) external whenNotPaused {
        daoAddress = newDAO;
        emit DAOUpdated(newDAO);
    }

    function updateLedger(address newLedger) external whenNotPaused {
        financialLedger = newLedger;
        emit LedgerUpdated(newLedger);
    }

    /* ════════════════════════════════════════════════
     *  Pause Controls
     * ════════════════════════════════════════════════ */
    function pause() external {
        _pause();
    }

    function unpause() external {
        _unpause();
    }

    /* ════════════════════════════════════════════════
     *  UUPS Upgrade Auth
     * ════════════════════════════════════════════════ */
    function _authorizeUpgrade(address newImpl) internal override {
        emit Upgraded(newImpl);
    }

    /* ───── Storage Gap ───── */
    uint256[50] private __gap;
}
