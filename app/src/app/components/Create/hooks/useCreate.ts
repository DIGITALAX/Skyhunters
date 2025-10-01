import { useAccount, usePublicClient, useWalletClient } from "wagmi";
import { useConnect } from "../../Manage/hooks/useConnect";
import { AppContext } from "@/app/lib/Providers";
import { useContext, useEffect, useState } from "react";
import {
  getCoreContractAddresses,
  getCurrentNetwork,
} from "@/app/lib/constants";
import { validateMarketQuestion } from "@/app/constants/marketValidation";
import { ABIS } from "@/abis";

const useCreate = () => {
  const { isConnected } = useConnect();
  const { address } = useAccount();
  const publicClient = usePublicClient();
  const { data: walletClient } = useWalletClient();
  const context = useContext(AppContext);
  const network = getCurrentNetwork();
  const contracts = getCoreContractAddresses(network.chainId);

  const [category, setCategory] = useState<string>("");
  const [question, setQuestion] = useState<string>("");
  const [endDate, setEndDate] = useState<string>("");
  const [resolutionSource, setResolutionSource] = useState<string>("");
  const [failoverSource, setFailoverSource] = useState<string>("");
  const [roundingMethod, setRoundingMethod] = useState<string>("");
  const [initialLiquidity, setInitialLiquidity] = useState<string>("");
  const [creating, setCreating] = useState<boolean>(false);
  const [validation, setValidation] = useState<{
    valid: boolean;
    errors: string[];
  }>({ valid: true, errors: [] });

  useEffect(() => {
    if (question) {
      const result = validateMarketQuestion(question);
      setValidation(result);
    } else {
      setValidation({ valid: true, errors: [] });
    }
  }, [question]);

  const handleCreateMarket = async () => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.creator) {
      context?.showError("You must have Creator role to create markets");
      return;
    }

    if (!validation.valid || !question || !endDate || !resolutionSource || !failoverSource || !roundingMethod) {
      context?.showError("Please fill all required fields");
      return;
    }

    setCreating(true);
    try {
      const endTime = Math.floor(new Date(endDate).getTime() / 1000);
      const liquidityAmount = initialLiquidity
        ? BigInt(parseFloat(initialLiquidity) * 10 ** 18)
        : BigInt(0);

      const resolutionSpec = {
        source: resolutionSource,
        roundingMethod: roundingMethod,
        failoverSource: failoverSource,
      };

      if (liquidityAmount > 0) {
        const approveHash = await walletClient.writeContract({
          address: contracts.mona as `0x${string}`,
          abi: [
            {
              name: "approve",
              type: "function",
              stateMutability: "nonpayable",
              inputs: [
                { name: "spender", type: "address" },
                { name: "amount", type: "uint256" }
              ],
              outputs: [{ name: "", type: "bool" }]
            }
          ],
          functionName: "approve",
          args: [contracts.market, liquidityAmount],
        });
        await publicClient.waitForTransactionReceipt({ hash: approveHash });
      }

      const hash = await walletClient.writeContract({
        address: contracts.market as `0x${string}`,
        abi: ABIS.Markets,
        functionName: "createMarket",
        args: [question, resolutionSpec, endTime, liquidityAmount],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Market created successfully!", hash);

      setQuestion("");
      setCategory("");
      setEndDate("");
      setResolutionSource("");
      setFailoverSource("");
      setRoundingMethod("");
      setInitialLiquidity("");
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to create market: ${err.message}`);
    }
    setCreating(false);
  };

  return {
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
  };
};

export default useCreate;
