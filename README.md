Script ran successfully.

== Logs ==
=== OWNMALI DEPLOYMENT STARTING ===
Deployer: 0xFDa522b8c863ed7Abf681d0c86Cc0c5DCb95d4E6
Admin: 0xFDa522b8c863ed7Abf681d0c86Cc0c5DCb95d4E6
Asset Owner: 0x6928Fc433dBE09B1b10bEeDf390B0F00f7476465
Investor: 0x80F390AB073Ef7d09268e84ddA6E431b5A7dC895
Step 1: Deploying mock compliance contracts...
Mock contracts deployed successfully
Step 2: Deploying implementation contracts...
Implementation contracts deployed successfully
Step 3: Deploying and initializing core proxies...
Core proxies deployed and initialized successfully
Step 4: Deploying and initializing SPV Factory...
SPV Factory deployed and initialized successfully
Step 5: Deploying and initializing Asset Factory...
AssetFactory initialized
Asset Factory deployed and initialized successfully
Step 6: Setting up contract relationships...
Initializing OwnmaliFinancialLedger...
Admin address: 0xFDa522b8c863ed7Abf681d0c86Cc0c5DCb95d4E6
Storage slot: 112804559616843603168457624033212448442960995043819141233988983864999265594782
Contract not yet initialized, proceeding...
Initializing AccessControl...
Initializing Pausable...
Initializing UUPSUpgradeable...
Initializing ReentrancyGuard...
Setting up roles...
OwnmaliFinancialLedger initialized successfully
Contract relationships set up successfully
SPV Address: 0xe0b52489B30Ab7D26D3a0aaE1353D8779F88ca0B
Step 7: Running verification tests...
All verification tests passed
=== DEPLOYMENT COMPLETED SUCCESSFULLY ===

=== OWNMALI DEPLOYMENT SUMMARY ===
Network: Current Network
Deployer: 0xFDa522b8c863ed7Abf681d0c86Cc0c5DCb95d4E6
Admin: 0xFDa522b8c863ed7Abf681d0c86Cc0c5DCb95d4E6

=== IMPLEMENTATION CONTRACTS ===
OwnmaliRegistry (impl): 0x4B666a340218504dd67B223003b1c6f55A4aFaf9
OwnmaliAsset (impl): 0x8022e483fc5Ab06debccA80280EC4BbD6dCb3239
OwnmaliAssetManager (impl): 0x1Ed4661C92Ae57215EFE17B406fd6289b63e25Ae
OwnmaliOrderManager (impl): 0xA1A9624164267451B94D0277D9f5B624714d8F52
OwnmaliSPV (impl): 0x88f866AA43e89249e7a08f53090d9A898950457f
OwnmaliDAO (impl): 0x9d00187AdEaCCbE819E73c62de38d175F0F55143
OwnmaliFinancialLedger (impl): 0x4Adb19F36C71A3598d908FC306bD46621AcD710d
OwnmaliSPVFactory (impl): 0xcb960554b0b4aCc21c23ddD03D087a4af82e97b4
OwnmaliAssetFactory (impl): 0x572aF0767931cad2A78D9fb1eeC737C781Cc5BdC

=== PROXY CONTRACTS (MAIN ADDRESSES TO USE) ===
OwnmaliRegistry (proxy): 0x2CFEa40B797044D119C3c58e2994EcbB11b605bA
OwnmaliAssetFactory (proxy): 0x0177d1e6cB5D3B0B1d0727Cac1A74FaDcA8Bee95
OwnmaliSPVFactory (proxy): 0x5B3eeAb8A7FB63A7DddbcA416dA827D85f09842B

=== MOCK COMPLIANCE CONTRACTS (TESTNET ONLY) ===
MockIdentityRegistry: 0xbf81831e8f134a3205004c097cA4E636728Dd268
MockModularCompliance: 0xb63E57fA3A66236dD0CA65C861E3c6eA928eccBc
MockClaimIssuerRegistry: 0x067a3c4811F1Bc7eb14555b65A120b0489E2a388
MockClaimRegistry: 0x20d87A26D31FBda8f1773489cf84847eB889259E

=== SAMPLE CONFIGURATION ===
SPV ID: SPV_001
Asset Name: Test Real Estate
Asset Symbol: TRE
Max Supply: 1000000000000000000000000
SPV ID Hash: 0x4f8560b131808f8e2d58da994be0f9008656ac15840ef3695c37e0725ec75c81
Deployed SPV Address: 0xe0b52489B30Ab7D26D3a0aaE1353D8779F88ca0B

=== TEST ADDRESSES ===
Asset Owner: 0x6928Fc433dBE09B1b10bEeDf390B0F00f7476465
Investor: 0x80F390AB073Ef7d09268e84ddA6E431b5A7dC895

=== NEXT STEPS ===

1. Use AssetFactory.prepareDeploy() to prepare asset deployment
2. Use AssetFactory.executeDeploy() to deploy and initialize assets
3. Use OrderManager to create and complete orders
4. Verify all contracts on block explorer
5. Set up proper compliance contracts for production

=== USAGE EXAMPLE ===
// Prepare asset deployment
assetFactory.prepareDeploy(
" SPV_001 ",
" Test Real Estate ",
" TRE ",
18 ,
1000000000000000000000000 ,
0x0a3f6d9a27d0804c0556e46828bf640ca2ff345dfed062747ad2a7d811aee243 ,
0x609f839b2dc9db2830fa601f5bf75bcce6ae1e8943d48fbb7683215d014f7315
);

// Execute asset deployment
assetFactory.executeDeploy(
0xbf81831e8f134a3205004c097cA4E636728Dd268 ,
0xb63E57fA3A66236dD0CA65C861E3c6eA928eccBc ,
0x067a3c4811F1Bc7eb14555b65A120b0489E2a388 ,
0x20d87A26D31FBda8f1773489cf84847eB889259E ,
0xe0b52489B30Ab7D26D3a0aaE1353D8779F88ca0B ,
0x6928Fc433dBE09B1b10bEeDf390B0F00f7476465
);

## Setting up 1 EVM.

==========================

Chain 80002

Estimated gas price: 50.000000063 gwei

Estimated total gas used for script: 24186963

Estimated amount required: 1.209348151523778669 POL

==========================

##### amoy

✅ [Success] Hash: 0x0bac2d78608f3586f5721361fa8ee034eb94bebd99802c38e2a19fa486d746a6
Contract Address: 0x20d87A26D31FBda8f1773489cf84847eB889259E
Block: 25709856
Paid: 0.00634875 POL (126975 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xfa0fa12cea227cee636de4f36ca527c3314415573e69faf5b81d1ad3149cfff3
Contract Address: 0x067a3c4811F1Bc7eb14555b65A120b0489E2a388
Block: 25709856
Paid: 0.00600035 POL (120007 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xd006b78e052f2f8b20ca3fd2f74c72238f354291b75a73cd9c796e3269e50f5d
Block: 25709857
Paid: 0.00220165 POL (44033 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x5b111db233554a5e88eba6baa195302c7463f78929cadc91f10ad362e0b0b0a3
Contract Address: 0xbf81831e8f134a3205004c097cA4E636728Dd268
Block: 25709856
Paid: 0.00643635 POL (128727 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x9337e31e8e8eca4e8703546e2b597ab0d8789a1bf5832498599428cc15e2e258
Contract Address: 0xb63E57fA3A66236dD0CA65C861E3c6eA928eccBc
Block: 25709856
Paid: 0.00676855 POL (135371 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x7377f98066406f642dc8e6f0ac41f150a1be76275e88e24a1d02beff0b66a81c
Contract Address: 0x4B666a340218504dd67B223003b1c6f55A4aFaf9
Block: 25709858
Paid: 0.08149605 POL (1629921 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x64ba3b8d2fdbb4ff6e4666daef27c8b1126f7eacaea6ca8aef81c76b89818571
Block: 25709856
Paid: 0.00220255 POL (44051 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xb4371b7f53e7a6b754ccba9db937593dbe4363491cdc28a48536e437e2aedd94
Block: 25709856
Paid: 0.00120815 POL (24163 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x59ebf79fe20e6559a3af6da4e82867cd76c4a3495438de64fca12c9d46419184
Block: 25709856
Paid: 0.00220315 POL (44063 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x4fd1ba105b676571fdca58898a49c8b9218705deee3c436ac4fe1e189b372cd6
Block: 25709856
Paid: 0.00220315 POL (44063 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x4fa9a8b7d347b19402a1c5d6d8798718fd632b19f3643ce8169e67c6205b3bde
Contract Address: 0x8022e483fc5Ab06debccA80280EC4BbD6dCb3239
Block: 25709858
Paid: 0.18577155 POL (3715431 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x1a3cb65a8a7a2fb6e80f2773c310db283db9ba3974ad6e79378d90a23527ce14
Contract Address: 0x4Adb19F36C71A3598d908FC306bD46621AcD710d
Block: 25709858
Paid: 0.10594365 POL (2118873 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x2915e75960e81953ba8d5fb99558ae37b1e6608bd2de210ed3df5b869f0a8a0c
Contract Address: 0x5B3eeAb8A7FB63A7DddbcA416dA827D85f09842B
Block: 25709858
Paid: 0.0140633 POL (281266 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x418ca499d955a66743dec2d477471348bdb03f9b21be041c2916b297091101ec
Contract Address: 0x88f866AA43e89249e7a08f53090d9A898950457f
Block: 25709858
Paid: 0.05156615 POL (1031323 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x75b994da99e35b71458d22b5b6ac10bd3ac5c0901fd56d1076d2246ebbdff783
Contract Address: 0x2CFEa40B797044D119C3c58e2994EcbB11b605bA
Block: 25709858
Paid: 0.01062775 POL (212555 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xf71feeeeee9809863977c50bd64ad8d8e63b792559f85b2774218fcf3f841fa9
Contract Address: 0x1Ed4661C92Ae57215EFE17B406fd6289b63e25Ae
Block: 25709858
Paid: 0.05737535 POL (1147507 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x76494ac616c4b70f8397223e3759e7451d72d040b3537ec9f014069028cefc66
Contract Address: 0x9d00187AdEaCCbE819E73c62de38d175F0F55143
Block: 25709858
Paid: 0.0770467 POL (1540934 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xfac9f5b21a57d460dff2895a49a04f88613d99dc1966421ab5b0dcc24e758edd
Contract Address: 0xA1A9624164267451B94D0277D9f5B624714d8F52
Block: 25709858
Paid: 0.0603165 POL (1206330 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x4509801f63dcacc47cc175641793e068bebd7ceb46d6f9decddf02de706e4495
Contract Address: 0x0177d1e6cB5D3B0B1d0727Cac1A74FaDcA8Bee95
Block: 25709858
Paid: 0.01423475 POL (284695 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xc02c69b1ece28906e0d9af36f10ac84b3fff1ebb6da0d6413778107a28f9649c
Contract Address: 0xcb960554b0b4aCc21c23ddD03D087a4af82e97b4
Block: 25709858
Paid: 0.07500055 POL (1500011 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0xe3d61127f3ef6700160a97b8fcb3f0d641321f51017f8abf8a4b8a01a076b789
Block: 25709858
Paid: 0.0024615 POL (49230 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x04f31854583968d4f4394f9cb74b5278aec9c4932f1665f7c615a59641f19188
Contract Address: 0x572aF0767931cad2A78D9fb1eeC737C781Cc5BdC
Block: 25709858
Paid: 0.105372 POL (2107440 gas \* 50 gwei)

##### amoy

✅ [Success] Hash: 0x0fdf8e446f58472202c6214c1266bcde4af549c7d912b05a8f48d0d7783acc8e
Block: 25709858
Paid: 0.04944915 POL (988983 gas \* 50 gwei)

✅ Sequence #1 on amoy | Total Paid: 0.9262976 POL (18525952 gas \* avg 50 gwei)

==========================

ONCHAIN EXECUTION COMPLETE & SUCCESSFUL.
