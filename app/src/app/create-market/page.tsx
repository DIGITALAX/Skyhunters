"use client";

import { MARKET_CATEGORIES } from "../constants/marketValidation";
import useCreate from "../components/Create/hooks/useCreate";
import { useContext } from "react";
import { AppContext } from "../lib/Providers";

export default function CreateMarket() {
  const {
    isConnected,
    creating,
    category,
    setCategory,
    endDate,
    setEndDate,
    resolutionSource,
    setResolutionSource,
    initialLiquidity,
    setInitialLiquidity,
    handleCreateMarket,
    validation,
    setQuestion,
    question,
    failoverSource,
    setFailoverSource,
    roundingMethod,
    setRoundingMethod,
  } = useCreate();
  const context = useContext(AppContext);
  return (
    <div>
      <h2 className="text-lg text-blue-800 mb-3">Create New Market</h2>

      {!isConnected && (
        <div className="border border-yellow-600 bg-yellow-100 p-2 mb-3 text-xs">
          Please connect your wallet to create markets
        </div>
      )}

      <div className="space-y-3">
        <div>
          <label className="block mb-1 font-bold">Category:</label>
          <select
            value={category}
            onChange={(e) => setCategory(e.target.value)}
            className="w-full border-2 border-gray-400 p-1 text-xs bg-white"
            style={{ borderStyle: "inset" }}
          >
            <option value="">Select a category</option>
            {Object.entries(MARKET_CATEGORIES).map(([key, cat]) => (
              <option key={key} value={key}>
                {cat.name}
              </option>
            ))}
          </select>

          {category && (
            <div className="mt-2 p-2 bg-gray-100 border border-gray-400 text-xs">
              <p className="font-bold mb-1">Example questions:</p>
              <ul className="space-y-1">
                {MARKET_CATEGORIES[
                  category as keyof typeof MARKET_CATEGORIES
                ].exampleQuestions.map((q, i) => (
                  <li key={i}>• {q}</li>
                ))}
              </ul>
            </div>
          )}
        </div>

        <div>
          <label className="block mb-1 font-bold">Question:</label>
          <input
            type="text"
            value={question}
            onChange={(e) => setQuestion(e.target.value)}
            className="w-full border-2 border-gray-400 p-1 text-xs"
            style={{ borderStyle: "inset" }}
            placeholder="Will X happen by Y date?"
          />

          {!validation.valid && validation.errors.length > 0 && (
            <div className="mt-1 text-red-600 text-xs">
              {validation.errors.map((error, i) => (
                <p key={i}>• {error}</p>
              ))}
            </div>
          )}

          {validation.valid && question && (
            <div className="mt-1 text-green-600 text-xs">
              ✓ Valid question format
            </div>
          )}
        </div>

        <div>
          <label className="block mb-1 font-bold">End Date:</label>
          <input
            type="datetime-local"
            value={endDate}
            onChange={(e) => setEndDate(e.target.value)}
            min={new Date().toISOString().slice(0, 16)}
            className="border-2 border-gray-400 p-1 text-xs"
            style={{ borderStyle: "inset" }}
          />
        </div>

        <div>
          <label className="block mb-1 font-bold">Resolution Source:</label>
          <input
            type="text"
            value={resolutionSource}
            onChange={(e) => setResolutionSource(e.target.value)}
            className="w-full border-2 border-gray-400 p-1 text-xs"
            style={{ borderStyle: "inset" }}
            placeholder="e.g., Official API, verified data source..."
          />
        </div>

        <div>
          <label className="block mb-1 font-bold">Failover Source:</label>
          <input
            type="text"
            value={failoverSource}
            onChange={(e) => setFailoverSource(e.target.value)}
            className="w-full border-2 border-gray-400 p-1 text-xs"
            style={{ borderStyle: "inset" }}
            placeholder="e.g., Backup API, manual resolution..."
          />
        </div>

        <div>
          <label className="block mb-1 font-bold">Rounding Method:</label>
          <select
            value={roundingMethod}
            onChange={(e) => setRoundingMethod(e.target.value)}
            className="w-full border-2 border-gray-400 p-1 text-xs bg-white"
            style={{ borderStyle: "inset" }}
          >
            <option value="">Select rounding method</option>
            <option value="standard">Standard</option>
            <option value="up">Round Up</option>
            <option value="down">Round Down</option>
            <option value="nearest">Nearest</option>
            <option value="truncate">Truncate</option>
          </select>
        </div>

        <div>
          <label className="block mb-1 font-bold">
            Initial Liquidity (Optional):
          </label>
          <input
            type="text"
            value={initialLiquidity}
            onChange={(e) => {
              const value = e.target.value;
              if (
                value === "" ||
                (!isNaN(Number(value)) && Number(value) >= 0)
              ) {
                setInitialLiquidity(value);
              } else {
                context?.showError("Please enter a valid number");
              }
            }}
            className="w-full border-2 border-gray-400 p-1 text-xs"
            style={{ borderStyle: "inset" }}
            placeholder="Amount in MONA (e.g., 100)"
          />
          <div className="text-xs text-gray-600 mt-1">
            Optional: Provide initial liquidity to bootstrap your market
          </div>
        </div>

        {!context?.roles?.creator && isConnected && (
          <div className="border border-red-600 bg-red-100 p-2 mb-3 text-xs">
            You need Creator role to create markets. Check your roles in the
            Manage section.
          </div>
        )}

        <button
          onClick={handleCreateMarket}
          disabled={
            creating ||
            !validation.valid ||
            !question ||
            !endDate ||
            !resolutionSource ||
            !failoverSource ||
            !roundingMethod ||
            !isConnected ||
            !context?.roles?.creator
          }
          className={`px-4 py-2 border-2 font-bold text-xs ${
            !creating &&
            validation.valid &&
            question &&
            endDate &&
            resolutionSource &&
            failoverSource &&
            roundingMethod &&
            isConnected &&
            context?.roles?.creator
              ? "bg-blue-200 cursor-pointer"
              : "bg-gray-200 cursor-not-allowed"
          }`}
          style={{ borderStyle: "outset", borderColor: "#dfdfdf" }}
        >
          {creating ? "Creating Market..." : "Create Market"}
        </button>
      </div>
    </div>
  );
}
