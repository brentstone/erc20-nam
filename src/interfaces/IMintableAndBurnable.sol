// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title IMintableAndBurnable
/// @notice Interface required by IBC Eureka's ICS20Transfer contract for custom ERC20 tokens
/// @dev See: https://docs.skip.build/go/eureka/custom-erc20-integration
interface IMintableAndBurnable {
    /// @notice Mint new tokens to the specified address
    /// @dev This function can only be called by an authorized contract (e.g., ICS20Transfer)
    /// @param mintAddress Address to mint tokens to
    /// @param amount Amount of tokens to mint
    function mint(address mintAddress, uint256 amount) external;

    /// @notice Burn tokens from the specified address
    /// @dev This function can only be called by an authorized contract (e.g., ICS20Transfer)
    /// @param burnAddress Address to burn tokens from
    /// @param amount Amount of tokens to burn
    function burn(address burnAddress, uint256 amount) external;
}

