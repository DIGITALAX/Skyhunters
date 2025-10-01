"use client";

import useMarket from "@/app/components/Market/hooks/useMarket";
import { useParams } from "next/navigation";
import { formatEther } from "viem";
import { getCurrentNetwork } from "@/app/lib/constants";
import { useContext } from "react";
import { AppContext } from "@/app/lib/Providers";

export default function Market() {
  const { marketId } = useParams();
  const network = getCurrentNetwork();
  const context = useContext(AppContext);
  const {
    marketLoading,
    market,
    executeLoading,
    createProposal,
    disputeProposal,
    settleExpiredDispute,
    voteOnProposal,
    executeDecision,
    proposeBlacklist,
    voteOnBlacklist,
    executeBlacklist,
    proposalLoading,
    timeUntilEnd,
    daysLeft,
    hoursLeft,
    minutesLeft,
    setOrderType,
    orderType,
    amount,
    setAmount,
    price,
    setPrice,
    handlePlaceOrder,
    side,
    setSide,
    setOutcome,
    outcome,
    proposalAnswer,
    setProposalAnswer,
    proposalMonaAmount,
    setProposalMonaAmount,
    disputeMonaAmount,
    setDisputeMonaAmount,
    blacklistReason,
    setBlacklistReason,
    canSettle,
  } = useMarket(Number(marketId));

  if (marketLoading)
    return (
      <div className="border-2 border-gray-400 p-4 bg-gray-100">Loading...</div>
    );
  if (!market)
    return (
      <div className="border-2 border-gray-400 p-4 bg-gray-100">
        Market not found
      </div>
    );

  return (
    <main className="border-2 border-gray-400 p-4 bg-gray-100 min-h-screen">
      <div className="border border-gray-400 bg-white p-3 mb-3">
        <h1 className="text-lg font-bold text-blue-800 mb-2">
          {market.question}
        </h1>

        <div className="text-sm space-y-1 border-t border-gray-300 pt-2">
          <div>
            Creator:{" "}
            <a
              href={`${network.blockExplorer}/address/${market.creator}`}
              target="_blank"
              rel="noopener noreferrer"
              className="text-blue-600 hover:underline"
            >
              {market.creator.slice(0, 6)}...{market.creator.slice(-4)}
            </a>
          </div>
          <div>Volume: {formatEther(BigInt(market.totalVolume))} MONA</div>
          <div>Fees: {formatEther(BigInt(market.marketFees))} MONA</div>
          <div>
            Created:{" "}
            {new Date(parseInt(market.blockTimestamp) * 1000).toLocaleString()}{" "}
            |{" "}
            <a
              href={`${network.blockExplorer}/tx/${market.transactionHash}`}
              target="_blank"
              rel="noopener noreferrer"
              className="text-blue-600 hover:underline"
            >
              TX: {market.transactionHash.slice(0, 6)}...
              {market.transactionHash.slice(-4)}
            </a>
          </div>
          <div className="font-bold">
            {market.isFinalized ? (
              <span>
                FINALIZED: {market.finalAnswer === "1" ? "YES" : "NO"}
              </span>
            ) : market.isBlacklisted ? (
              <span>BLACKLISTED</span>
            ) : timeUntilEnd > 0 ? (
              <span>
                Ends in: {daysLeft}d {hoursLeft}h {minutesLeft}m
              </span>
            ) : (
              <span>ENDED - Awaiting Resolution</span>
            )}
          </div>
        </div>
      </div>

      {market.proposal && (
        <div className="border border-gray-400 bg-white p-2 mb-3 text-sm">
          <div className="font-bold mb-1">ACTIVE PROPOSAL</div>
          <div>Proposer: {market.proposal.proposer.slice(0, 8)}...</div>
          <div>Answer: {market.proposal.answer === "1" ? "YES" : "NO"}</div>
          <div>
            Bond Amount: {formatEther(BigInt(market.proposal.proposerBondId))}{" "}
            MONA
          </div>
          <div>
            Expires:{" "}
            {new Date(
              parseInt(market.proposal.livenessEnds) * 1000
            ).toLocaleString()}
          </div>

          {market.proposal.disputed ? (
            <div className="mt-1">
              DISPUTED by {market.proposal.disputer.slice(0, 8)}...
              <div>
                Dispute Bond:{" "}
                {formatEther(BigInt(market.proposal.disputerBondId))} MONA
              </div>
              {market.isEscalated && <div>→ ESCALATED TO COUNCIL</div>}
              {canSettle && (
                <button
                  onClick={() =>
                    settleExpiredDispute(parseInt(market.marketId))
                  }
                  disabled={executeLoading}
                  className="mt-2 w-full bg-red-800 text-white py-1 disabled:opacity-50 text-xs"
                >
                  {executeLoading ? "SETTLING..." : "SETTLE EXPIRED DISPUTE"}
                </button>
              )}
            </div>
          ) : (
            <div className="mt-2 space-y-1">
              <div className="font-bold">DISPUTE THIS PROPOSAL</div>
              <input
                type="text"
                placeholder="MONA amount for dispute"
                value={disputeMonaAmount}
                onChange={(e) => {
                  const value = e.target.value;
                  if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                    setDisputeMonaAmount(value);
                  } else {
                    context?.showError("Please enter a valid number");
                  }
                }}
                className="w-full p-1 border border-gray-400 text-xs"
              />
              <button
                onClick={() => {
                  if (!market.proposal) {
                    context?.showError("No active proposal to dispute");
                    return;
                  }

                  const livenessEnds = parseInt(market.proposal.livenessEnds) * 1000;
                  const now = Date.now();
                  if (now > livenessEnds) {
                    context?.showError("Dispute window has ended");
                    return;
                  }

                  disputeProposal(
                    parseInt(market.marketId),
                    BigInt(parseFloat(disputeMonaAmount) * 10 ** 18)
                  );
                }}
                disabled={executeLoading || !disputeMonaAmount}
                className="w-full bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
              >
                {executeLoading ? "DISPUTING..." : "DISPUTE PROPOSAL"}
              </button>
            </div>
          )}
        </div>
      )}

      {market.decision && (
        <div className="border border-gray-400 bg-white p-2 mb-3 text-sm">
          <div className="font-bold mb-1">COUNCIL DECISION</div>
          <div>
            Answer: {market.decision.proposedAnswer === "1" ? "YES" : "NO"}
          </div>
          <div>
            Votes: YES={market.decision.yesVotes} NO={market.decision.noVotes}
          </div>
          <div>
            Deadline:{" "}
            {new Date(
              parseInt(market.decision.deadline) * 1000
            ).toLocaleString()}
          </div>

          {market.decision.executed ? (
            <div className="mt-1 font-bold">EXECUTED</div>
          ) : (
            <div className="mt-2 space-y-1">
              <div className="font-bold">COUNCIL VOTE</div>
              <div className="flex gap-1">
                <button
                  onClick={() =>
                    voteOnProposal(parseInt(market.decision!.requestId), true)
                  }
                  disabled={executeLoading}
                  className="flex-1 bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
                >
                  VOTE YES
                </button>
                <button
                  onClick={() =>
                    voteOnProposal(parseInt(market.decision!.requestId), false)
                  }
                  disabled={executeLoading}
                  className="flex-1 bg-gray-400 text-white py-1 disabled:opacity-50 text-xs"
                >
                  VOTE NO
                </button>
              </div>
              <button
                onClick={() =>
                  executeDecision(parseInt(market.decision!.requestId))
                }
                disabled={executeLoading}
                className="w-full bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
              >
                {executeLoading ? "EXECUTING..." : "EXECUTE DECISION"}
              </button>
            </div>
          )}
        </div>
      )}

      {market.blacklistVote && (
        <div className="border border-gray-400 bg-white p-2 mb-3 text-sm">
          <div className="font-bold mb-1">BLACKLIST VOTE</div>
          <div>Proposer: {market.blacklistVote.proposer.slice(0, 8)}...</div>
          <div>Reason: {market.blacklistVote.reason}</div>
          <div>
            Votes: YES={market.blacklistVote.yesVotes} NO=
            {market.blacklistVote.noVotes}
          </div>
          <div>
            Deadline:{" "}
            {new Date(
              parseInt(market.blacklistVote.deadline) * 1000
            ).toLocaleString()}
          </div>

          {market.blacklistVote.executed ? (
            <div className="mt-1 font-bold">EXECUTED - MARKET BLACKLISTED</div>
          ) : (
            <div className="mt-2 space-y-1">
              <div className="font-bold">COUNCIL VOTE</div>
              <div className="flex gap-1">
                <button
                  onClick={() =>
                    voteOnBlacklist(parseInt(market.marketId), true)
                  }
                  disabled={executeLoading}
                  className="flex-1 bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
                >
                  VOTE YES
                </button>
                <button
                  onClick={() =>
                    voteOnBlacklist(parseInt(market.marketId), false)
                  }
                  disabled={executeLoading}
                  className="flex-1 bg-gray-400 text-white py-1 disabled:opacity-50 text-xs"
                >
                  VOTE NO
                </button>
              </div>
              <button
                onClick={() => executeBlacklist(parseInt(market.marketId))}
                disabled={executeLoading}
                className="w-full bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
              >
                {executeLoading ? "EXECUTING..." : "EXECUTE BLACKLIST"}
              </button>
            </div>
          )}
        </div>
      )}

      {!market.isBlacklisted && !market.blacklistVote && (
        <div className="border border-gray-400 bg-white p-3 mb-3">
          <div className="font-bold text-blue-800 mb-2">PROPOSE BLACKLIST</div>

          <input
            type="text"
            placeholder="Reason for blacklist"
            value={blacklistReason}
            onChange={(e) => setBlacklistReason(e.target.value)}
            className="w-full p-1 border border-gray-400 mb-2 text-xs"
          />

          <button
            onClick={() => {
              if (timeUntilEnd <= 0) {
                context?.showError(
                  "Cannot propose blacklist on expired markets"
                );
                return;
              }

              if (!context?.roles?.blacklister) {
                context?.showError(
                  "You must have Blacklister role to propose blacklist"
                );
                return;
              }

              proposeBlacklist(parseInt(market.marketId), blacklistReason);
            }}
            disabled={executeLoading || !blacklistReason}
            className="w-full bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
          >
            {executeLoading ? "PROPOSING..." : "SUBMIT BLACKLIST PROPOSAL"}
          </button>
        </div>
      )}

      {!market.isFinalized && !market.isBlacklisted && (
        <div className="border border-gray-400 bg-white p-3 mb-3">
          <h2 className="font-bold text-blue-800 mb-2">PLACE ORDER</h2>

          <div className="flex gap-2 mb-2">
            <button
              onClick={() => setOrderType("market")}
              className={`px-2 py-1 border ${
                orderType === "market"
                  ? "bg-blue-800 text-white"
                  : "border-gray-400"
              }`}
            >
              Market
            </button>
            <button
              onClick={() => setOrderType("limit")}
              className={`px-2 py-1 border ${
                orderType === "limit"
                  ? "bg-blue-800 text-white"
                  : "border-gray-400"
              }`}
            >
              Limit
            </button>
          </div>

          <div className="flex gap-2 mb-2">
            <button
              onClick={() => setSide("buy")}
              className={`px-2 py-1 border ${
                side === "buy" ? "bg-gray-800 text-white" : "border-gray-400"
              }`}
            >
              BUY
            </button>
            <button
              onClick={() => setSide("sell")}
              className={`px-2 py-1 border ${
                side === "sell" ? "bg-gray-800 text-white" : "border-gray-400"
              }`}
            >
              SELL
            </button>
            <button
              onClick={() => setOutcome("yes")}
              className={`px-2 py-1 border ${
                outcome === "yes" ? "bg-gray-800 text-white" : "border-gray-400"
              }`}
            >
              YES
            </button>
            <button
              onClick={() => setOutcome("no")}
              className={`px-2 py-1 border ${
                outcome === "no" ? "bg-gray-800 text-white" : "border-gray-400"
              }`}
            >
              NO
            </button>
          </div>

          <input
            type="text"
            placeholder="Amount (MONA)"
            value={amount}
            onChange={(e) => {
              const value = e.target.value;
              if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                setAmount(value);
              } else {
                context?.showError("Please enter a valid number");
              }
            }}
            className="w-full p-1 border border-gray-400 mb-2"
          />

          {orderType === "limit" && (
            <input
              type="text"
              placeholder="Price (0-10000)"
              value={price}
              onChange={(e) => {
                const value = e.target.value;
                if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                  setPrice(value);
                } else {
                  context?.showError("Please enter a valid number");
                }
              }}
              className="w-full p-1 border border-gray-400 mb-2"
            />
          )}

          <button
            onClick={() => {
              if (timeUntilEnd <= 0) {
                context?.showError("Cannot place orders on expired markets");
                return;
              }

              handlePlaceOrder();
            }}
            disabled={
              executeLoading || !amount || (orderType === "limit" && !price)
            }
            className="w-full bg-blue-800 text-white py-1 disabled:opacity-50"
          >
            {executeLoading ? "PROCESSING..." : "SUBMIT ORDER"}
          </button>
        </div>
      )}

      <div className="grid grid-cols-2 gap-3 mb-3">
        <div className="border border-gray-400 bg-white p-2">
          <h3 className="font-bold text-blue-800 mb-1">BUY ORDERS</h3>
          <div className="text-xs space-y-2 max-h-48 overflow-y-auto">
            {market.buyOrderIds?.map((order) => (
              <div
                key={order.orderId}
                className="border-b border-gray-200 pb-2"
              >
                <div className="flex justify-between">
                  <span className="font-bold">
                    {order.answer === 1 ? "YES" : "NO"}
                  </span>
                  <span className="font-bold">
                    {(parseInt(order.price) / 100).toFixed(1)}%
                  </span>
                </div>
                <div className="text-gray-600">
                  Amount: {formatEther(BigInt(order.amount)).slice(0, 8)}
                </div>
                <div className="text-gray-600">
                  Filled: {formatEther(BigInt(order.filled)).slice(0, 8)}
                </div>
                <div className="text-gray-600 mt-1">
                  Maker:{" "}
                  <a
                    href={`${network.blockExplorer}/address/${order.maker}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-blue-600 hover:underline"
                  >
                    {order.maker.slice(0, 6)}...{order.maker.slice(-4)}
                  </a>
                </div>
                <div className="text-gray-600">
                  TX:{" "}
                  <a
                    href={`${network.blockExplorer}/tx/${order.transactionHash}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-blue-600 hover:underline"
                  >
                    {order.transactionHash.slice(0, 6)}...
                    {order.transactionHash.slice(-4)}
                  </a>
                </div>
                <div className="text-gray-600">
                  Time:{" "}
                  {new Date(
                    parseInt(order.blockTimestamp) * 1000
                  ).toLocaleString()}
                </div>
              </div>
            ))}
            {(!market.buyOrderIds || market.buyOrderIds.length === 0) && (
              <div className="text-gray-500">No buy orders</div>
            )}
          </div>
        </div>

        <div className="border border-gray-400 bg-white p-2">
          <h3 className="font-bold text-blue-800 mb-1">SELL ORDERS</h3>
          <div className="text-xs space-y-2 max-h-48 overflow-y-auto">
            {market.sellOrderIds?.map((order) => (
              <div
                key={order.orderId}
                className="border-b border-gray-200 pb-2"
              >
                <div className="flex justify-between">
                  <span className="font-bold">
                    {order.answer === 1 ? "YES" : "NO"}
                  </span>
                  <span className="font-bold">
                    {(parseInt(order.price) / 100).toFixed(1)}%
                  </span>
                </div>
                <div className="text-gray-600">
                  Amount: {formatEther(BigInt(order.amount)).slice(0, 8)}
                </div>
                <div className="text-gray-600">
                  Filled: {formatEther(BigInt(order.filled)).slice(0, 8)}
                </div>
                <div className="text-gray-600 mt-1">
                  Maker:{" "}
                  <a
                    href={`${network.blockExplorer}/address/${order.maker}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-blue-600 hover:underline"
                  >
                    {order.maker.slice(0, 6)}...{order.maker.slice(-4)}
                  </a>
                </div>
                <div className="text-gray-600">
                  TX:{" "}
                  <a
                    href={`${network.blockExplorer}/tx/${order.transactionHash}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="text-blue-600 hover:underline"
                  >
                    {order.transactionHash.slice(0, 6)}...
                    {order.transactionHash.slice(-4)}
                  </a>
                </div>
                <div className="text-gray-600">
                  Time:{" "}
                  {new Date(
                    parseInt(order.blockTimestamp) * 1000
                  ).toLocaleString()}
                </div>
              </div>
            ))}
            {(!market.sellOrderIds || market.sellOrderIds.length === 0) && (
              <div className="text-gray-500">No sell orders</div>
            )}
          </div>
        </div>
      </div>

      {market.userBalance && (
        <div className="border border-gray-400 bg-white p-3 mb-3">
          <h3 className="font-bold text-blue-800 mb-2">YOUR POSITION</h3>
          <div className="grid grid-cols-2 gap-2 text-sm">
            <div className="border border-gray-400 bg-white p-2">
              <div className="text-xs text-gray-600">YES Shares</div>
              <div className="font-bold">
                {formatEther(BigInt(market.userBalance.yesShares))}
              </div>
            </div>
            <div className="border border-gray-400 bg-white p-2">
              <div className="text-xs text-gray-600">NO Shares</div>
              <div className="font-bold">
                {formatEther(BigInt(market.userBalance.noShares))}
              </div>
            </div>
          </div>
        </div>
      )}

      {!market.proposal &&
        !market.isFinalized &&
        !market.isBlacklisted &&
        timeUntilEnd <= 0 && (
          <div className="border border-gray-400 bg-white p-3">
            <div className="font-bold text-blue-800 mb-2">
              PROPOSE RESOLUTION
            </div>

            <div className="flex gap-2 mb-2">
              <button
                onClick={() => setProposalAnswer("yes")}
                className={`px-2 py-1 border text-xs ${
                  proposalAnswer === "yes"
                    ? "bg-gray-800 text-white"
                    : "border-gray-400"
                }`}
              >
                YES
              </button>
              <button
                onClick={() => setProposalAnswer("no")}
                className={`px-2 py-1 border text-xs ${
                  proposalAnswer === "no"
                    ? "bg-gray-800 text-white"
                    : "border-gray-400"
                }`}
              >
                NO
              </button>
            </div>

            <input
              type="text"
              placeholder="MONA amount for bond"
              value={proposalMonaAmount}
              onChange={(e) => {
                const value = e.target.value;
                if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                  setProposalMonaAmount(value);
                } else {
                  context?.showError("Please enter a valid number");
                }
              }}
              className="w-full p-1 border border-gray-400 mb-2 text-xs"
            />

            <button
              onClick={() => {
                if (timeUntilEnd > 0) {
                  context?.showError(
                    "Cannot propose resolution on active markets"
                  );
                  return;
                }
                if (market.proposal) {
                  context?.showError(
                    "A proposal already exists for this market"
                  );
                  return;
                }

                if (!context?.roles?.proposer) {
                  context?.showError(
                    "You must have Proposer role to submit proposals"
                  );
                  return;
                }

                createProposal(
                  proposalAnswer === "yes" ? 1 : 0,
                  BigInt(parseFloat(proposalMonaAmount) * 10 ** 18)
                );
              }}
              disabled={proposalLoading || !proposalMonaAmount}
              className="w-full bg-gray-800 text-white py-1 disabled:opacity-50 text-xs"
            >
              {proposalLoading ? "CREATING..." : "SUBMIT PROPOSAL"}
            </button>
          </div>
        )}
    </main>
  );
}
