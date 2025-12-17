// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {WrappedNAM} from "../src/WrappedNAM.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";

/// @title Deploy
/// @notice Deployment script for WrappedNAM token on Ethereum mainnet
/// @dev Run with: forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast --verify
contract Deploy is Script {
    // Ethereum Mainnet ICS20Transfer proxy address
    // See: https://docs.skip.build/go/eureka/contract-addresses
    address public constant ICS20_TRANSFER_MAINNET = 0xa348CfE719B63151F228e3C30EB424BA5a983012;

    // Timelock configuration
    uint256 public constant MIN_DELAY = 24 hours;

    function run() external {
        // Load configuration from environment
        address multisig = vm.envAddress("MULTISIG_ADDRESS");
        address pauser = vm.envOr("PAUSER_ADDRESS", multisig);

        require(multisig != address(0), "MULTISIG_ADDRESS not set");

        console.log("=== Deploying WrappedNAM to Ethereum Mainnet ===");
        console.log("Multisig:", multisig);
        console.log("Pauser:", pauser);
        console.log("ICS20Transfer:", ICS20_TRANSFER_MAINNET);
        console.log("Timelock delay:", MIN_DELAY);

        vm.startBroadcast();

        // 1. Deploy TimelockController
        address[] memory proposers = new address[](1);
        proposers[0] = multisig;
        address[] memory executors = new address[](1);
        executors[0] = multisig;

        TimelockController timelock = new TimelockController(
            MIN_DELAY,
            proposers,
            executors,
            address(0) // No external admin - timelock is self-administered
        );
        console.log("TimelockController deployed at:", address(timelock));

        // 2. Deploy WrappedNAM implementation
        WrappedNAM implementation = new WrappedNAM();
        console.log("WrappedNAM implementation deployed at:", address(implementation));

        // 3. Deploy ERC1967 proxy and initialize
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            address(timelock), // admin = timelock
            ICS20_TRANSFER_MAINNET, // minter = ICS20Transfer
            pauser // pauser
        );

        ERC1967Proxy proxy = new ERC1967Proxy(address(implementation), initData);
        console.log("WrappedNAM proxy deployed at:", address(proxy));

        vm.stopBroadcast();

        // Verify deployment
        WrappedNAM token = WrappedNAM(address(proxy));
        require(keccak256(bytes(token.name())) == keccak256("Wrapped NAM"), "Name mismatch");
        require(keccak256(bytes(token.symbol())) == keccak256("wNAM"), "Symbol mismatch");
        require(token.decimals() == 6, "Decimals mismatch");
        require(token.hasRole(token.DEFAULT_ADMIN_ROLE(), address(timelock)), "Admin role not set");
        require(token.hasRole(token.MINTER_ROLE(), ICS20_TRANSFER_MAINNET), "Minter role not set");
        require(token.hasRole(token.UPGRADER_ROLE(), address(timelock)), "Upgrader role not set");
        require(token.hasRole(token.PAUSER_ROLE(), pauser), "Pauser role not set");

        console.log("");
        console.log("=== Deployment Complete ===");
        console.log("TimelockController:", address(timelock));
        console.log("WrappedNAM Implementation:", address(implementation));
        console.log("WrappedNAM Proxy (use this address):", address(proxy));
        console.log("");
        console.log("IMPORTANT: Register this ERC20 with Skip before any NAM transfers to Ethereum!");
        console.log("Contact Skip via Discord: https://discord.gg/skip");
    }
}

