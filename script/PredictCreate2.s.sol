// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {console2 as console} from "forge-std/console2.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {xUSD} from "../contracts/xUSD.sol";
import {CoreVault} from "../contracts/CoreVault.sol";
import {StXUSD} from "../contracts/StXUSD.sol";
import {Staking} from "../contracts/Staking.sol";
import {DeployConfigLib} from "./Config.s.sol";

contract PredictCreate2 is Script {
	function _computeCreate2(address deployer, bytes32 salt, bytes32 initCodeHash) internal pure returns (address) {
		return address(uint160(uint256(keccak256(abi.encodePacked(bytes1(0xff), deployer, salt, initCodeHash)))));
	}

	function run() external view {
		DeployConfigLib.DeployConfig memory cfg = DeployConfigLib.loadConfig(this);

		address deployer;
		// Prefer DEPLOYER_ADDRESS override; else derive from PRIVATE_KEY if provided
		try this.vm().envAddress("DEPLOYER_ADDRESS") returns (address dep) {
			deployer = dep;
		} catch {
			try this.vm().envUint("PRIVATE_KEY") returns (uint256 pk) {
				deployer = vm.addr(pk);
			} catch {
				revert("Provide DEPLOYER_ADDRESS or PRIVATE_KEY env");
			}
		}

		bytes memory xusdInit = abi.encodePacked(type(xUSD).creationCode, abi.encode(cfg.owner));
		bytes32 xusdHash = keccak256(xusdInit);
		address xusdAddr = _computeCreate2(deployer, cfg.salt, xusdHash);

		bytes32 vaultSalt = keccak256(abi.encode(cfg.salt, "vault"));
		bytes memory vaultInit = abi.encodePacked(type(CoreVault).creationCode, abi.encode(cfg.owner, IERC20(cfg.usdc), xUSD(address(0)))) ;
		// Note: CoreVault constructor expects xUSD address; runtime uses xusdAddr. For address prediction, replacing with zero keeps hash off by param. We instead recompute with actual xusdAddr by patching argument encoding in memory:
		vaultInit = abi.encodePacked(type(CoreVault).creationCode, abi.encode(cfg.owner, IERC20(cfg.usdc), xUSD(xusdAddr)));
		bytes32 vaultHash = keccak256(vaultInit);
		address vaultAddr = _computeCreate2(deployer, vaultSalt, vaultHash);

		bytes32 stxSalt = keccak256(abi.encode(cfg.salt, "stx"));
		bytes memory stxInit = abi.encodePacked(type(StXUSD).creationCode, abi.encode(cfg.owner));
		bytes32 stxHash = keccak256(stxInit);
		address stxAddr = _computeCreate2(deployer, stxSalt, stxHash);

		bytes32 stakingSalt = keccak256(abi.encode(cfg.salt, "staking"));
		bytes memory stakingInit = abi.encodePacked(type(Staking).creationCode, abi.encode(cfg.owner, IERC20(xusdAddr), StXUSD(stxAddr), cfg.unstakeDelay));
		bytes32 stakingHash = keccak256(stakingInit);
		address stakingAddr = _computeCreate2(deployer, stakingSalt, stakingHash);

		console.log("ChainId:", block.chainid);
		console.log("Deployer:", deployer);
		console.log("xUSD:", xusdAddr);
		console.log("CoreVault:", vaultAddr);
		console.log("StXUSD:", stxAddr);
		console.log("Staking:", stakingAddr);
	}
} 