"use client";

import dynamic from "next/dynamic";
import { useActiveAccount, ConnectButton } from "thirdweb/react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { client, hasThirdwebClientId } from "../client";
import { base } from "thirdweb/chains";
import { useEffect, useState } from "react";
import DepositStakePanel from "@/components/DepositStakePanel";
import MissingClientIdNotice from "@/components/MissingClientIdNotice";

const LoadingAnimation = dynamic(() => import("@/components/LoadingAnimation"), { ssr: false });

export default function Dashboard() {
  const account = useActiveAccount();
  const router = useRouter();
  const [mounted, setMounted] = useState(false);
  const [timedOut, setTimedOut] = useState(false);

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (account === undefined) {
      const id = setTimeout(() => setTimedOut(true), 4000);
      return () => clearTimeout(id);
    } else {
      setTimedOut(false);
    }
  }, [account]);

  if (!mounted) return null;

  if (!hasThirdwebClientId || !client) {
    return (
      <main className="min-h-[100vh] container max-w-screen-lg mx-auto px-4 py-12">
        <div className="mx-auto max-w-2xl">
          <div className="flex items-center justify-between gap-4">
            <h1 className="text-2xl font-semibold">Dashboard</h1>
            <Link
              href="/"
              className="rounded border border-zinc-800 px-3 py-2 text-sm hover:bg-zinc-900"
            >
              Back home
            </Link>
          </div>
          <MissingClientIdNotice className="mt-8" />
        </div>
      </main>
    );
  }

  // If still unknown after timeout, send to home to retry connect
  if (account === undefined && timedOut) {
    router.replace("/");
    return null;
  }

  // Show loading state while connecting/unknown
  if (account === undefined) {
    return (
      <main className="min-h-[100vh] container max-w-screen-lg mx-auto">
        <div className="flex items-center justify-center h-[100vh]">
          <div className="text-center space-y-6">
            <div className="bg-zinc-900/50 p-8 rounded-lg border border-zinc-800">
              <LoadingAnimation />
              <h2 className="text-xl font-semibold mt-4">Connecting...</h2>
              <p className="text-zinc-400 text-sm mt-2">Please wait while we complete your sign in</p>
            </div>
          </div>
        </div>
      </main>
    );
  }

  // Immediately show home page if not connected
  if (account === null) {
    router.replace("/");
    return null;
  }

  // Show dashboard content for connected status
  return (
    <main className="min-h-[100vh] container max-w-screen-lg mx-auto">
      <nav className="p-4 flex justify-between items-center">
        <div className="flex items-center gap-4">
          <h1 className="text-xl font-semibold">Dashboard</h1>
        </div>
        <ConnectButton
          client={client}
          chain={base}
          onConnect={() => {
            try {
              window.localStorage.setItem("tw_last_wallet", "inapp");
            } catch {}
          }}
          onDisconnect={() => {
            try {
              window.localStorage.removeItem("tw_last_wallet");
            } catch {}
            router.replace("/");
          }}
        />
      </nav>

      <div className="flex flex-col items-center justify-start gap-8 py-8">
        <div className="text-center space-y-2">
          <h1 className="text-3xl font-bold">You&apos;re signed in! 🎉</h1>
          <p className="text-zinc-400">Connected to Base Network</p>
        </div>
        <DepositStakePanel />
      </div>
    </main>
  );
}
