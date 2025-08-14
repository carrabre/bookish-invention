// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract StXUSD is ERC20, Ownable {
	address public staking;
	event StakingUpdated(address indexed newStaking);

	constructor(address initialOwner) ERC20("Staked xUSD", "stXUSD") {
		_transferOwnership(initialOwner);
	}

	function setStaking(address newStaking) external onlyOwner {
		require(newStaking != address(0), "zero addr");
		staking = newStaking;
		emit StakingUpdated(newStaking);
	}

	modifier onlyStaking() {
		require(msg.sender == staking, "not staking");
		_;
	}

	function decimals() public pure override returns (uint8) {
		return 18;
	}

	function mint(address to, uint256 amount) external onlyStaking {
		_mint(to, amount);
	}

	function burn(address from, uint256 amount) external onlyStaking {
		_burn(from, amount);
	}
} 