// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {WrappedNAM} from "../src/WrappedNAM.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

/// @title DeployTestnet
/// @notice Deployment script for WrappedNAM token on testnets (Sepolia/Holesky)
/// @dev Run with: forge script script/DeployTestnet.s.sol --rpc-url $RPC_URL --broadcast --verify
contract DeployTestnet is Script {
    // Timelock configuration for testnet (shorter delay for testing)
    uint256 public constant MIN_DELAY = 1 hours;

    function run() external {
        // Load deployer private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // For testnet, use a mock ICS20Transfer address or deployer as minter
        // In production, this should be the actual ICS20Transfer testnet address
        address ics20Transfer = vm.envOr("ICS20_TRANSFER_ADDRESS", deployer);
        address pauser = vm.envOr("PAUSER_ADDRESS", deployer);

        console.log("=== Deploying WrappedNAM to Testnet ===");
        console.log("Deployer:", deployer);
        console.log("ICS20Transfer (minter):", ics20Transfer);
        console.log("Pauser:", pauser);
        console.log("Timelock delay:", MIN_DELAY);

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy TimelockController
        address[] memory proposers = new address[](1);
        proposers[0] = deployer;
        address[] memory executors = new address[](1);
        executors[0] = deployer;

        TimelockController timelock = new TimelockController(
            MIN_DELAY,
            proposers,
            executors,
            address(0) // No external admin
        );
        console.log("TimelockController deployed at:", address(timelock));

        // 2. Deploy WrappedNAM implementation
        WrappedNAM implementation = new WrappedNAM();
        console.log("WrappedNAM implementation deployed at:", address(implementation));

        // 3. Deploy ERC1967 proxy and initialize
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            address(timelock), // admin = timelock
            ics20Transfer, // minter
            pauser // pauser
        );

        ERC1967Proxy proxy = new ERC1967Proxy(address(implementation), initData);
        console.log("WrappedNAM proxy deployed at:", address(proxy));

        vm.stopBroadcast();

        // Verify deployment
        WrappedNAM token = WrappedNAM(address(proxy));
        console.log("");
        console.log("=== Deployment Verification ===");
        console.log("Name:", token.name());
        console.log("Symbol:", token.symbol());
        console.log("Decimals:", token.decimals());
        console.log("Has admin role:", token.hasRole(token.DEFAULT_ADMIN_ROLE(), address(timelock)));
        console.log("Has minter role:", token.hasRole(token.MINTER_ROLE(), ics20Transfer));
        console.log("Has upgrader role:", token.hasRole(token.UPGRADER_ROLE(), address(timelock)));
        console.log("Has pauser role:", token.hasRole(token.PAUSER_ROLE(), pauser));

        console.log("");
        console.log("=== Deployment Complete ===");
        console.log("TimelockController:", address(timelock));
        console.log("WrappedNAM Implementation:", address(implementation));
        console.log("WrappedNAM Proxy (use this address):", address(proxy));
    }
}

/// @title DeployTestnetSimple
/// @notice Simplified testnet deployment without timelock (for quick testing)
/// @dev Run with: forge script script/DeployTestnet.s.sol:DeployTestnetSimple --rpc-url $RPC_URL --broadcast --verify
contract DeployTestnetSimple is Script {
    function run() external {
        // Load deployer private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // For testnet, deployer acts as admin, minter, and pauser
        address ics20Transfer = vm.envOr("ICS20_TRANSFER_ADDRESS", deployer);

        console.log("=== Deploying WrappedNAM (Simple Mode) ===");
        console.log("Deployer:", deployer);
        console.log("Admin/Minter/Pauser:", deployer);

        vm.startBroadcast(deployerPrivateKey);

        // 1. Deploy WrappedNAM implementation
        WrappedNAM implementation = new WrappedNAM();
        console.log("WrappedNAM implementation deployed at:", address(implementation));

        // 2. Deploy ERC1967 proxy and initialize with deployer as admin
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            deployer, // admin = deployer (for testing)
            ics20Transfer, // minter
            deployer // pauser
        );

        ERC1967Proxy proxy = new ERC1967Proxy(address(implementation), initData);
        console.log("WrappedNAM proxy deployed at:", address(proxy));

        // Grant minter role to deployer for testing (if not already ICS20Transfer)
        WrappedNAM token = WrappedNAM(address(proxy));
        if (ics20Transfer != deployer) {
            token.grantRole(token.MINTER_ROLE(), deployer);
            console.log("Granted MINTER_ROLE to deployer for testing");
        }

        vm.stopBroadcast();

        console.log("");
        console.log("=== Deployment Complete ===");
        console.log("WrappedNAM Implementation:", address(implementation));
        console.log("WrappedNAM Proxy (use this address):", address(proxy));
        console.log("");
        console.log("NOTE: This is a simplified deployment for testing.");
        console.log("Use the full Deploy.s.sol for production with timelock.");
    }
}

