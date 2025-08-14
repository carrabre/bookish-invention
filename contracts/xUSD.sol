// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract xUSD is ERC20, Ownable {
	address public vault;

	event VaultUpdated(address indexed newVault);

	constructor(address initialOwner) ERC20("xUSD", "xUSD") {
		_transferOwnership(initialOwner);
	}

	modifier onlyVault() {
		require(msg.sender == vault, "Not vault");
		_;
	}

	function setVault(address newVault) external onlyOwner {
		require(newVault != address(0), "zero addr");
		vault = newVault;
		emit VaultUpdated(newVault);
	}

	function decimals() public pure override returns (uint8) {
		return 18;
	}

	function mint(address to, uint256 amount) external onlyVault {
		_mint(to, amount);
	}

	function burn(address from, uint256 amount) external onlyVault {
		_burn(from, amount);
	}
} 