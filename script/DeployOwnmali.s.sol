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

contract DeployOwnmaliScript is Script {
    // Contract instances - Implementation contracts
    OwnmaliAssetFactory public assetFactoryImpl;
    OwnmaliRegistry public registryImpl;
    OwnmaliAsset public assetImpl;
    OwnmaliAssetManager public assetManagerImpl;
    OwnmaliOrderManager public orderManagerImpl;
    OwnmaliSPV public spvImpl;
    OwnmaliDAO public daoImpl;
    OwnmaliFinancialLedger public financialLedgerImpl;

    // Proxy instances
    ERC1967Proxy public registryProxy;
    ERC1967Proxy public assetFactoryProxy;
    ERC1967Proxy public daoProxy;
    ERC1967Proxy public financialLedgerProxy;
    ERC1967Proxy public spvProxy;

    // Mock compliance contracts for testing (would be replaced with real ones in production)
    MockIdentityRegistry public identityRegistry;
    MockModularCompliance public compliance;
    MockClaimIssuerRegistry public issuerRegistry;
    MockClaimRegistry public claimRegistry;

    // Deployment parameters
    address public deployer;
    address public admin;

    // Network configuration
    uint256 public constant CHAIN_ID = 51; // XDC Apothem testnet
    string public constant RPC_URL = "https://xdc-testnet.network";

    // Sample SPV configuration
    string public constant SAMPLE_SPV_ID = "SPV_OWNMALI_001";
    string public constant SAMPLE_ASSET_NAME = "Ownmali Real Estate Token";
    string public constant COUNTRY = "IN";
    uint256 public constant DAO_TOKEN_SUPPLY = 100000;
    uint256 public constant DAO_PROPOSAL_THRESHOLD = 10; // 10% threshold for proposals
    uint256 public constant DAO_VOTING_PERIOD = 50;
    uint256 public constant DAO_VOTING_DELAY = 50;

    function run() external {
        // Get deployer from private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        deployer = vm.rememberKey(deployerPrivateKey);
        
        // Set admin (can be same as deployer or different address)
        admin = vm.envOr("ADMIN_ADDRESS", deployer);

        console.log("Deployer:", deployer);
        console.log("Admin:", admin);
        console.log("Deploying Ownmali Protocol to network...");

        vm.startBroadcast(deployer);

        // 1. Deploy mock compliance contracts (for testnet)
        console.log("Deploying mock compliance contracts...");
        identityRegistry = new MockIdentityRegistry();
        compliance = new MockModularCompliance();
        issuerRegistry = new MockClaimIssuerRegistry();
        claimRegistry = new MockClaimRegistry();

        // 2. Deploy implementation contracts
        console.log("Deploying implementation contracts...");
        registryImpl = new OwnmaliRegistry();
        assetImpl = new OwnmaliAsset();
        assetManagerImpl = new OwnmaliAssetManager();
        orderManagerImpl = new OwnmaliOrderManager();
        spvImpl = new OwnmaliSPV();
        daoImpl = new OwnmaliDAO();
        financialLedgerImpl = new OwnmaliFinancialLedger();
        assetFactoryImpl = new OwnmaliAssetFactory();

        // 3. Deploy and initialize Registry proxy
        console.log("Deploying and initializing Registry proxy...");
        bytes memory registryInitData = abi.encodeWithSignature("initialize()");
        registryProxy = new ERC1967Proxy(address(registryImpl), registryInitData);

        // 4. Deploy and initialize FinancialLedger proxy
        console.log("Deploying and initializing FinancialLedger proxy...");
        bytes memory ledgerInitData = abi.encodeWithSignature("initialize(address)", admin);
        financialLedgerProxy = new ERC1967Proxy(address(financialLedgerImpl), ledgerInitData);

        // 5. Deploy and initialize DAO proxy (temporary initialization, will be updated)
        console.log("Deploying and initializing DAO proxy...");
        bytes memory daoInitData = abi.encodeWithSignature(
            "initialize(address,address,uint48,uint256,uint256,uint256)",
            address(0), // SPV address - will be set later
            admin,
            uint48(DAO_VOTING_PERIOD), // period
            DAO_TOKEN_SUPPLY, // minTokens
            DAO_PROPOSAL_THRESHOLD, // thresholdPct
            50 // quorumPct
        );
        daoProxy = new ERC1967Proxy(address(daoImpl), daoInitData);

        // 6. Deploy and initialize SPV proxy
        console.log("Deploying and initializing SPV proxy...");
        bytes memory spvInitData = abi.encodeWithSignature(
            "initialize(string,address,address,address,address,address)",
            SAMPLE_SPV_ID,
            address(daoProxy),
            address(financialLedgerProxy),
            address(registryProxy),
            address(assetImpl),
            admin
        );
        spvProxy = new ERC1967Proxy(address(spvImpl), spvInitData);

        // 7. Deploy and initialize AssetFactory proxy
        console.log("Deploying and initializing AssetFactory proxy...");
        bytes memory factoryInitData = abi.encodeWithSignature(
            "initialize(address,address,address,address,address)",
            address(registryProxy),
            address(assetImpl),
            address(assetManagerImpl),
            address(orderManagerImpl),
            admin
        );
        assetFactoryProxy = new ERC1967Proxy(address(assetFactoryImpl), factoryInitData);

        // 8. Register sample SPV in registry
        console.log("Registering sample SPV...");
        bytes32 spvIdHash = keccak256(bytes(SAMPLE_SPV_ID));
        bytes32 metaCID = keccak256("QmSampleMetadata");
        OwnmaliRegistry(address(registryProxy)).registerSPV(
            spvIdHash, 
            SAMPLE_ASSET_NAME, 
            true, 
            COUNTRY, 
            metaCID
        );

        // 9. Set SPV address in factory
        console.log("Setting SPV address in factory...");
        OwnmaliAssetFactory(address(assetFactoryProxy)).setSPVAddress(spvIdHash, address(spvProxy));

        // 10. Set up mock compliance for testing
        console.log("Setting up mock compliance...");
        identityRegistry.setVerified(admin, true);
        identityRegistry.setVerified(deployer, true);
        issuerRegistry.setTrustedIssuer(admin, true);

        vm.stopBroadcast();

        // Log deployment summary
        console.log("\n=== OWNMALI DEPLOYMENT SUMMARY ===");
        console.log("Network: XDC Apothem Testnet");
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
        console.log("OwnmaliAssetFactory (impl):", address(assetFactoryImpl));
        console.log();
        
        console.log("=== PROXY CONTRACTS (MAIN ADDRESSES TO USE) ===");
        console.log("OwnmaliRegistry (proxy):", address(registryProxy));
        console.log("OwnmaliAssetFactory (proxy):", address(assetFactoryProxy));
        console.log("OwnmaliDAO (proxy):", address(daoProxy));
        console.log("OwnmaliFinancialLedger (proxy):", address(financialLedgerProxy));
        console.log("OwnmaliSPV (proxy):", address(spvProxy));
        console.log();
        
        console.log("=== MOCK COMPLIANCE CONTRACTS (TESTNET ONLY) ===");
        console.log("MockIdentityRegistry:", address(identityRegistry));
        console.log("MockModularCompliance:", address(compliance));
        console.log("MockClaimIssuerRegistry:", address(issuerRegistry));
        console.log("MockClaimRegistry:", address(claimRegistry));
        console.log();
        
        console.log("=== CONFIGURATION ===");
        console.log("Sample SPV ID:", SAMPLE_SPV_ID);
        console.log("Sample SPV ID Hash:", vm.toString(spvIdHash));
        console.log("Country:", COUNTRY);
        console.log();
        
        console.log("=== NEXT STEPS ===");
        console.log("1. Use AssetFactory to deploy new assets via prepareDeploy() and executeDeploy()");
        console.log("2. Verify addresses on block explorer if needed");
        console.log("3. Set up proper compliance contracts for production use");
        console.log("4. Configure additional SPVs as needed");
    }
}

// Mock contracts for testing (these would be replaced with real implementations in production)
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