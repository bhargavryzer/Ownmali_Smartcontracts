// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

// Core contracts
import {OwnmaliAssetFactory} from "../src/Ownmali_Asset_Factory.sol";
import {OwnmaliRegistry} from "../src/Ownmali_Registry.sol";
import {OwnmaliAsset} from "../src/Ownmali_Asset.sol";
import {OwnmaliAssetManager} from "../src/Ownmali_AssetManager.sol";
import {OwnmaliOrderManager} from "../src/Ownmali_OrderManager.sol";
import {OwnmaliSPV} from "../src/Ownmali_SPV.sol";
import {OwnmaliDAO} from "../src/Ownmali_DAO.sol";
import {OwnmaliFinancialLedger} from "../src/Ownmali_FinancialLedger.sol";
import {OwnmaliSPVFactory} from "../src/Ownmali_SPV_Factory.sol";

contract DeployOwnmaliScript is Script {
    // Implementation contracts
    OwnmaliAssetFactory public assetFactoryImpl;
    OwnmaliRegistry public registryImpl;
    OwnmaliAsset public assetImpl;
    OwnmaliAssetManager public assetManagerImpl;
    OwnmaliOrderManager public orderManagerImpl;
    OwnmaliSPV public spvImpl;
    OwnmaliDAO public daoImpl;
    OwnmaliFinancialLedger public financialLedgerImpl;
    OwnmaliSPVFactory public spvFactoryImpl;

    // Proxy contracts (main addresses to use)
    OwnmaliRegistry public registry;
    OwnmaliAssetFactory public assetFactory;
    OwnmaliSPVFactory public spvFactory;

    // Mock compliance contracts for testing
    MockIdentityRegistry public identityRegistry;
    MockModularCompliance public compliance;
    MockClaimIssuerRegistry public issuerRegistry;
    MockClaimRegistry public claimRegistry;

    // Deployment parameters
    address public deployer;
    address public admin;

    // Test configuration - matches the test contract
    string public constant SPV_ID = "SPV_001";
    string public constant ASSET_NAME = "Test Real Estate";
    string public constant ASSET_SYMBOL = "TRE";
    string public constant COUNTRY = "IN";
    uint8 public constant DECIMALS = 18;
    uint256 public constant MAX_SUPPLY = 1000000 * 10 ** 18;
    bytes32 public constant ASSET_ID = keccak256("asset_001");
    bytes32 public constant META_CID = keccak256("QmTest");

    // Additional addresses for testing
    address public assetOwner;
    address public investor;

    function run() external {
        // Get deployment configuration
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        deployer = vm.rememberKey(deployerPrivateKey);
        admin = vm.envOr("ADMIN_ADDRESS", deployer);
        
        // Create test addresses
        assetOwner = makeAddr("ASSET_OWNER");
        investor = makeAddr("INVESTOR");

        console.log("=== OWNMALI DEPLOYMENT STARTING ===");
        console.log("Deployer:", deployer);
        console.log("Admin:", admin);
        console.log("Asset Owner:", assetOwner);
        console.log("Investor:", investor);

        vm.startBroadcast(deployer);

            // Step 1: Deploy mock compliance contracts
            _deployMockContracts();

            // Step 2: Deploy implementation contracts
            _deployImplementations();

            // Step 3: Deploy and initialize core proxies
            _deployAndInitializeCore();

            // Step 4: Deploy and initialize SPV Factory
            _deployAndInitializeSPVFactory();

            // Step 5: Deploy and initialize Asset Factory
            _deployAndInitializeAssetFactory();

            // Step 6: Set up relationships between contracts
            _setupContractRelationships();

            // Step 7: Verification tests (similar to the test contract)
            _runVerificationTests();

            console.log("=== DEPLOYMENT COMPLETED SUCCESSFULLY ===");


        vm.stopBroadcast();

        // Print deployment summary
        _printDeploymentSummary();
    }

    function _deployMockContracts() internal {
        console.log("Step 1: Deploying mock compliance contracts...");
        
        identityRegistry = new MockIdentityRegistry();
        compliance = new MockModularCompliance();
        issuerRegistry = new MockClaimIssuerRegistry();
        claimRegistry = new MockClaimRegistry();

        // Set up initial verifications
        identityRegistry.setVerified(admin, true);
        identityRegistry.setVerified(deployer, true);
        identityRegistry.setVerified(assetOwner, true);
        identityRegistry.setVerified(investor, true);
        
        issuerRegistry.setTrustedIssuer(admin, true);

        console.log("Mock contracts deployed successfully");
    }

    function _deployImplementations() internal {
        console.log("Step 2: Deploying implementation contracts...");
        
        registryImpl = new OwnmaliRegistry();
        assetImpl = new OwnmaliAsset();
        assetManagerImpl = new OwnmaliAssetManager();
        orderManagerImpl = new OwnmaliOrderManager();
        spvImpl = new OwnmaliSPV();
        daoImpl = new OwnmaliDAO();
        financialLedgerImpl = new OwnmaliFinancialLedger();
        spvFactoryImpl = new OwnmaliSPVFactory();
        assetFactoryImpl = new OwnmaliAssetFactory();

        console.log("Implementation contracts deployed successfully");
    }

    function _deployAndInitializeCore() internal {
        console.log("Step 3: Deploying and initializing core proxies...");
        
        // Deploy Registry proxy
        bytes memory registryInitData = abi.encodeWithSignature("initialize()");
        ERC1967Proxy registryProxy = new ERC1967Proxy(address(registryImpl), registryInitData);
        registry = OwnmaliRegistry(address(registryProxy));

        // Verify Registry initialization
        require(address(registry) != address(0), "Registry proxy deployment failed");
        
        console.log("Core proxies deployed and initialized successfully");
    }

    function _deployAndInitializeSPVFactory() internal {
        console.log("Step 4: Deploying and initializing SPV Factory...");
        
        bytes memory spvFactoryInitData = abi.encodeWithSignature(
            "initialize(address,address,address,address,address)",
            address(registry),
            address(spvImpl),
            address(daoImpl),
            address(financialLedgerImpl),
            admin
        );
        
        ERC1967Proxy spvFactoryProxy = new ERC1967Proxy(address(spvFactoryImpl), spvFactoryInitData);
        spvFactory = OwnmaliSPVFactory(address(spvFactoryProxy));

        // Verify SPV Factory initialization
        require(address(spvFactory) != address(0), "SPV Factory proxy deployment failed");
        require(address(spvFactory.registry()) == address(registry), "SPV Factory registry not set correctly");

        console.log("SPV Factory deployed and initialized successfully");
    }

    function _deployAndInitializeAssetFactory() internal {
        console.log("Step 5: Deploying and initializing Asset Factory...");
        
        bytes memory assetFactoryInitData = abi.encodeWithSignature(
            "initialize(address,address,address,address,address)",
            address(registry),
            address(assetImpl),
            address(assetManagerImpl),
            address(orderManagerImpl),
            admin
        );
        
        ERC1967Proxy assetFactoryProxy = new ERC1967Proxy(address(assetFactoryImpl), assetFactoryInitData);
        assetFactory = OwnmaliAssetFactory(address(assetFactoryProxy));

        // Verify Asset Factory initialization
        require(address(assetFactory) != address(0), "Asset Factory proxy deployment failed");
        require(address(assetFactory.registry()) == address(registry), "Asset Factory registry not set correctly");
        require(assetFactory.assetImpl() == address(assetImpl), "Asset implementation not set correctly");

        console.log("Asset Factory deployed and initialized successfully");
    }

    function _setupContractRelationships() internal {
        console.log("Step 6: Setting up contract relationships...");
        
        // Deploy sample SPV through SPV Factory (similar to test setUp)
        spvFactory.deploySPV(SPV_ID, ASSET_NAME, admin, META_CID);
        
        // Get the deployed SPV address
        bytes32 spvIdHash = keccak256(bytes(SPV_ID));
        address spvAddress = spvFactory.spvOf(spvIdHash);
        require(spvAddress != address(0), "SPV deployment failed");
        
        // Set SPV address in Asset Factory (similar to test setUp)
        assetFactory.setSPVAddress(spvIdHash, spvAddress);
        
        console.log("Contract relationships set up successfully");
        console.log("SPV Address:", spvAddress);
    }

    function _runVerificationTests() internal view {
        console.log("Step 7: Running verification tests...");
        
        // Test Registry initialization
        require(address(registry) != address(0), "Registry not initialized");
        
        // Test Asset Factory initialization (similar to testInitialization)
        require(address(assetFactory.registry()) == address(registry), "Asset Factory registry mismatch");
        require(assetFactory.assetImpl() == address(assetImpl), "Asset implementation mismatch");
        require(assetFactory.assetMgrImpl() == address(assetManagerImpl), "Asset Manager implementation mismatch");
        require(assetFactory.orderMgrImpl() == address(orderManagerImpl), "Order Manager implementation mismatch");
        require(assetFactory.hasRole(assetFactory.DEFAULT_ADMIN_ROLE(), admin), "Admin role not set");
        
        // Test SPV Factory initialization
        require(address(spvFactory.registry()) == address(registry), "SPV Factory registry mismatch");
        
        // Test SPV deployment
        bytes32 spvIdHash = keccak256(bytes(SPV_ID));
        address spvAddress = spvFactory.spvOf(spvIdHash);
        require(spvAddress != address(0), "SPV not deployed");
        
        console.log("All verification tests passed");
    }

    function _printDeploymentSummary() internal view {
        console.log("\n=== OWNMALI DEPLOYMENT SUMMARY ===");
        console.log("Network: Current Network");
        console.log("Deployer:", deployer);
        console.log("Admin:", admin);
        console.log();
        
        console.log("=== IMPLEMENTATION CONTRACTS ===");
        console.log("OwnmaliRegistry (impl):", address(registryImpl));
        console.log("OwnmaliAsset (impl):", address(assetImpl));
        console.log("OwnmaliAssetManager (impl):", address(assetManagerImpl));
        console.log("OwnmaliOrderManager (impl):", address(orderManagerImpl));
        console.log("OwnmaliSPV (impl):", address(spvImpl));
        console.log("OwnmaliDAO (impl):", address(daoImpl));
        console.log("OwnmaliFinancialLedger (impl):", address(financialLedgerImpl));
        console.log("OwnmaliSPVFactory (impl):", address(spvFactoryImpl));
        console.log("OwnmaliAssetFactory (impl):", address(assetFactoryImpl));
        console.log();
        
        console.log("=== PROXY CONTRACTS (MAIN ADDRESSES TO USE) ===");
        console.log("OwnmaliRegistry (proxy):", address(registry));
        console.log("OwnmaliAssetFactory (proxy):", address(assetFactory));
        console.log("OwnmaliSPVFactory (proxy):", address(spvFactory));
        console.log();
        
        console.log("=== MOCK COMPLIANCE CONTRACTS (TESTNET ONLY) ===");
        console.log("MockIdentityRegistry:", address(identityRegistry));
        console.log("MockModularCompliance:", address(compliance));
        console.log("MockClaimIssuerRegistry:", address(issuerRegistry));
        console.log("MockClaimRegistry:", address(claimRegistry));
        console.log();
        
        console.log("=== SAMPLE CONFIGURATION ===");
        console.log("SPV ID:", SPV_ID);
        console.log("Asset Name:", ASSET_NAME);
        console.log("Asset Symbol:", ASSET_SYMBOL);
        console.log("Max Supply:", MAX_SUPPLY);
        console.log("SPV ID Hash:", vm.toString(keccak256(bytes(SPV_ID))));
        
        bytes32 spvIdHash = keccak256(bytes(SPV_ID));
        address spvAddress = spvFactory.spvOf(spvIdHash);
        console.log("Deployed SPV Address:", spvAddress);
        console.log();
        
        console.log("=== TEST ADDRESSES ===");
        console.log("Asset Owner:", assetOwner);
        console.log("Investor:", investor);
        console.log();
        
        console.log("=== NEXT STEPS ===");
        console.log("1. Use AssetFactory.prepareDeploy() to prepare asset deployment");
        console.log("2. Use AssetFactory.executeDeploy() to deploy and initialize assets");
        console.log("3. Use OrderManager to create and complete orders");
        console.log("4. Verify all contracts on block explorer");
        console.log("5. Set up proper compliance contracts for production");
        console.log();
        
        console.log("=== USAGE EXAMPLE ===");
        console.log("// Prepare asset deployment");
        console.log("assetFactory.prepareDeploy(");
        console.log('  "', SPV_ID, '",');
        console.log('  "', ASSET_NAME, '",');
        console.log('  "', ASSET_SYMBOL, '",');
        console.log("  ", uint256(DECIMALS), ",");
        console.log("  ", MAX_SUPPLY, ",");
        console.log("  ", vm.toString(ASSET_ID), ",");
        console.log("  ", vm.toString(META_CID));
        console.log(");");
        console.log();
        console.log("// Execute asset deployment");
        console.log("assetFactory.executeDeploy(");
        console.log("  ", address(identityRegistry), ",");
        console.log("  ", address(compliance), ",");
        console.log("  ", address(issuerRegistry), ",");
        console.log("  ", address(claimRegistry), ",");
        console.log("  ", spvAddress, ",");
        console.log("  ", assetOwner);
        console.log(");");
    }

    // Helper function to demonstrate asset deployment (can be called separately)
    function deployTestAsset() external {
        require(address(assetFactory) != address(0), "Asset Factory not deployed");
        
        vm.startBroadcast(deployer);
        
        // Prepare deployment (similar to test)
        assetFactory.prepareDeploy(SPV_ID, ASSET_NAME, ASSET_SYMBOL, DECIMALS, MAX_SUPPLY, ASSET_ID, META_CID);
        
        // Get SPV address
        bytes32 spvIdHash = keccak256(bytes(SPV_ID));
        address spvAddress = spvFactory.spvOf(spvIdHash);
        
        // Execute deployment
        assetFactory.executeDeploy(
            address(identityRegistry),
            address(compliance),
            address(issuerRegistry),
            address(claimRegistry),
            spvAddress,
            assetOwner
        );
        
        // Verify deployment
        address[] memory assets = assetFactory.getAssetsOfSPV(spvIdHash);
        require(assets.length == 1, "Asset not deployed");
        
        console.log("Test asset deployed at:", assets[0]);
        
        vm.stopBroadcast();
    }
}

// Mock contracts for testing (identical to test contract mocks)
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
        return trustedIssuers[issuer];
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