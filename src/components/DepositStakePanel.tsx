"use client";

import { useState } from "react";
import { useActiveAccount, useWalletBalance } from "thirdweb/react";
import {
  prepareContractCall,
  getContract,
  sendTransaction,
  type ThirdwebClient,
} from "thirdweb";
import { client } from "@/app/client";
import { base } from "thirdweb/chains";
import MissingClientIdNotice from "@/components/MissingClientIdNotice";

// TODO: Replace with your deployed addresses
const CORE_VAULT_ADDRESS = process.env.NEXT_PUBLIC_CORE_VAULT_ADDRESS || "0x0000000000000000000000000000000000000000";
const STAKING_ADDRESS = process.env.NEXT_PUBLIC_STAKING_ADDRESS || "0x0000000000000000000000000000000000000000";
const USDC_ADDRESS = process.env.NEXT_PUBLIC_USDC_ADDRESS || "0x0000000000000000000000000000000000000000";
const XUSD_ADDRESS = process.env.NEXT_PUBLIC_XUSD_ADDRESS || "0x0000000000000000000000000000000000000000";

import CoreVaultAbi from "@/lib/abi/CoreVault.json";
import StakingAbi from "@/lib/abi/Staking.json";

export default function DepositStakePanel() {
	if (!client) {
		return <MissingClientIdNotice />;
	}

	return <DepositStakePanelContent client={client} />;
}

function DepositStakePanelContent({ client }: { client: ThirdwebClient }) {
	const account = useActiveAccount();
	const [usdcAmount, setUsdcAmount] = useState("");
	const [stakeAmount, setStakeAmount] = useState("");
	const [isSubmitting, setIsSubmitting] = useState(false);

	const { data: usdcBal } = useWalletBalance({ client, chain: base, address: account?.address, tokenAddress: USDC_ADDRESS });

	async function handleDeposit() {
		if (!account) return;
		const amt = usdcAmount.trim();
		if (!amt || isNaN(Number(amt))) return;
		setIsSubmitting(true);
		try {
			const vault = getContract({ client, address: CORE_VAULT_ADDRESS, chain: base, abi: CoreVaultAbi as any });
			// Approve USDC first using ERC20 ABI (skip here for brevity, assume user has pre-approved via wallet UI)
			const call = prepareContractCall({ contract: vault, method: "function depositUSDC(uint256)", params: [BigInt(Math.floor(Number(amt) * 1e6))] });
			await sendTransaction({ transaction: call, account });
			setUsdcAmount("");
			// eslint-disable-next-line no-alert
			alert("Deposit submitted");
		} catch (e: any) {
			// eslint-disable-next-line no-alert
			alert(e?.message || "Deposit failed");
		} finally {
			setIsSubmitting(false);
		}
	}

	async function handleStake() {
		if (!account) return;
		const amt = stakeAmount.trim();
		if (!amt || isNaN(Number(amt))) return;
		setIsSubmitting(true);
		try {
			const staking = getContract({ client, address: STAKING_ADDRESS, chain: base, abi: StakingAbi as any });
			const call = prepareContractCall({ contract: staking, method: "function stake(uint256)", params: [BigInt(Math.floor(Number(amt) * 1e18))] });
			await sendTransaction({ transaction: call, account });
			setStakeAmount("");
			// eslint-disable-next-line no-alert
			alert("Stake submitted");
		} catch (e: any) {
			// eslint-disable-next-line no-alert
			alert(e?.message || "Stake failed");
		} finally {
			setIsSubmitting(false);
		}
	}

	return (
		<div className="bg-zinc-900/50 p-6 rounded-lg border border-zinc-800 w-full max-w-xl text-left">
			<h2 className="text-lg font-semibold mb-4">Deposit & Stake</h2>

			<div className="space-y-2 mb-6">
				<label className="text-sm text-zinc-400">Deposit USDC (6 decimals)</label>
				<div className="flex gap-2">
					<input
						type="text"
						value={usdcAmount}
						onChange={(e) => setUsdcAmount(e.target.value)}
						placeholder="0.00"
						className="flex-1 bg-zinc-950 border border-zinc-800 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-zinc-700"
					/>
					<button
						onClick={handleDeposit}
						disabled={isSubmitting || !account}
						className="px-4 py-2 rounded bg-blue-600 hover:bg-blue-500 disabled:opacity-50"
					>
						Deposit
					</button>
				</div>
				<p className="text-xs text-zinc-500">Balance: {usdcBal ? Number(usdcBal.displayValue).toFixed(2) : "-"} {usdcBal?.symbol || "USDC"}</p>
			</div>

			<div className="space-y-2">
				<label className="text-sm text-zinc-400">Stake xUSD</label>
				<div className="flex gap-2">
					<input
						type="text"
						value={stakeAmount}
						onChange={(e) => setStakeAmount(e.target.value)}
						placeholder="0.00"
						className="flex-1 bg-zinc-950 border border-zinc-800 rounded px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-zinc-700"
					/>
					<button
						onClick={handleStake}
						disabled={isSubmitting || !account}
						className="px-4 py-2 rounded bg-green-600 hover:bg-green-500 disabled:opacity-50"
					>
						Stake
					</button>
				</div>
			</div>
		</div>
	);
} 
