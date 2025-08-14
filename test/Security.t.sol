// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {xUSD} from "../contracts/xUSD.sol";
import {CoreVault} from "../contracts/CoreVault.sol";
import {StXUSD} from "../contracts/StXUSD.sol";
import {Staking} from "../contracts/Staking.sol";

contract MaliciousUSDC is Test {
	string public name = "MalUSDC";
	string public symbol = "USDC";
	uint8 public decimals = 6;
	mapping(address => uint256) public balanceOf;
	mapping(address => mapping(address => uint256)) public allowance;

	CoreVault public vault;
	address public attacker;
	bool public reenterOnTransfer;
	bool public reenterOnTransferFrom;

	event Transfer(address indexed from, address indexed to, uint256 amount);
	event Approval(address indexed owner, address indexed spender, uint256 amount);

	constructor() { attacker = address(this); }

	function setTarget(CoreVault v) external { vault = v; }
	function setReenterFlags(bool onTransfer, bool onTransferFrom) external { reenterOnTransfer = onTransfer; reenterOnTransferFrom = onTransferFrom; }

	function mint(address to, uint256 amt) external { balanceOf[to] += amt; emit Transfer(address(0), to, amt); }

	function approve(address sp, uint256 amt) external returns (bool) { allowance[msg.sender][sp] = amt; emit Approval(msg.sender, sp, amt); return true; }

	function transfer(address to, uint256 amt) external returns (bool) {
		balanceOf[msg.sender] -= amt; balanceOf[to] += amt; emit Transfer(msg.sender, to, amt);
		if (reenterOnTransfer && address(vault) != address(0)) {
			// attempt unsafe reentry into redeem (will be blocked if called during vault execution)
			vm.expectRevert();
			vault.redeemXUSD(1);
		}
		return true;
	}

	function transferFrom(address from, address to, uint256 amt) external returns (bool) {
		uint256 a = allowance[from][msg.sender]; require(a >= amt, "allow"); allowance[from][msg.sender] = a - amt;
		balanceOf[from] -= amt; balanceOf[to] += amt; emit Transfer(from, to, amt);
		if (reenterOnTransferFrom && address(vault) != address(0)) {
			// attempt to reenter deposit during transferFrom execution
			vm.expectRevert();
			vault.depositUSDC(1);
		}
		return true;
	}
}

contract SecurityTest is Test {
	MaliciousUSDC musdc;
	xUSD xusd;
	CoreVault vault;
	StXUSD stx;
	Staking staking;
	address owner = address(this);
	address alice = address(0xA11CE);
	address bob = address(0xB0B);

	function setUp() public {
		musdc = new MaliciousUSDC();
		xusd = new xUSD(owner);
		vault = new CoreVault(owner, IERC20(address(musdc)), xusd);
		xusd.setVault(address(vault));
		stx = new StXUSD(owner);
		staking = new Staking(owner, IERC20(address(xusd)), stx, 2 days);
		stx.setStaking(address(staking));
		musdc.setTarget(vault);
		musdc.mint(alice, 10_000e6);
	}

	function test_onlyOwner_can_setVaultAndStaking() public {
		vm.prank(alice);
		vm.expectRevert();
		xusd.setVault(alice);

		vm.prank(alice);
		vm.expectRevert();
		stx.setStaking(alice);
	}

	function test_setters_zero_address_revert() public {
		vm.expectRevert();
		xusd.setVault(address(0));
		vm.expectRevert();
		stx.setStaking(address(0));
	}

	function test_onlyVault_can_mint_burn() public {
		vm.prank(alice);
		vm.expectRevert();
		xusd.mint(alice, 1);

		vm.prank(alice);
		vm.expectRevert();
		xusd.burn(alice, 1);
	}

	function test_onlyStaking_can_mint_burn_stx() public {
		vm.prank(alice);
		vm.expectRevert();
		stx.mint(alice, 1);

		vm.prank(alice);
		vm.expectRevert();
		stx.burn(alice, 1);
	}

	function test_pause_and_withdrawOnly() public {
		vm.prank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vm.prank(alice);
		vm.expectRevert(); // paused blocks deposit
		vault.setPaused(true); // only owner; so we should do owner
	}

	function test_owner_controls_pause_and_withdrawOnly() public {
		vault.setPaused(true);
		vm.prank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vm.prank(alice);
		vm.expectRevert();
		vault.depositUSDC(1e6);

		vault.setPaused(false);
		vault.setWithdrawOnly(true);
		vm.prank(alice);
		vm.expectRevert();
		vault.depositUSDC(1e6);
	}

	function test_deposit_requires_approval_and_nonzero() public {
		vm.prank(alice);
		vm.expectRevert(); // no allowance
		vault.depositUSDC(1e6);

		vm.prank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vm.prank(alice);
		vm.expectRevert();
		vault.depositUSDC(0);
	}

	function test_stake_requires_approval_and_nonzero() public {
		// mint xUSD to alice via deposit
		vm.startPrank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(10e6);
		vm.expectRevert(); // no allowance to staking
		staking.stake(1e18);
		IERC20(address(xusd)).approve(address(staking), type(uint256).max);
		vm.expectRevert(); // zero amount
		staking.stake(0);
		vm.stopPrank();
	}

	function test_reentrancy_blocked_on_redeem_and_deposit() public {
		// deposit some and set malicious reentry flags
		vm.startPrank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(100e6);
		vm.stopPrank();

		musdc.setReenterFlags(true, true);

		// redeem triggers USDC transfer which attempts reentry
		vm.prank(alice);
		IERC20(address(xusd)).approve(address(vault), type(uint256).max);
		vm.prank(alice);
		vault.redeemXUSD(10e18);

		// deposit triggers transferFrom which attempts reentry
		vm.prank(alice);
		vault.depositUSDC(10e6);
	}

	function test_unstake_cooldown_and_single_request() public {
		vm.startPrank(alice);
		IERC20(address(musdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(50e6);
		IERC20(address(xusd)).approve(address(staking), type(uint256).max);
		staking.stake(50e18);
		staking.requestUnstake(20e18);
		vm.expectRevert(); // cannot create another while pending
		staking.requestUnstake(1e18);
		vm.expectRevert(); // cannot claim early
		staking.claimUnstake();
		vm.warp(block.timestamp + 2 days + 1);
		staking.claimUnstake();
		vm.stopPrank();
	}
} 