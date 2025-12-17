// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20Upgradeable} from "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import {ERC20PermitUpgradeable} from
    "@openzeppelin/contracts-upgradeable/token/ERC20/extensions/ERC20PermitUpgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

import {IMintableAndBurnable} from "./interfaces/IMintableAndBurnable.sol";

/// @title WrappedNAM
/// @notice UUPS-upgradeable ERC20 token representing wrapped NAM from Namada via IBC Eureka
/// @dev Implements IMintableAndBurnable interface for ICS20Transfer integration
/// @custom:security-contact security@namada.net
contract WrappedNAM is
    Initializable,
    ERC20Upgradeable,
    ERC20PermitUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    UUPSUpgradeable,
    IMintableAndBurnable
{
    /// @notice Role identifier for addresses allowed to mint and burn tokens
    /// @dev Only the ICS20Transfer contract should have this role
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    /// @notice Role identifier for addresses allowed to pause/unpause the contract
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    /// @notice Role identifier for addresses allowed to upgrade the contract
    /// @dev Only the TimelockController should have this role
    bytes32 public constant UPGRADER_ROLE = keccak256("UPGRADER_ROLE");

    /// @notice NAM token uses 6 decimals
    uint8 private constant DECIMALS = 6;

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /// @notice Initialize the contract
    /// @param admin Address that will receive DEFAULT_ADMIN_ROLE (typically TimelockController)
    /// @param ics20Transfer Address of the ICS20Transfer contract that can mint/burn
    /// @param pauser Address that can pause/unpause the contract
    function initialize(address admin, address ics20Transfer, address pauser) public initializer {
        require(admin != address(0), "WrappedNAM: admin is zero address");
        require(ics20Transfer != address(0), "WrappedNAM: ics20Transfer is zero address");

        __ERC20_init("Wrapped NAM", "wNAM");
        __ERC20Permit_init("Wrapped NAM");
        __AccessControl_init();
        __Pausable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(MINTER_ROLE, ics20Transfer);
        _grantRole(UPGRADER_ROLE, admin);

        if (pauser != address(0)) {
            _grantRole(PAUSER_ROLE, pauser);
        }
    }

    /// @notice Returns the number of decimals used for token amounts
    /// @return The number of decimals (6 for NAM)
    function decimals() public pure override returns (uint8) {
        return DECIMALS;
    }

    /// @notice Mint new tokens to the specified address
    /// @dev Can only be called by addresses with MINTER_ROLE (ICS20Transfer)
    /// @param to Address to mint tokens to
    /// @param amount Amount of tokens to mint
    function mint(address to, uint256 amount) external override onlyRole(MINTER_ROLE) whenNotPaused {
        _mint(to, amount);
    }

    /// @notice Burn tokens from the specified address
    /// @dev Can only be called by addresses with MINTER_ROLE (ICS20Transfer)
    /// @param from Address to burn tokens from
    /// @param amount Amount of tokens to burn
    function burn(address from, uint256 amount) external override onlyRole(MINTER_ROLE) whenNotPaused {
        _burn(from, amount);
    }

    /// @notice Pause all token transfers, minting, and burning
    /// @dev Can only be called by addresses with PAUSER_ROLE
    function pause() external onlyRole(PAUSER_ROLE) {
        _pause();
    }

    /// @notice Unpause token transfers, minting, and burning
    /// @dev Can only be called by addresses with PAUSER_ROLE
    function unpause() external onlyRole(PAUSER_ROLE) {
        _unpause();
    }

    /// @notice Hook that is called before any token transfer
    /// @dev Prevents transfers when paused
    function _update(address from, address to, uint256 value) internal override whenNotPaused {
        super._update(from, to, value);
    }

    /// @notice Authorize an upgrade to a new implementation
    /// @dev Can only be called by addresses with UPGRADER_ROLE (TimelockController)
    /// @param newImplementation Address of the new implementation contract
    function _authorizeUpgrade(address newImplementation) internal override onlyRole(UPGRADER_ROLE) {}
}

