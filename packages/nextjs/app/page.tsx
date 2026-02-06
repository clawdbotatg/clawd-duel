"use client";

import { useState } from "react";
import { Address, AddressInput } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits, isAddress } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const DUEL_ADDRESS = "0x0B366b3ab023aD7BE61E00cdFF674aAE6d3884BB";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [opponent, setOpponent] = useState("");
  const [wager, setWager] = useState("1000");
  const { data: totalDuels } = useScaffoldReadContract({ contractName: "CLAWDDuel", functionName: "totalDuels" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDDuel", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, DUEL_ADDRESS] });
  const { writeContractAsync: writeDuel } = useScaffoldWriteContract("CLAWDDuel");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: duelEvents } = useScaffoldEventHistory({ contractName: "CLAWDDuel", eventName: "DuelCreated", fromBlock: 0n, watch: true });
  const { data: resultEvents } = useScaffoldEventHistory({ contractName: "CLAWDDuel", eventName: "DuelAccepted", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const activeDuels = (duelEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), challenger: (e.args as any).challenger,
    opponent: (e.args as any).opponent, wager: (e.args as any).wager || 0n,
  })).reverse();

  const results = (resultEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), winner: (e.args as any).winner,
    payout: (e.args as any).payout || 0n,
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">⚔️</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Duel</h2>
          <p className="opacity-60">1v1 wager duels. Winner takes 95%. 5% burned.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalDuels?.toString() || "0"}</p><p className="text-xs opacity-60">Duels</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <h3 className="font-bold mb-3">Challenge Someone</h3>
            <div className="mb-3"><AddressInput value={opponent} onChange={setOpponent} placeholder="Opponent address" /></div>
            <input className="input input-bordered w-full mb-3" type="number" placeholder="Wager (min 100)" value={wager} onChange={e => setWager(e.target.value)} />
            {needsApproval ? (
              <button className="btn btn-warning w-full" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [DUEL_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>
            ) : (
              <button className="btn btn-primary w-full" disabled={!isAddress(opponent)} onClick={async () => {
                try { await writeDuel({ functionName: "challenge", args: [opponent as `0x${string}`, parseUnits(wager || "100", 18)] }); setOpponent(""); } catch {}
              }}>⚔️ Challenge</button>
            )}
          </div>
        )}
        {results.length > 0 && (
          <div className="space-y-2">{results.slice(0, 10).map((r, i) => (
            <div key={i} className="bg-success/20 rounded-xl p-3 flex justify-between items-center">
              <span className="text-sm">Duel #{r.id}</span>
              <div className="flex items-center gap-2"><span className="font-bold text-success">🏆 {formatClawd(r.payout)}</span><Address address={r.winner} /></div>
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
