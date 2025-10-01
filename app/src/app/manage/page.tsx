"use client";

import { useContext } from "react";
import { useConnect } from "../components/Manage/hooks/useConnect";
import useManage from "../components/Manage/hooks/useManage";
import { AppContext } from "../lib/Providers";
import { formatEther } from "viem";
import InfiniteScroll from "react-infinite-scroll-component";

export default function Manage() {
  const { address, isConnected, openModal, disconnect, formatAddress } =
    useConnect();
  const context = useContext(AppContext);
  const {
    marketsCreated,
    marketsCreatedLoading,
    checkRoleStatus,
    orderHistory,
    activeOrders,
    orderHistoryLoading,
    activeOrdersLoading,
    hasMoreMarketsCreated,
    hasMoreActiveOrders,
    hasMoreOrderHistory,
    loadMoreMarketsCreated,
    loadMoreActiveOrders,
    loadMoreOrderHistory,
    roleStatusLoading,
    redeemWinnings,
  } = useManage();

  return (
    <div className="border-2 border-gray-400 p-4 bg-gray-100 min-h-screen">
      <h2 className="text-lg text-blue-800 mb-3">Manage</h2>
      <div className="space-y-4">
        <div className="border border-gray-400 p-2 bg-white">
          <h3 className="font-bold mb-2">Wallet Connection</h3>
          {!isConnected ? (
            <button
              onClick={openModal}
              className="px-3 py-1 border-2 bg-yellow-200 text-xs"
              style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
            >
              Connect Wallet
            </button>
          ) : (
            <div className="flex items-center gap-2">
              <span className="text-xs">
                Connected: {formatAddress(address!)}
              </span>
              <button
                onClick={disconnect}
                className="px-2 py-1 border-2 bg-gray-300 text-xs"
                style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
              >
                Disconnect
              </button>
            </div>
          )}
        </div>

        <div className="border border-gray-400 p-2 bg-white">
          <h3 className="font-bold mb-2">Your Created Markets</h3>
          {!isConnected ? (
            <p className="text-gray-600 text-xs">
              Connect wallet to view markets
            </p>
          ) : marketsCreatedLoading && marketsCreated.length === 0 ? (
            <p className="text-gray-600 text-xs">Loading...</p>
          ) : marketsCreated.length === 0 ? (
            <p className="text-gray-600 text-xs">No markets created yet.</p>
          ) : (
            <div className="max-h-48 overflow-y-auto">
              <InfiniteScroll
                dataLength={marketsCreated.length}
                next={loadMoreMarketsCreated}
                hasMore={hasMoreMarketsCreated}
                loader={<div className="text-gray-500 text-xs">Loading more...</div>}
                height={192}
              >
                <div className="space-y-2">
                  {marketsCreated.map((market) => (
                    <div key={market.marketId} className="border-b border-gray-200 pb-2">
                      <div className="text-xs font-bold">{market.question}</div>
                      <div className="text-xs text-gray-600">
                        Market ID: {market.marketId}
                      </div>
                      <div className="text-xs text-gray-600">
                        Volume: {formatEther(BigInt(market.totalVolume))} MONA
                      </div>
                      <div className="text-xs text-gray-600">
                        Created: {new Date(parseInt(market.blockTimestamp) * 1000).toLocaleString()}
                      </div>
                      <div className="text-xs text-gray-600">
                        Status: {market.isFinalized ? "FINALIZED" : market.isBlacklisted ? "BLACKLISTED" : "ACTIVE"}
                      </div>
                    </div>
                  ))}
                </div>
              </InfiniteScroll>
            </div>
          )}
        </div>

        <div className="border border-gray-400 p-2 bg-white">
          <h3 className="font-bold mb-2">Active Orders</h3>
          {!isConnected ? (
            <p className="text-gray-600 text-xs">
              Connect wallet to view orders
            </p>
          ) : activeOrdersLoading && activeOrders.length === 0 ? (
            <p className="text-gray-600 text-xs">Loading...</p>
          ) : activeOrders.length === 0 ? (
            <p className="text-gray-600 text-xs">No active orders.</p>
          ) : (
            <div className="max-h-48 overflow-y-auto">
              <InfiniteScroll
                dataLength={activeOrders.length}
                next={loadMoreActiveOrders}
                hasMore={hasMoreActiveOrders}
                loader={<div className="text-gray-500 text-xs">Loading more...</div>}
                height={192}
              >
                <div className="space-y-2">
                  {activeOrders.map((market) => {
                    const hasWinnings = market.userBalance && market.userBalance.winnings && BigInt(market.userBalance.winnings) > BigInt(0);
                    
                    return (
                      <div key={market.marketId} className="border-b border-gray-200 pb-2">
                        <div className="text-xs font-bold mb-1">{market.question}</div>
                        <div className="text-xs text-gray-600">
                          Market ID: {market.marketId}
                        </div>
                        <div className="text-xs text-gray-600">
                          Status: {market.isFinalized ? "FINALIZED" : market.isBlacklisted ? "BLACKLISTED" : "ACTIVE"}
                        </div>
                        {market.userBalance && (
                          <div className="text-xs text-gray-600">
                            Position: YES {formatEther(BigInt(market.userBalance.yesShares || "0"))} | NO {formatEther(BigInt(market.userBalance.noShares || "0"))}
                          </div>
                        )}
                        <div className="text-xs text-gray-600">
                          Active Orders: {(market.buyOrderIds?.length || 0) + (market.sellOrderIds?.length || 0)}
                        </div>
                        {hasWinnings && (
                          <div className="mt-1">
                            <div className="text-xs text-green-600 font-bold">
                              Winnings Available: {formatEther(BigInt(market.userBalance!.winnings))} MONA
                            </div>
                            <button
                              onClick={() => redeemWinnings(parseInt(market.marketId))}
                              disabled={roleStatusLoading}
                              className="mt-1 px-2 py-1 bg-green-600 text-white text-xs disabled:opacity-50 hover:bg-green-700"
                            >
                              {roleStatusLoading ? "Claiming..." : "Claim Winnings"}
                            </button>
                          </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              </InfiniteScroll>
            </div>
          )}
        </div>

        <div className="border border-gray-400 p-2 bg-white">
          <h3 className="font-bold mb-2">Order History</h3>
          {!isConnected ? (
            <p className="text-gray-600 text-xs">
              Connect wallet to view history
            </p>
          ) : orderHistoryLoading && orderHistory.length === 0 ? (
            <p className="text-gray-600 text-xs">Loading...</p>
          ) : orderHistory.length === 0 ? (
            <p className="text-gray-600 text-xs">No order history.</p>
          ) : (
            <div className="max-h-48 overflow-y-auto">
              <InfiniteScroll
                dataLength={orderHistory.length}
                next={loadMoreOrderHistory}
                hasMore={hasMoreOrderHistory}
                loader={<div className="text-gray-500 text-xs">Loading more...</div>}
                height={192}
              >
                <div className="space-y-2">
                  {orderHistory.map((market) => {
                    const hasWinnings = market.userBalance && market.userBalance.winnings && BigInt(market.userBalance.winnings) > BigInt(0);
                    
                    return (
                      <div key={market.marketId} className="border-b border-gray-200 pb-2">
                        <div className="text-xs font-bold mb-1">{market.question}</div>
                        <div className="text-xs text-gray-600">
                          Market ID: {market.marketId}
                        </div>
                        <div className="text-xs text-gray-600">
                          Status: {market.isFinalized ? "FINALIZED" : market.isBlacklisted ? "BLACKLISTED" : "ACTIVE"}
                        </div>
                        {market.userBalance && (
                          <div className="text-xs text-gray-600">
                            Position: YES {formatEther(BigInt(market.userBalance.yesShares || "0"))} | NO {formatEther(BigInt(market.userBalance.noShares || "0"))}
                          </div>
                        )}
                        <div className="text-xs text-gray-600">
                          Your Orders: {(market.buyOrderIds?.length || 0) + (market.sellOrderIds?.length || 0)}
                        </div>
                        {hasWinnings && (
                          <div className="mt-1">
                            <div className="text-xs text-green-600 font-bold">
                              Winnings Available: {formatEther(BigInt(market.userBalance!.winnings))} MONA
                            </div>
                            <button
                              onClick={() => redeemWinnings(parseInt(market.marketId))}
                              disabled={roleStatusLoading}
                              className="mt-1 px-2 py-1 bg-green-600 text-white text-xs disabled:opacity-50 hover:bg-green-700"
                            >
                              {roleStatusLoading ? "Claiming..." : "Claim Winnings"}
                            </button>
                          </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              </InfiniteScroll>
            </div>
          )}
        </div>

        {isConnected && (
          <div className="border border-gray-400 p-2 bg-white">
            <h3 className="font-bold mb-2">Your Roles</h3>
            <div className="space-y-2">
              {[
                { key: "creator", label: "Creator" },
                { key: "proposer", label: "Proposer" },
                { key: "blacklister", label: "Blacklister" },
                { key: "council", label: "Council" },
              ].map((role) => (
                <div key={role.key} className="flex items-center justify-between">
                  <div className="text-xs">
                    {role.label}: {context?.roles?.[role.key as keyof typeof context.roles] ? 'TRUE' : 'FALSE'}
                  </div>
                  <button
                    onClick={() => checkRoleStatus(role.key as "creator" | "proposer" | "blacklister" | "council")}
                    disabled={roleStatusLoading}
                    className="px-2 py-1 border-2 bg-gray-300 text-xs disabled:opacity-50"
                    style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
                  >
                    {roleStatusLoading ? "Checking..." : "Check Status"}
                  </button>
                </div>
              ))}
            </div>
          </div>
        )}

        {isConnected && (
          <div className="border border-gray-400 p-2 bg-white">
            <h3 className="font-bold mb-2">Account Details</h3>
            <div className="text-xs space-y-1">
              <p>Address: {address}</p>
              <p>
                Network: Lens Network{" "}
                {process.env.NEXT_PUBLIC_NETWORK === "mainnet"
                  ? "Mainnet"
                  : "Testnet"}
              </p>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
