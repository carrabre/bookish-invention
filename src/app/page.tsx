"use client";

import { ConnectButton, useActiveAccount, useConnect } from "thirdweb/react";
import { client, hasThirdwebClientId } from "./client";
import { inAppWallet } from "thirdweb/wallets";
import { useEffect, useRef } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { base } from "thirdweb/chains";
import MissingClientIdNotice from "@/components/MissingClientIdNotice";

const wallets = [
  inAppWallet({
    auth: {
      options: ["google", "apple", "email"],
    },
  }),
];

// New name & tagline
const BRAND_NAME = "DeltaForge";
const TAGLINE = "Delta-neutral stable yield, on Base.";

export default function Home() {
  const { isConnecting } = useConnect();
  const account = useActiveAccount();
  const router = useRouter();
  const hasNavigatedRef = useRef(false);

  useEffect(() => {
    if (account && !hasNavigatedRef.current) {
      hasNavigatedRef.current = true;
      router.replace("/dashboard");
    }
  }, [account, router]);

  return (
    <main className="min-h-[100vh] container max-w-screen-lg mx-auto">
      {/* Hidden prefetch link to warm the dashboard route */}
      <Link href="/dashboard" prefetch className="hidden" aria-hidden="true">
        Prefetch Dashboard
      </Link>

      {/* Navigation bar with sign in button */}
      <nav className="p-4 flex justify-between items-center">
        <div className="flex items-center gap-2">
          <div className="h-8 w-8 rounded bg-blue-600/20 border border-blue-500/30" />
          <span className="text-sm font-semibold tracking-wide text-zinc-300">{BRAND_NAME}</span>
        </div>
        {hasThirdwebClientId && client ? (
          <ConnectButton
            client={client}
            wallets={wallets}
            chain={base}
            onConnect={() => {
              try {
                window.localStorage.setItem("tw_last_wallet", "inapp");
              } catch {}
              if (!hasNavigatedRef.current) {
                hasNavigatedRef.current = true;
                router.replace("/dashboard");
              }
            }}
            onDisconnect={() => {
              try {
                window.localStorage.removeItem("tw_last_wallet");
              } catch {}
            }}
            appMetadata={{
              name: BRAND_NAME,
              url: "https://example.com",
            }}
          />
        ) : (
          <span className="rounded border border-amber-500/30 bg-amber-500/10 px-3 py-2 text-xs font-medium text-amber-100">
            Wallet auth disabled
          </span>
        )}
      </nav>

      {/* Hero */}
      <div className="flex items-center justify-center">
        <div className="py-20 text-center max-w-2xl">
          <h1 className="text-4xl md:text-6xl font-bold tracking-tight text-zinc-100">
            {BRAND_NAME}
          </h1>
          <p className="mt-4 text-zinc-400 text-lg">{TAGLINE}</p>
          <div className="mt-8 flex items-center justify-center gap-4">
            <Link href="/dashboard" className="px-5 py-2 rounded bg-blue-600 hover:bg-blue-500 text-white text-sm border border-blue-500/40">
              Open App
            </Link>
            <a href="https://base.org" target="_blank" className="px-5 py-2 rounded border border-zinc-800 text-sm hover:bg-zinc-900">
              Learn more
            </a>
          </div>
          <div className="mt-12 grid grid-cols-1 md:grid-cols-3 gap-4 text-left">
            <FeatureCard title="USD-pegged" description="Mint and redeem xUSD 1:1 with USDC." />
            <FeatureCard title="Delta neutral" description="LP fees from Uniswap v3 with off-chain hedging." />
            <FeatureCard title="Stake for yield" description="Stake xUSD to earn protocol yield and fees." />
          </div>
          {!hasThirdwebClientId ? (
            <MissingClientIdNotice className="mt-8" />
          ) : null}
        </div>
      </div>
    </main>
  );
}

function FeatureCard(props: { title: string; description: string }) {
  return (
    <div className="border border-zinc-800 rounded-lg p-4 bg-zinc-900/30">
      <div className="text-sm font-semibold">{props.title}</div>
      <div className="text-sm text-zinc-400 mt-1">{props.description}</div>
    </div>
  );
}
