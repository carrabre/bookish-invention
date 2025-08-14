// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/security/ReentrancyGuard.sol";

import {xUSD} from "./xUSD.sol";

contract CoreVault is Ownable, ReentrancyGuard {
	using SafeERC20 for IERC20;

	IERC20 public immutable usdc; // 6 decimals
	xUSD public immutable xusd;   // 18 decimals

	bool public isPaused; // fully paused
	bool public withdrawOnly; // disallow deposits but allow redemptions

	event Deposited(address indexed user, uint256 usdcAmount, uint256 xusdMinted);
	event Redeemed(address indexed user, uint256 xusdBurned, uint256 usdcReturned);
	event Paused(bool isPaused);
	event WithdrawOnly(bool isWithdrawOnly);

	constructor(address initialOwner, IERC20 _usdc, xUSD _xusd) {
		_transferOwnership(initialOwner);
		usdc = _usdc;
		xusd = _xusd;
	}

	modifier notPaused() {
		require(!isPaused, "paused");
		_;
	}

	function setPaused(bool p) external onlyOwner {
		isPaused = p;
		emit Paused(p);
	}

	function setWithdrawOnly(bool w) external onlyOwner {
		withdrawOnly = w;
		emit WithdrawOnly(w);
	}

	function depositUSDC(uint256 usdcAmount) external nonReentrant notPaused {
		require(!withdrawOnly, "withdraw-only");
		require(usdcAmount > 0, "amount=0");
		// Pull USDC
		usdc.safeTransferFrom(msg.sender, address(this), usdcAmount);
		// Mint xUSD 1:1 valued: convert 6 -> 18 decimals (x1e12)
		uint256 xusdAmount = usdcAmount * 1e12;
		xusd.mint(msg.sender, xusdAmount);
		emit Deposited(msg.sender, usdcAmount, xusdAmount);
	}

	function redeemXUSD(uint256 xusdAmount) external nonReentrant notPaused {
		require(xusdAmount > 0, "amount=0");
		// Burn xUSD from user
		xusd.burn(msg.sender, xusdAmount);
		// Return USDC 18 -> 6 decimals
		uint256 usdcAmount = xusdAmount / 1e12;
		usdc.safeTransfer(msg.sender, usdcAmount);
		emit Redeemed(msg.sender, xusdAmount, usdcAmount);
	}
} 