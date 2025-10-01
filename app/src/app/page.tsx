"use client";

import useExplore from "./components/Common/hooks/useExplore";
import InfiniteScroll from "react-infinite-scroll-component";

export default function Home() {
  const {
    explore,
    exploreLoading,
    hasMoreExplore,
    loadMoreExplore,
    handleMarketClick,
    formatDate,
  } = useExplore();

  return (
    <main className="border-2 border-gray-400 p-4 bg-gray-100">
      <div>
        <h2 className="text-lg text-blue-800 mb-3">Explore Markets</h2>
        
        <InfiniteScroll
          dataLength={explore?.length || 0}
          next={loadMoreExplore}
          hasMore={hasMoreExplore}
          loader={
            <div className="border border-gray-400 p-4 bg-white text-center">
              Loading more markets...
            </div>
          }
          endMessage={
            explore?.length > 0 ? (
              <div className="border border-gray-400 p-4 bg-white text-center text-gray-500">
                No more markets to load
              </div>
            ) : null
          }
        >
          <div className="space-y-2">
            {explore?.map((market) => (
              <div
                key={market.marketId}
                className="border border-gray-400 p-2 bg-white cursor-pointer hover:bg-gray-50"
                onClick={() => handleMarketClick(market.marketId)}
              >
                <h3 className="font-bold">{market.question}</h3>
                <div className="text-sm text-gray-600 mt-1">
                  <span>
                    Creator: {market.creator.slice(0, 6)}...
                    {market.creator.slice(-4)}
                  </span>
                  <span className="ml-4">End: {formatDate(market.endTime)}</span>
                  <span className="ml-4">Volume: {market.totalVolume} MONA</span>
                </div>
                <div className="text-sm text-gray-500 mt-1">
                  Fee: {market.fee}% | Status:{" "}
                  {market.isFinalized ? "Finalized" : "Active"}
                  {market.isBlacklisted && (
                    <span className="text-red-500 ml-2">BLACKLISTED</span>
                  )}
                </div>
                {market.isFinalized && (
                  <div className="text-sm text-green-600 mt-1">
                    Final Answer: {market.finalAnswer === "1" ? "YES" : "NO"}
                  </div>
                )}
              </div>
            ))}

            {explore?.length === 0 && !exploreLoading && (
              <div className="border border-gray-400 p-4 bg-white text-center text-gray-500">
                No markets found
              </div>
            )}
          </div>
        </InfiniteScroll>
      </div>
    </main>
  );
}
