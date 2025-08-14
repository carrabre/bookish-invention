// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/security/ReentrancyGuard.sol";

import {StXUSD} from "./StXUSD.sol";

contract Staking is Ownable, ReentrancyGuard {
	using SafeERC20 for IERC20;

	IERC20 public immutable xusd;
	StXUSD public immutable stXusd;

	uint256 public unstakeDelay; // seconds

	struct UnstakeRequest {
		uint256 amount;
		uint256 claimableAt;
	}

	mapping(address => UnstakeRequest) public requests;

	event Staked(address indexed user, uint256 amount);
	event UnstakeRequested(address indexed user, uint256 amount, uint256 claimableAt);
	event UnstakeClaimed(address indexed user, uint256 amount);
	
	constructor(address initialOwner, IERC20 _xusd, StXUSD _stXusd, uint256 _unstakeDelay) {
		_transferOwnership(initialOwner);
		xusd = _xusd;
		stXusd = _stXusd;
		unstakeDelay = _unstakeDelay;
	}

	function setUnstakeDelay(uint256 d) external onlyOwner { unstakeDelay = d; }

	function stake(uint256 amount) external nonReentrant {
		require(amount > 0, "amount=0");
		xusd.safeTransferFrom(msg.sender, address(this), amount);
		stXusd.mint(msg.sender, amount);
		emit Staked(msg.sender, amount);
	}

	function requestUnstake(uint256 amount) external nonReentrant {
		require(amount > 0, "amount=0");
		// burn stXUSD immediately to start cooldown
		stXusd.burn(msg.sender, amount);
		UnstakeRequest storage r = requests[msg.sender];
		require(r.amount == 0, "pending request");
		r.amount = amount;
		r.claimableAt = block.timestamp + unstakeDelay;
		emit UnstakeRequested(msg.sender, amount, r.claimableAt);
	}

	function claimUnstake() external nonReentrant {
		UnstakeRequest storage r = requests[msg.sender];
		require(r.amount > 0, "no request");
		require(block.timestamp >= r.claimableAt, "cooldown");
		uint256 amt = r.amount;
		r.amount = 0;
		r.claimableAt = 0;
		IERC20(xusd).safeTransfer(msg.sender, amt);
		emit UnstakeClaimed(msg.sender, amt);
	}
} 