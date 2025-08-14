// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {stdJson} from "forge-std/StdJson.sol";
import {console2 as console} from "forge-std/console2.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {xUSD} from "../contracts/xUSD.sol";
import {CoreVault} from "../contracts/CoreVault.sol";
import {StXUSD} from "../contracts/StXUSD.sol";
import {Staking} from "../contracts/Staking.sol";
import {DeployConfigLib} from "./Config.s.sol";

contract DeployCreate2 is Script {
	using stdJson for string;

	function _saveDeployment(
		address xusd,
		address vault,
		address stx,
		address staking
	) internal {
		string memory outPath = string.concat("src/lib/deployments/", vm.toString(block.chainid), ".json");
		string memory obj = "{}";
		obj = obj.serialize("", "chainId", block.chainid);
		obj = obj.serialize("", "xUSD", xusd);
		obj = obj.serialize("", "CoreVault", vault);
		obj = obj.serialize("", "StXUSD", stx);
		obj = obj.serialize("", "Staking", staking);
		obj = obj.serialize("", "timestamp", block.timestamp);
		obj = obj.serialize("", "txSender", tx.origin);
		string memory finalJson = obj;
		vm.writeJson(finalJson, outPath);
		console.log("Saved deployment artifact:", outPath);
	}

	function run() external {
		DeployConfigLib.DeployConfig memory cfg = DeployConfigLib.loadConfig(this);

		bytes32 salt = cfg.salt;
		require(salt != bytes32(0), "salt=0");

		vm.startBroadcast();

		xUSD xusd = new xUSD{salt: salt}(cfg.owner);
		CoreVault vault = new CoreVault{salt: keccak256(abi.encode(salt, "vault"))}(cfg.owner, IERC20(cfg.usdc), xusd);
		xusd.setVault(address(vault));

		StXUSD stx = new StXUSD{salt: keccak256(abi.encode(salt, "stx"))}(cfg.owner);
		Staking staking = new Staking{salt: keccak256(abi.encode(salt, "staking"))}(cfg.owner, IERC20(address(xusd)), stx, cfg.unstakeDelay);
		stx.setStaking(address(staking));

		console.log("xUSD:", address(xusd));
		console.log("CoreVault:", address(vault));
		console.log("StXUSD:", address(stx));
		console.log("Staking:", address(staking));

		vm.stopBroadcast();

		_saveDeployment(address(xusd), address(vault), address(stx), address(staking));
	}
} 