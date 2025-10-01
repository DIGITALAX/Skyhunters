"use client";

import { useContext } from "react";
import { AppContext } from "../lib/Providers";
import { useConnect } from "../components/Manage/hooks/useConnect";
import useCouncil from "../components/Council/hooks/useCouncil";
import { formatEther } from "viem";

export default function Council() {
  const { isConnected } = useConnect();
  const context = useContext(AppContext);
  const {
    council,
    councilLoading,
    activeTab,
    setActiveTab,
    newDecisionId,
    setNewDecisionId,
    newDecisionAnswer,
    setNewDecisionAnswer,
    newPenaltyTarget,
    setNewPenaltyTarget,
    newBlacklistMarketId,
    setNewBlacklistMarketId,
    newBlacklistReason,
    setNewBlacklistReason,
    proposeDecision,
    voteOnDecision,
    executeDecision,
    proposePenaltyForgiveness,
    voteOnPenaltyForgiveness,
    executePenaltyForgiveness,
    proposeMarketBlacklist,
    voteOnMarketBlacklist,
    executeMarketBlacklist,
    claimAllCouncilRewards,
  } = useCouncil();

  if (!isConnected) {
    return (
      <div className="border-2 border-gray-400 p-4 bg-gray-100 min-h-screen">
        <h2 className="text-lg text-blue-800 mb-3">Council Dashboard</h2>
        <div className="border border-red-600 bg-red-100 p-2 mb-3 text-xs">
          Please connect your wallet to access council functions
        </div>
      </div>
    );
  }

  return (
    <div className="border-2 border-gray-400 p-4 bg-gray-100 min-h-screen">
      <h2 className="text-lg text-blue-800 mb-3">Council Dashboard</h2>

      <div className="mb-4 flex space-x-2">
        {["decisions", "penalties", "blacklists", "rewards"].map((tab) => (
          <button
            key={tab}
            onClick={() => setActiveTab(tab)}
            className={`px-3 py-1 border-2 text-xs ${
              activeTab === tab
                ? "bg-blue-200 border-blue-600"
                : "bg-gray-200 border-gray-400"
            }`}
            style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
          >
            {tab.charAt(0).toUpperCase() + tab.slice(1)}
          </button>
        ))}
      </div>

      {activeTab === "decisions" && (
        <div className="space-y-4">
          {context?.roles?.council && (
            <div className="border border-gray-400 p-2 bg-white">
              <h3 className="font-bold mb-2">Propose Decision</h3>
              <div className="space-y-2">
                <div>
                  <label className="block mb-1 font-bold text-xs">Request ID:</label>
                  <input
                    type="text"
                    value={newDecisionId}
                    onChange={(e) => {
                      const value = e.target.value;
                      if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                        setNewDecisionId(value);
                      } else {
                        context?.showError("Please enter a valid number");
                      }
                    }}
                    className="w-full border-2 border-gray-400 p-1 text-xs"
                    style={{ borderStyle: "inset" }}
                    placeholder="Market/Proposal ID"
                  />
                </div>
                <div>
                  <label className="block mb-1 font-bold text-xs">Proposed Answer:</label>
                  <select
                    value={newDecisionAnswer}
                    onChange={(e) => setNewDecisionAnswer(e.target.value)}
                    className="w-full border-2 border-gray-400 p-1 text-xs bg-white"
                    style={{ borderStyle: "inset" }}
                  >
                    <option value="">Select answer</option>
                    <option value="0">NO</option>
                    <option value="1">YES</option>
                  </select>
                </div>
                <button
                  onClick={proposeDecision}
                  disabled={councilLoading || !newDecisionId || !newDecisionAnswer}
                  className={`px-3 py-1 border-2 text-xs ${
                    !councilLoading && newDecisionId && newDecisionAnswer
                      ? "bg-blue-200 cursor-pointer"
                      : "bg-gray-200 cursor-not-allowed"
                  }`}
                  style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
                >
                  {councilLoading ? "Proposing..." : "Propose Decision"}
                </button>
              </div>
            </div>
          )}

          <div className="border border-gray-400 p-2 bg-white">
            <h3 className="font-bold mb-2">Pending Decisions</h3>
            {(council?.decisions?.length || 0) === 0 ? (
              <p className="text-gray-600 text-xs">No pending decisions</p>
            ) : (
              <div className="space-y-2">
                {council?.decisions?.map((decision) => (
                  <div key={decision.requestId} className="border-b border-gray-200 pb-2">
                    <div className="text-xs font-bold mb-1">
                      Request ID: {decision.requestId}
                    </div>
                    <div className="text-xs text-gray-600">
                      Proposed Answer: {decision.proposedAnswer === "1" ? "YES" : "NO"}
                    </div>
                    <div className="text-xs text-gray-600">
                      Votes: YES {decision.yesVotes} | NO {decision.noVotes}
                    </div>
                    <div className="text-xs text-gray-600">
                      Deadline: {new Date(Number(decision.deadline) * 1000).toLocaleString()}
                    </div>
                    <div className="flex space-x-2 mt-1">
                      {!decision.hasVoted && context?.roles?.council && (
                        <>
                          <button
                            onClick={() => voteOnDecision(decision.requestId, true)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-green-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote YES
                          </button>
                          <button
                            onClick={() => voteOnDecision(decision.requestId, false)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-red-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote NO
                          </button>
                        </>
                      )}
                      {decision.canExecute && (
                        <button
                          onClick={() => executeDecision(decision.requestId)}
                          disabled={councilLoading}
                          className="px-2 py-1 bg-blue-600 text-white text-xs disabled:opacity-50"
                        >
                          Execute
                        </button>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      {activeTab === "penalties" && (
        <div className="space-y-4">
          {context?.roles?.council && (
            <div className="border border-gray-400 p-2 bg-white">
              <h3 className="font-bold mb-2">Propose Penalty Forgiveness</h3>
              <div className="space-y-2">
                <div>
                  <label className="block mb-1 font-bold text-xs">Target User Address:</label>
                  <input
                    type="text"
                    value={newPenaltyTarget}
                    onChange={(e) => setNewPenaltyTarget(e.target.value)}
                    className="w-full border-2 border-gray-400 p-1 text-xs"
                    style={{ borderStyle: "inset" }}
                    placeholder="0x..."
                  />
                </div>
                <button
                  onClick={proposePenaltyForgiveness}
                  disabled={councilLoading || !newPenaltyTarget}
                  className={`px-3 py-1 border-2 text-xs ${
                    !councilLoading && newPenaltyTarget
                      ? "bg-blue-200 cursor-pointer"
                      : "bg-gray-200 cursor-not-allowed"
                  }`}
                  style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
                >
                  {councilLoading ? "Proposing..." : "Propose Forgiveness"}
                </button>
              </div>
            </div>
          )}

          <div className="border border-gray-400 p-2 bg-white">
            <h3 className="font-bold mb-2">Pending Penalty Votes</h3>
            {(council?.penalties?.length || 0) === 0 ? (
              <p className="text-gray-600 text-xs">No pending penalty votes</p>
            ) : (
              <div className="space-y-2">
                {council?.penalties?.map((vote) => (
                  <div key={vote.voteId} className="border-b border-gray-200 pb-2">
                    <div className="text-xs font-bold mb-1">
                      Vote ID: {vote.voteId}
                    </div>
                    <div className="text-xs text-gray-600">
                      Target: {vote.targetUser.slice(0, 6)}...{vote.targetUser.slice(-4)}
                    </div>
                    <div className="text-xs text-gray-600">
                      Proposer: {vote.proposer.slice(0, 6)}...{vote.proposer.slice(-4)}
                    </div>
                    <div className="text-xs text-gray-600">
                      Votes: YES {vote.yesVotes} | NO {vote.noVotes}
                    </div>
                    <div className="text-xs text-gray-600">
                      Deadline: {new Date(Number(vote.deadline) * 1000).toLocaleString()}
                    </div>
                    <div className="flex space-x-2 mt-1">
                      {!vote.hasVoted && context?.roles?.council && (
                        <>
                          <button
                            onClick={() => voteOnPenaltyForgiveness(vote.voteId, true)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-green-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote YES
                          </button>
                          <button
                            onClick={() => voteOnPenaltyForgiveness(vote.voteId, false)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-red-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote NO
                          </button>
                        </>
                      )}
                      {vote.canExecute && (
                        <button
                          onClick={() => executePenaltyForgiveness(vote.voteId)}
                          disabled={councilLoading}
                          className="px-2 py-1 bg-blue-600 text-white text-xs disabled:opacity-50"
                        >
                          Execute
                        </button>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      {activeTab === "blacklists" && (
        <div className="space-y-4">
          {context?.roles?.blacklister && (
            <div className="border border-gray-400 p-2 bg-white">
              <h3 className="font-bold mb-2">Propose Market Blacklist</h3>
              <div className="space-y-2">
                <div>
                  <label className="block mb-1 font-bold text-xs">Market ID:</label>
                  <input
                    type="text"
                    value={newBlacklistMarketId}
                    onChange={(e) => {
                      const value = e.target.value;
                      if (value === "" || (!isNaN(Number(value)) && Number(value) >= 0)) {
                        setNewBlacklistMarketId(value);
                      } else {
                        context?.showError("Please enter a valid number");
                      }
                    }}
                    className="w-full border-2 border-gray-400 p-1 text-xs"
                    style={{ borderStyle: "inset" }}
                    placeholder="Market ID to blacklist"
                  />
                </div>
                <div>
                  <label className="block mb-1 font-bold text-xs">Reason:</label>
                  <textarea
                    value={newBlacklistReason}
                    onChange={(e) => setNewBlacklistReason(e.target.value)}
                    className="w-full border-2 border-gray-400 p-1 text-xs"
                    style={{ borderStyle: "inset" }}
                    placeholder="Reason for blacklisting..."
                    rows={3}
                  />
                </div>
                <button
                  onClick={proposeMarketBlacklist}
                  disabled={councilLoading || !newBlacklistMarketId || !newBlacklistReason}
                  className={`px-3 py-1 border-2 text-xs ${
                    !councilLoading && newBlacklistMarketId && newBlacklistReason
                      ? "bg-blue-200 cursor-pointer"
                      : "bg-gray-200 cursor-not-allowed"
                  }`}
                  style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
                >
                  {councilLoading ? "Proposing..." : "Propose Blacklist"}
                </button>
              </div>
            </div>
          )}

          <div className="border border-gray-400 p-2 bg-white">
            <h3 className="font-bold mb-2">Pending Blacklist Votes</h3>
            {(council?.blacklists?.length || 0) === 0 ? (
              <p className="text-gray-600 text-xs">No pending blacklist votes</p>
            ) : (
              <div className="space-y-2">
                {council?.blacklists?.map((vote) => (
                  <div key={vote.voteId} className="border-b border-gray-200 pb-2">
                    <div className="text-xs font-bold mb-1">
                      Vote ID: {vote.voteId}
                    </div>
                    <div className="text-xs text-gray-600">
                      Market ID: {vote.marketId}
                    </div>
                    <div className="text-xs text-gray-600">
                      Proposer: {vote.proposer.slice(0, 6)}...{vote.proposer.slice(-4)}
                    </div>
                    <div className="text-xs text-gray-600">
                      Reason: {vote.reason}
                    </div>
                    <div className="text-xs text-gray-600">
                      Votes: YES {vote.yesVotes} | NO {vote.noVotes}
                    </div>
                    <div className="text-xs text-gray-600">
                      Deadline: {new Date(Number(vote.deadline) * 1000).toLocaleString()}
                    </div>
                    <div className="flex space-x-2 mt-1">
                      {!vote.hasVoted && context?.roles?.council && (
                        <>
                          <button
                            onClick={() => voteOnMarketBlacklist(vote.voteId, true)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-green-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote YES
                          </button>
                          <button
                            onClick={() => voteOnMarketBlacklist(vote.voteId, false)}
                            disabled={councilLoading}
                            className="px-2 py-1 bg-red-600 text-white text-xs disabled:opacity-50"
                          >
                            Vote NO
                          </button>
                        </>
                      )}
                      {vote.canExecute && (
                        <button
                          onClick={() => executeMarketBlacklist(vote.voteId)}
                          disabled={councilLoading}
                          className="px-2 py-1 bg-blue-600 text-white text-xs disabled:opacity-50"
                        >
                          Execute
                        </button>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}

      {activeTab === "rewards" && (
        <div className="border border-gray-400 p-2 bg-white">
          <h3 className="font-bold mb-2">Council Rewards</h3>
          {!context?.roles?.council ? (
            <div className="border border-red-600 bg-red-100 p-2 mb-3 text-xs">
              You need Council role to view and claim rewards
            </div>
          ) : (
            <div className="space-y-2">
              {council?.info && (
                <>
                  <div className="text-xs">
                    Pending Rewards: {formatEther(BigInt(council.info.totalPendingRewards || "0"))} MONA
                  </div>
                  <div className="text-xs">
                    Participation Points: {council.info.participationPoints || 0}
                  </div>
                  <div className="text-xs">
                    Dispute IDs: {council.info.disputeIds?.length || 0}
                  </div>
                  <button
                    onClick={claimAllCouncilRewards}
                    disabled={councilLoading || !council.info.totalPendingRewards || BigInt(council.info.totalPendingRewards) === BigInt(0)}
                    className={`px-3 py-1 border-2 text-xs ${
                      !councilLoading && council.info.totalPendingRewards && BigInt(council.info.totalPendingRewards) > BigInt(0)
                        ? "bg-green-200 cursor-pointer"
                        : "bg-gray-200 cursor-not-allowed"
                    }`}
                    style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
                  >
                    {councilLoading ? "Claiming..." : "Claim All Rewards"}
                  </button>
                </>
              )}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
