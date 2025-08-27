//SPDX-License-Identifier:MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {OwnmaliAssetFactory} from "../src/Ownmali_Asset_Factory.sol";
import {OwnmaliRegistry} from "../src/Ownmali_Registry.sol";
import {OwnmaliAsset} from "../src/Ownmali_Asset.sol";
import {OwnmaliAssetManager} from "../src/Ownmali_AssetManager.sol";
import {OwnmaliOrderManager} from "../src/Ownmali_OrderManager.sol";
import {OwnmaliSPV} from "../src/Ownmali_SPV.sol";
import {OwnmaliDAO} from "../src/Ownmali_DAO.sol";
import {OwnmaliFinancialLedger} from "../src/Ownmali_FinancialLedger.sol";

import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract MockIdentityRegistry {
    mapping(address => bool) public verified;

    function isVerified(address account) external view returns (bool) {
        return verified[account];
    }

    function setVerified(address account, bool status) external {
        verified[account] = status;
    }
}

contract MockModularCompliance {
    mapping(address => bool) public boundTokens;

    function bindToken(address token) external {
        boundTokens[token] = true;
    }

    function canTransfer(address, address, uint256) external pure returns (bool) {
        return true;
    }

    function transferred(address, address, uint256) external pure {
        // No-op for testing
    }
}

contract MockClaimIssuerRegistry {
    mapping(address => bool) public trustedIssuers;

    function isTrustedIssuer(address issuer) external view returns (bool) {
        return true;
    }

    function setTrustedIssuer(address issuer, bool trusted) external {
        trustedIssuers[issuer] = trusted;
    }
}

contract MockClaimRegistry {
    mapping(address => mapping(uint256 => bool)) public claims;

    function hasClaim(address account, uint256 claimType) external view returns (bool) {
        return true;
    }

    function setClaim(address account, uint256 claimType, bool hasVerifiedClaim) external {
        claims[account][claimType] = hasVerifiedClaim;
    }
}

contract MockValidationLibrary {
    // Static functions for testing - in reality this would be a library
    function validateAddress(address addr, string memory name) external pure {
        require(addr != address(0), string(abi.encodePacked(name, " cannot be zero")));
    }

    function validateBytes32(bytes32 value, string memory name) external pure {
        require(value != bytes32(0), string(abi.encodePacked(name, " cannot be zero")));
    }

    function validateAmount(uint256 amount, string memory name) external pure {
        require(amount > 0, string(abi.encodePacked(name, " must be positive")));
    }
}

contract OwnmaliAssetFactoryTest is Test {
    OwnmaliAssetFactory public factory;
    OwnmaliRegistry public registry;
    OwnmaliAsset public ownmaliAsset;
    OwnmaliAssetManager public ownmaliAssetManager;
    OwnmaliOrderManager public ownmaliOrderManager;
    OwnmaliSPV public ownmaliSPV;
    OwnmaliDAO public ownmaliDAO;
    OwnmaliFinancialLedger public ownmaliFinancialLedger;

    MockIdentityRegistry public identityRegistry;
    MockModularCompliance public compliance;
    MockClaimIssuerRegistry public issuerRegistry;
    MockClaimRegistry public claimRegistry;

    address public admin = address(0x1);
    address public user = address(0x2);
    address public assetOwner = address(0x3);
    address public dao = address(0x4);
    address public ledger = address(0x5);
    address public investor = makeAddr("INVESTOR");

    string public constant SPV_ID = "SPV_001";
    string public constant ASSET_NAME = "Test Real Estate";
    string public constant ASSET_SYMBOL = "TRE";
    string public constant COUNTRY = "IN";
    uint8 public constant DECIMALS = 18;
    uint256 public constant MAX_SUPPLY = 1000000 * 10 ** 18;
    bytes32 public constant ASSET_ID = keccak256("asset_001");
    bytes32 public constant META_CID = keccak256("QmTest");
    bytes32 public spvIdHash = keccak256(bytes(SPV_ID));

    function setUp() public {
        vm.startPrank(admin);

        identityRegistry = new MockIdentityRegistry();
        compliance = new MockModularCompliance();
        issuerRegistry = new MockClaimIssuerRegistry();
        claimRegistry = new MockClaimRegistry();

        registry = new OwnmaliRegistry();
        registry.initialize();
        registry.registerSPV(spvIdHash, ASSET_NAME, true, COUNTRY, keccak256("meta"));

        ownmaliAsset = new OwnmaliAsset();

        ownmaliAssetManager = new OwnmaliAssetManager();
        ownmaliOrderManager = new OwnmaliOrderManager();

        ownmaliDAO = new OwnmaliDAO();
        ownmaliDAO.initialize(address(ownmaliSPV), admin, 100000, 1000000000000, 50, 50);

        ownmaliFinancialLedger = new OwnmaliFinancialLedger();
        ownmaliFinancialLedger.initialize(admin);

        ownmaliSPV = new OwnmaliSPV();
        ownmaliSPV.initialize(
            SPV_ID,
            address(ownmaliDAO),
            address(ownmaliFinancialLedger),
            address(registry),
            address(ownmaliAsset),
            admin
        );

        factory = new OwnmaliAssetFactory();
        factory.initialize(
            address(registry), address(ownmaliAsset), address(ownmaliAssetManager), address(ownmaliOrderManager), admin
        );

        factory.setSPVAddress(spvIdHash, address(ownmaliSPV));
        // ownmaliOrderManager.initialize(address(ownmaliAsset), address(ownmaliAssetManager), assetOwner, admin);
        // ownmaliAssetManager.initialize(admin, address(ownmaliSPV),spvIdHash, ASSET_ID, assetOwner,address(ownmaliAsset));

        vm.stopPrank();
        vm.startPrank(assetOwner);
        ownmaliAsset.setIdentityRegistry(address(identityRegistry));
        ownmaliAsset.setCompliance(address(compliance));
        
        vm.stopPrank();

    }

    function testExecuteDeploySuccess() public {
        // First prepare
        vm.startPrank(admin);
        factory.prepareDeploy(SPV_ID, ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_ID, META_CID);

        factory.executeDeploy(
            address(identityRegistry),
            address(compliance),
            address(issuerRegistry),
            address(claimRegistry),
            address(ownmaliSPV),
            assetOwner
        );

        // Verify assets were registered
        address[] memory assets = factory.getAssetsOfSPV(spvIdHash);
        assertEq(assets.length, 1);
        assertEq(factory.spvOfAsset(assets[0]), spvIdHash);

        // Verify SPV was updated
        assertEq(ownmaliSPV.assetTokenContract(), assets[0]);
        vm.stopPrank();
    }

    modifier initialize_Asset_AssetMngr_OrderMngr() {
        vm.startPrank(admin);
        factory.prepareDeploy(SPV_ID, ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_ID, META_CID);

        factory.executeDeploy(
            address(identityRegistry),
            address(compliance),
            address(issuerRegistry),
            address(claimRegistry),
            address(ownmaliSPV),
            assetOwner
        );

        // Get the deployed proxy addresses and update the test variables
        address[] memory assets = factory.getAssetsOfSPV(spvIdHash);
        address asset = assets[0];
        ownmaliAsset = OwnmaliAsset(asset);
        ownmaliAssetManager = OwnmaliAssetManager(factory.assetManagerOf(asset));
        ownmaliOrderManager = OwnmaliOrderManager(factory.orderManagerOf(asset));

        // Bind token to compliance module
        compliance.bindToken(asset);
        _;
    }

    function testcreateOrder() public initialize_Asset_AssetMngr_OrderMngr {
        // Set up identity verifications first
        identityRegistry.setVerified(assetOwner, true);  // Verify asset owner
        identityRegistry.setVerified(investor, true);    // Verify investor

        // Switch to asset owner to approve tokens
        vm.startPrank(assetOwner);
        
        // Ensure asset owner has tokens
        assertEq(ownmaliAsset.balanceOf(assetOwner), MAX_SUPPLY, "Asset owner should have the max supply");
        
        // Approve asset manager to transfer tokens
        ownmaliAsset.approve(address(ownmaliAssetManager), MAX_SUPPLY);
        vm.stopPrank();

        // Switch to admin to create and complete order
        vm.startPrank(admin);
        uint256 orderId = ownmaliOrderManager.createOrder(investor, MAX_SUPPLY);
        assertGt(orderId, 0, "Order ID should be positive");

        // Complete the order
        ownmaliOrderManager.completeOrder(orderId);

        // Verify transfer
        assertEq(ownmaliAsset.balanceOf(investor), MAX_SUPPLY, "Investor should have received tokens");
        assertEq(ownmaliAsset.balanceOf(assetOwner), 0, "Asset owner should have zero tokens");

        vm.stopPrank();

    }

    function testInitialization() public {
        assertEq(address(factory.registry()), address(registry));
        assertEq(factory.assetImpl(), address(ownmaliAsset));
        assertEq(factory.assetMgrImpl(), address(ownmaliAssetManager));
        assertEq(factory.orderMgrImpl(), address(ownmaliOrderManager));
        assertTrue(factory.hasRole(factory.DEFAULT_ADMIN_ROLE(), admin));
    }

    function testInitializationWithZeroAddresses() public {
        OwnmaliAssetFactory newFactory = new OwnmaliAssetFactory();

        vm.expectRevert();
        newFactory.initialize(
            address(0), // zero registry
            address(ownmaliAsset),
            address(ownmaliAssetManager),
            address(ownmaliOrderManager),
            admin
        );
    }

    function testCannotInitializeTwice() public {
        vm.expectRevert();
        factory.initialize(
            address(registry), address(ownmaliAsset), address(ownmaliAssetManager), address(ownmaliOrderManager), admin
        );
    }

    function testPrepareDeploy() public {
        factory.prepareDeploy(SPV_ID, ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_ID, META_CID);
    }

    function testPrepareDeployWhenPaused() public {
        vm.prank(admin);
        factory.pause();

        vm.expectRevert();
        factory.prepareDeploy(SPV_ID, ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_ID, META_CID);
    }
}
