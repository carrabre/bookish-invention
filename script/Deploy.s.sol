// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {console2 as console} from "forge-std/console2.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {xUSD} from "../contracts/xUSD.sol";
import {CoreVault} from "../contracts/CoreVault.sol";
import {StXUSD} from "../contracts/StXUSD.sol";
import {Staking} from "../contracts/Staking.sol";

contract Deploy is Script {
	function run() external {
		address owner = vm.envAddress("OWNER_ADDRESS");
		address usdc = vm.envAddress("USDC_ADDRESS");
		uint256 unstakeDelay = vm.envUint("UNSTAKE_DELAY_SECONDS");

		vm.startBroadcast();

		xUSD xusd = new xUSD(owner);
		CoreVault vault = new CoreVault(owner, IERC20(usdc), xusd);
		xusd.setVault(address(vault));

		StXUSD stx = new StXUSD(owner);
		Staking staking = new Staking(owner, IERC20(address(xusd)), stx, unstakeDelay);
		stx.setStaking(address(staking));

		console.log("xUSD:", address(xusd));
		console.log("CoreVault:", address(vault));
		console.log("StXUSD:", address(stx));
		console.log("Staking:", address(staking));

		vm.stopBroadcast();
	}
} 