// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {WrappedNAM} from "../src/WrappedNAM.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

/// @title WrappedNAMTest
/// @notice Comprehensive tests for the WrappedNAM ERC20 token
contract WrappedNAMTest is Test {
    WrappedNAM public implementation;
    WrappedNAM public token;
    ERC1967Proxy public proxy;

    address public admin;
    address public ics20Transfer;
    address public pauser;
    address public user1;
    address public user2;

    // Events for testing
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Paused(address account);
    event Unpaused(address account);

    function setUp() public {
        admin = makeAddr("admin");
        ics20Transfer = makeAddr("ics20Transfer");
        pauser = makeAddr("pauser");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        // Deploy implementation
        implementation = new WrappedNAM();

        // Deploy proxy and initialize
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            admin,
            ics20Transfer,
            pauser
        );
        proxy = new ERC1967Proxy(address(implementation), initData);
        token = WrappedNAM(address(proxy));
    }

    // ============ Initialization Tests ============

    function test_Initialize() public view {
        assertEq(token.name(), "Wrapped NAM");
        assertEq(token.symbol(), "wNAM");
        assertEq(token.decimals(), 6);
        assertEq(token.totalSupply(), 0);
    }

    function test_InitializeRoles() public view {
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(token.hasRole(token.MINTER_ROLE(), ics20Transfer));
        assertTrue(token.hasRole(token.UPGRADER_ROLE(), admin));
        assertTrue(token.hasRole(token.PAUSER_ROLE(), pauser));
    }

    function test_InitializeRevertsWithZeroAdmin() public {
        WrappedNAM newImpl = new WrappedNAM();
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            address(0),
            ics20Transfer,
            pauser
        );
        vm.expectRevert("WrappedNAM: admin is zero address");
        new ERC1967Proxy(address(newImpl), initData);
    }

    function test_InitializeRevertsWithZeroICS20() public {
        WrappedNAM newImpl = new WrappedNAM();
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            admin,
            address(0),
            pauser
        );
        vm.expectRevert("WrappedNAM: ics20Transfer is zero address");
        new ERC1967Proxy(address(newImpl), initData);
    }

    function test_InitializeWithZeroPauser() public {
        // Zero pauser should be allowed (no PAUSER_ROLE granted)
        WrappedNAM newImpl = new WrappedNAM();
        bytes memory initData = abi.encodeWithSelector(
            WrappedNAM.initialize.selector,
            admin,
            ics20Transfer,
            address(0)
        );
        ERC1967Proxy newProxy = new ERC1967Proxy(address(newImpl), initData);
        WrappedNAM newToken = WrappedNAM(address(newProxy));
        
        assertFalse(newToken.hasRole(newToken.PAUSER_ROLE(), address(0)));
    }

    function test_CannotInitializeTwice() public {
        vm.expectRevert();
        token.initialize(admin, ics20Transfer, pauser);
    }

    function test_ImplementationCannotBeInitialized() public {
        vm.expectRevert();
        implementation.initialize(admin, ics20Transfer, pauser);
    }

    // ============ Mint Tests ============

    function test_MintByICS20Transfer() public {
        uint256 amount = 1000 * 10 ** 6; // 1000 NAM
        
        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        assertEq(token.balanceOf(user1), amount);
        assertEq(token.totalSupply(), amount);
    }

    function test_MintEmitsTransferEvent() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.expectEmit(true, true, false, true);
        emit Transfer(address(0), user1, amount);

        vm.prank(ics20Transfer);
        token.mint(user1, amount);
    }

    function test_MintRevertsForNonMinter() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                token.MINTER_ROLE()
            )
        );
        vm.prank(user1);
        token.mint(user1, amount);
    }

    function test_MintRevertsWhenPaused() public {
        vm.prank(pauser);
        token.pause();

        vm.prank(ics20Transfer);
        vm.expectRevert();
        token.mint(user1, 1000);
    }

    function testFuzz_Mint(address to, uint256 amount) public {
        vm.assume(to != address(0));
        vm.assume(amount > 0 && amount < type(uint256).max);

        vm.prank(ics20Transfer);
        token.mint(to, amount);

        assertEq(token.balanceOf(to), amount);
    }

    // ============ Burn Tests ============

    function test_BurnByICS20Transfer() public {
        uint256 mintAmount = 1000 * 10 ** 6;
        uint256 burnAmount = 400 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, mintAmount);

        vm.prank(ics20Transfer);
        token.burn(user1, burnAmount);

        assertEq(token.balanceOf(user1), mintAmount - burnAmount);
        assertEq(token.totalSupply(), mintAmount - burnAmount);
    }

    function test_BurnEmitsTransferEvent() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        vm.expectEmit(true, true, false, true);
        emit Transfer(user1, address(0), amount);

        vm.prank(ics20Transfer);
        token.burn(user1, amount);
    }

    function test_BurnRevertsForNonMinter() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 1000);

        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                token.MINTER_ROLE()
            )
        );
        vm.prank(user1);
        token.burn(user1, 500);
    }

    function test_BurnRevertsWhenPaused() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 1000);

        vm.prank(pauser);
        token.pause();

        vm.prank(ics20Transfer);
        vm.expectRevert();
        token.burn(user1, 500);
    }

    function test_BurnRevertsForInsufficientBalance() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 1000);

        vm.prank(ics20Transfer);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientBalance.selector,
                user1,
                1000,
                2000
            )
        );
        token.burn(user1, 2000);
    }

    // ============ Transfer Tests ============

    function test_Transfer() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        vm.prank(user1);
        token.transfer(user2, 400 * 10 ** 6);

        assertEq(token.balanceOf(user1), 600 * 10 ** 6);
        assertEq(token.balanceOf(user2), 400 * 10 ** 6);
    }

    function test_TransferRevertsWhenPaused() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        vm.prank(pauser);
        token.pause();

        vm.prank(user1);
        vm.expectRevert();
        token.transfer(user2, 400 * 10 ** 6);
    }

    function test_Approve() public {
        vm.prank(user1);
        token.approve(user2, 1000);

        assertEq(token.allowance(user1, user2), 1000);
    }

    function test_TransferFrom() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        vm.prank(user1);
        token.approve(user2, amount);

        vm.prank(user2);
        token.transferFrom(user1, user2, 400 * 10 ** 6);

        assertEq(token.balanceOf(user2), 400 * 10 ** 6);
        assertEq(token.allowance(user1, user2), 600 * 10 ** 6);
    }

    // ============ Pause Tests ============

    function test_PauseByPauser() public {
        vm.expectEmit(true, false, false, false);
        emit Paused(pauser);

        vm.prank(pauser);
        token.pause();

        assertTrue(token.paused());
    }

    function test_UnpauseByPauser() public {
        vm.prank(pauser);
        token.pause();

        vm.expectEmit(true, false, false, false);
        emit Unpaused(pauser);

        vm.prank(pauser);
        token.unpause();

        assertFalse(token.paused());
    }

    function test_PauseRevertsForNonPauser() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                token.PAUSER_ROLE()
            )
        );
        vm.prank(user1);
        token.pause();
    }

    function test_UnpauseRevertsForNonPauser() public {
        vm.prank(pauser);
        token.pause();

        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                token.PAUSER_ROLE()
            )
        );
        vm.prank(user1);
        token.unpause();
    }

    // ============ Access Control Tests ============

    function test_AdminCanGrantRoles() public {
        address newMinter = makeAddr("newMinter");

        vm.startPrank(admin);
        token.grantRole(token.MINTER_ROLE(), newMinter);
        vm.stopPrank();

        assertTrue(token.hasRole(token.MINTER_ROLE(), newMinter));
    }

    function test_AdminCanRevokeRoles() public {
        vm.startPrank(admin);
        token.revokeRole(token.MINTER_ROLE(), ics20Transfer);
        vm.stopPrank();

        assertFalse(token.hasRole(token.MINTER_ROLE(), ics20Transfer));
    }

    function test_NonAdminCannotGrantRoles() public {
        address newMinter = makeAddr("newMinter");
        bytes32 minterRole = token.MINTER_ROLE();
        bytes32 adminRole = token.DEFAULT_ADMIN_ROLE();

        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                adminRole
            )
        );
        token.grantRole(minterRole, newMinter);
    }

    // ============ Upgrade Tests ============

    function test_UpgradeByAdmin() public {
        // Deploy new implementation
        WrappedNAM newImplementation = new WrappedNAM();

        // Upgrade
        vm.prank(admin);
        token.upgradeToAndCall(address(newImplementation), "");

        // Verify state is preserved
        assertEq(token.name(), "Wrapped NAM");
        assertEq(token.symbol(), "wNAM");
    }

    function test_UpgradeRevertsForNonUpgrader() public {
        WrappedNAM newImplementation = new WrappedNAM();

        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector,
                user1,
                token.UPGRADER_ROLE()
            )
        );
        vm.prank(user1);
        token.upgradeToAndCall(address(newImplementation), "");
    }

    function test_UpgradePreservesBalances() public {
        uint256 amount = 1000 * 10 ** 6;

        vm.prank(ics20Transfer);
        token.mint(user1, amount);

        WrappedNAM newImplementation = new WrappedNAM();

        vm.prank(admin);
        token.upgradeToAndCall(address(newImplementation), "");

        assertEq(token.balanceOf(user1), amount);
    }

    function test_UpgradePreservesRoles() public {
        WrappedNAM newImplementation = new WrappedNAM();

        vm.prank(admin);
        token.upgradeToAndCall(address(newImplementation), "");

        assertTrue(token.hasRole(token.MINTER_ROLE(), ics20Transfer));
        assertTrue(token.hasRole(token.PAUSER_ROLE(), pauser));
        assertTrue(token.hasRole(token.UPGRADER_ROLE(), admin));
    }

    // ============ ERC20 Permit Tests ============

    function test_PermitDomainSeparator() public view {
        bytes32 domainSeparator = token.DOMAIN_SEPARATOR();
        assertTrue(domainSeparator != bytes32(0));
    }

    function test_PermitNonces() public view {
        assertEq(token.nonces(user1), 0);
    }

    // ============ Edge Cases ============

    function test_MintToZeroAddressReverts() public {
        vm.prank(ics20Transfer);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InvalidReceiver.selector,
                address(0)
            )
        );
        token.mint(address(0), 1000);
    }

    function test_TransferToZeroAddressReverts() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 1000);

        vm.prank(user1);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InvalidReceiver.selector,
                address(0)
            )
        );
        token.transfer(address(0), 500);
    }

    function test_MintZeroAmount() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 0);

        assertEq(token.balanceOf(user1), 0);
    }

    function test_BurnZeroAmount() public {
        vm.prank(ics20Transfer);
        token.mint(user1, 1000);

        vm.prank(ics20Transfer);
        token.burn(user1, 0);

        assertEq(token.balanceOf(user1), 1000);
    }
}

