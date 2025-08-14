// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {stdJson} from "forge-std/StdJson.sol";

library DeployConfigLib {
	using stdJson for string;

	struct DeployConfig {
		address owner;
		address usdc;
		uint256 unstakeDelay;
		bytes32 salt;
	}

	function _configPath(uint256 chainId) internal pure returns (string memory) {
		if (chainId == 8453) {
			return string.concat("script/config/", "base.json");
		} else if (chainId == 84532) {
			return string.concat("script/config/", "base-sepolia.json");
		}
		return string.concat("script/config/", "default.json");
	}

	function loadConfig(Script vm_) internal view returns (DeployConfig memory cfg) {
		// Defaults from config file
		string memory path = _configPath(block.chainid);
		if (vm_.exists(path)) {
			string memory raw = vm_.readFile(path);
			if (raw.parseRaw(".owner").length > 0) {
				cfg.owner = raw.readAddress(".owner");
			}
			if (raw.parseRaw(".usdc").length > 0) {
				cfg.usdc = raw.readAddress(".usdc");
			}
			if (raw.parseRaw(".unstakeDelay").length > 0) {
				cfg.unstakeDelay = uint256(raw.readUint(".unstakeDelay"));
			}
			if (raw.parseRaw(".salt").length > 0) {
				cfg.salt = bytes32(raw.readBytes32(".salt"));
			}
		}

		// Overrides via env
		try vm_.envAddress("OWNER_ADDRESS") returns (address owner) {
			cfg.owner = owner;
		} catch {}
		try vm_.envAddress("USDC_ADDRESS") returns (address usdcAddr) {
			cfg.usdc = usdcAddr;
		} catch {}
		try vm_.envUint("UNSTAKE_DELAY_SECONDS") returns (uint256 delay) {
			cfg.unstakeDelay = delay;
		} catch {}
		// SALT_STRING or SALT_HEX
		try vm_.envString("SALT_STRING") returns (string memory saltStr) {
			cfg.salt = keccak256(bytes(saltStr));
		} catch {
			try vm_.envBytes32("SALT_HEX") returns (bytes32 saltHex) {
				cfg.salt = saltHex;
			} catch {}
		}

		// Sensible fallbacks
		if (cfg.unstakeDelay == 0) cfg.unstakeDelay = 2 days;
		if (cfg.owner == address(0)) cfg.owner = vm_.envAddress("OWNER_ADDRESS");
		if (cfg.salt == bytes32(0)) cfg.salt = keccak256(abi.encodePacked(cfg.owner, block.chainid));
	}
} 