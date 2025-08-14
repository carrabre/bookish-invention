// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {console2 as console} from "forge-std/console2.sol";

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {xUSD} from "../contracts/xUSD.sol";
import {CoreVault} from "../contracts/CoreVault.sol";
import {StXUSD} from "../contracts/StXUSD.sol";
import {Staking} from "../contracts/Staking.sol";

contract USDCMock {
	string public name = "Mock USDC";
	string public symbol = "USDC";
	uint8 public decimals = 6;
	mapping(address => uint256) public balanceOf;
	mapping(address => mapping(address => uint256)) public allowance;
	event Transfer(address indexed from, address indexed to, uint256 amount);
	event Approval(address indexed owner, address indexed spender, uint256 amount);
	function mint(address to, uint256 amt) external { balanceOf[to] += amt; emit Transfer(address(0), to, amt); }
	function transfer(address to, uint256 amt) external returns (bool) { balanceOf[msg.sender] -= amt; balanceOf[to] += amt; emit Transfer(msg.sender, to, amt); return true; }
	function approve(address sp, uint256 amt) external returns (bool) { allowance[msg.sender][sp] = amt; emit Approval(msg.sender, sp, amt); return true; }
	function transferFrom(address from, address to, uint256 amt) external returns (bool) { uint256 a = allowance[from][msg.sender]; require(a >= amt, "allow"); allowance[from][msg.sender] = a - amt; balanceOf[from] -= amt; balanceOf[to] += amt; emit Transfer(from, to, amt); return true; }
}

contract CoreTest is Test {
	USDCMock usdc;
	xUSD xusd;
	CoreVault vault;
	StXUSD stx;
	Staking staking;
	address user = address(0xBEEF);

	function setUp() public {
		usdc = new USDCMock();
		xusd = new xUSD(address(this));
		vault = new CoreVault(address(this), IERC20(address(usdc)), xusd);
		xusd.setVault(address(vault));
		stx = new StXUSD(address(this));
		staking = new Staking(address(this), IERC20(address(xusd)), stx, 1 days);
		stx.setStaking(address(staking));
		usdc.mint(user, 1_000_000e6);
	}

	function test_deposit_and_mint() public {
		vm.startPrank(user);
		IERC20(address(usdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(100e6);
		assertEq(IERC20(address(xusd)).balanceOf(user), 100e18);
		assertEq(usdc.balanceOf(address(vault)), 100e6);
		vm.stopPrank();
	}

	function test_redeem() public {
		vm.startPrank(user);
		IERC20(address(usdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(200e6);
		// burn 150 xUSD
		IERC20(address(xusd)).approve(address(vault), type(uint256).max);
		vault.redeemXUSD(150e18);
		assertEq(usdc.balanceOf(address(vault)), 50e6);
		assertEq(usdc.balanceOf(user), 1_000_000e6 - 200e6 + 150e6);
		vm.stopPrank();
	}

	function test_stake_and_unstake_flow() public {
		vm.startPrank(user);
		IERC20(address(usdc)).approve(address(vault), type(uint256).max);
		vault.depositUSDC(100e6);
		IERC20(address(xusd)).approve(address(staking), type(uint256).max);
		staking.stake(100e18);
		assertEq(stx.balanceOf(user), 100e18);
		staking.requestUnstake(60e18);
		assertEq(stx.balanceOf(user), 40e18);
		vm.warp(block.timestamp + 1 days + 1);
		staking.claimUnstake();
		assertEq(IERC20(address(xusd)).balanceOf(user), 60e18);
		vm.stopPrank();
	}
} 