import { ethers } from "ethers";
import OwnmaliRegistryABI from "../ABIS/OwnmaliRegistry.json";
import OwnmaliAssetFactoryABI from "../ABIS/OwnmaliAssetFactory.json";
import OwnmaliAssetABI from "../ABIS/OwnmaliAsset.json";
import OwnmaliAssetManagerABI from "../ABIS/OwnmaliAssetManager.json";
import OwnmaliOrderManagerABI from "../ABIS/OwnmaliOrderManager.json";
import OwnmaliSPVABI from "../ABIS/OwnmaliSPV.json";
import OwnmaliDAOABI from "../ABIS/OwnmaliDAO.json";
import OwnmaliFinancialLedgerABI from "../ABIS/OwnmaliFinancialLedger.json";

// Contract Addresses (XDC Apothem Testnet)
export const ADDRESSES = {
  REGISTRY: "0xfe19FCb1649f871D49eb9066bB559EA395A82da8",
  ASSET_FACTORY: "0xEAFaF64aDbc6a626261B4dC5aAED112cC6844bE5",
  DAO: "0x1bfE79c579c72f43D07F5F43878afdBD09a2726a",
  FINANCIAL_LEDGER: "0x9257cB69c5953C7AB87715e4CAb8641954f26ad8",
  SPV: "0xe42eE8C6ca221b582fd8Fb93476DB1c47E08e244",
} as const;

// Types
export interface SPV {
  name: string;
  kyc: boolean;
  country: string;
  metadata: string;
  active: boolean;
}

export interface Asset {
  name: string;
}

export interface Order {
  investor: string;
  amount: ethers.BigNumber;
  status: number; // 0: Pending, 1: Completed, 2: Cancelled
  createdAt: number;
}

export interface Transaction {
  from: string;
  to: string;
  amount: ethers.BigNumber;
  txType: string;
  metadataCID: string;
  referenceId: string;
}

// Main Ownmali SDK Class
export class OwnmaliSDK {
  private provider: ethers.providers.Provider;
  private signer?: ethers.Signer;

  private registry: ethers.Contract;
  private assetFactory: ethers.Contract;
  private dao: ethers.Contract;
  private financialLedger: ethers.Contract;
  private spv: ethers.Contract;

  constructor(provider: ethers.providers.Provider, signer?: ethers.Signer) {
    this.provider = provider;
    this.signer = signer;

    // Initialize contracts
    this.registry = new ethers.Contract(
      ADDRESSES.REGISTRY,
      OwnmaliRegistryABI,
      signer || provider
    );

    this.assetFactory = new ethers.Contract(
      ADDRESSES.ASSET_FACTORY,
      OwnmaliAssetFactoryABI,
      signer || provider
    );

    this.dao = new ethers.Contract(
      ADDRESSES.DAO,
      OwnmaliDAOABI,
      signer || provider
    );

    this.financialLedger = new ethers.Contract(
      ADDRESSES.FINANCIAL_LEDGER,
      OwnmaliFinancialLedgerABI,
      signer || provider
    );

    this.spv = new ethers.Contract(
      ADDRESSES.SPV,
      OwnmaliSPVABI,
      signer || provider
    );
  }

  // Registry Functions
  async registerSPV(
    spvId: string,
    name: string,
    kyc: boolean,
    country: string,
    metadata: string
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return this.registry.registerSPV(
      ethers.utils.id(spvId),
      name,
      kyc,
      country,
      ethers.utils.id(metadata)
    );
  }

  async getSPV(spvId: string): Promise<SPV> {
    return this.registry.getSPV(ethers.utils.id(spvId));
  }

  async getAssetsOfSPV(spvId: string): Promise<string[]> {
    return this.registry.assetsOfSPV(ethers.utils.id(spvId));
  }

  // Asset Factory Functions
  async deployAsset(
    spvId: string,
    assetId: string,
    name: string,
    symbol: string,
    decimals: number,
    maxSupply: ethers.BigNumber
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    // Note: This is a simplified version. Actual deployment may require more parameters
    return this.assetFactory.deployAsset(
      ethers.utils.id(spvId),
      ethers.utils.id(assetId),
      name,
      symbol,
      decimals,
      maxSupply
    );
  }

  // Order Manager Functions
  async getOrderManager(assetAddress: string): Promise<ethers.Contract> {
    const orderManagerABI = OwnmaliOrderManagerABI;
    // You'll need to get the order manager address for this asset
    const orderManagerAddress = await this.assetFactory.getOrderManager(
      assetAddress
    );
    return new ethers.Contract(
      orderManagerAddress,
      orderManagerABI,
      this.signer || this.provider
    );
  }

  async createOrder(
    orderManager: ethers.Contract,
    amount: ethers.BigNumber
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return orderManager.createOrder(await this.signer.getAddress(), amount);
  }

  async getOrder(
    orderManager: ethers.Contract,
    orderId: number
  ): Promise<Order> {
    return orderManager.getOrder(orderId);
  }

  // Financial Ledger Functions
  async recordTransaction(
    from: string,
    to: string,
    amount: ethers.BigNumber,
    txType: string,
    metadataCID: string,
    referenceId: string
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return this.financialLedger.recordTransaction(
      from,
      to,
      amount,
      ethers.utils.id(txType),
      metadataCID,
      ethers.utils.id(referenceId)
    );
  }

  async getTransaction(txId: number): Promise<Transaction> {
    return this.financialLedger.getTransaction(txId);
  }

  // DAO Functions
  async createProposal(
    description: string,
    targets: string[],
    values: ethers.BigNumber[],
    calldatas: string[]
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return this.dao.propose(targets, values, calldatas, description);
  }

  async castVote(
    proposalId: number,
    support: boolean
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return this.dao.castVote(proposalId, support);
  }

  // SPV Functions
  async addInvestor(investor: string): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return this.spv.addInvestor(investor);
  }

  async isInvestor(address: string): Promise<boolean> {
    return this.spv.isInvestor(address);
  }

  async getInvestors(): Promise<string[]> {
    return this.spv.getInvestors();
  }

  // Asset Transfer Functions
  async getAssetManager(assetAddress: string): Promise<ethers.Contract> {
    const assetManagerABI = OwnmaliAssetManagerABI;
    // You'll need to get the asset manager address for this asset
    const assetManagerAddress = await this.assetFactory.getAssetManager(
      assetAddress
    );
    return new ethers.Contract(
      assetManagerAddress,
      assetManagerABI,
      this.signer || this.provider
    );
  }

  async transferTokens(
    assetManager: ethers.Contract,
    from: string,
    to: string,
    amount: ethers.BigNumber
  ): Promise<ethers.ContractTransaction> {
    if (!this.signer) throw new Error("Signer required");
    return assetManager.transferTokens(from, to, amount);
  }

  // Utility Functions
  static formatId(id: string): string {
    return ethers.utils.id(id);
  }

  static parseAmount(amount: string, decimals: number = 18): ethers.BigNumber {
    return ethers.utils.parseUnits(amount, decimals);
  }

  static formatAmount(amount: ethers.BigNumber, decimals: number = 18): string {
    return ethers.utils.formatUnits(amount, decimals);
  }
}

// Usage Example:
/*
const provider = new ethers.providers.JsonRpcProvider('XDC_NODE_URL');
const wallet = new ethers.Wallet('PRIVATE_KEY', provider);
const ownmali = new OwnmaliSDK(provider, wallet);

// Register new SPV
await ownmali.registerSPV(
    'SPV_001',
    'Test SPV',
    true,
    'US',
    'QmMetadataHash'
);

// Deploy new asset
await ownmali.deployAsset(
    'SPV_001',
    'ASSET_001',
    'Test Asset',
    'TEST',
    18,
    ethers.utils.parseUnits('1000000', 18)
);
*/
