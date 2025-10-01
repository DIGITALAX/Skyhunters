import { useContext, useEffect, useState } from "react";
import { Market } from "../../Common/types/common.types";
import { useAccount, usePublicClient, useWalletClient } from "wagmi";
import {
  getCoreContractAddresses,
  getCurrentNetwork,
} from "@/app/lib/constants";
import { ABIS } from "@/abis";
import { getMarket } from "@/app/lib/subgraph/queries/getMarkets";
import { DUMMY_MARKETS } from "@/app/lib/dummy";
import { AppContext } from "@/app/lib/Providers";

const useMarket = (marketId: number | undefined) => {
  const [marketLoading, setMarketLoading] = useState<boolean>(false);
  const [market, setMarket] = useState<Market>();
  const [executeLoading, setExecuteLoading] = useState<boolean>(false);
  const [proposalLoading, setProposalLoading] = useState<boolean>(false);
  const { address } = useAccount();
  const publicClient = usePublicClient();
  const { data: walletClient } = useWalletClient();
  const context = useContext(AppContext);
  const [orderType, setOrderType] = useState<"market" | "limit">("market");
  const [side, setSide] = useState<"buy" | "sell">("buy");
  const [outcome, setOutcome] = useState<"yes" | "no">("yes");
  const [amount, setAmount] = useState<string>("");
  const [price, setPrice] = useState<string>("");
  const [proposalAnswer, setProposalAnswer] = useState<"yes" | "no">("yes");
  const [proposalMonaAmount, setProposalMonaAmount] = useState<string>("");
  const [disputeMonaAmount, setDisputeMonaAmount] = useState<string>("");
  const [blacklistReason, setBlacklistReason] = useState<string>("");
  const [canSettle, setCanSettle] = useState<boolean>(false);

  const handlePlaceOrder = async () => {
    if (!amount || !market) return;

    const orderTypeNum = side === "buy" ? 0 : 1;
    const answerNum = outcome === "yes" ? 1 : 0;

    if (orderType === "market") {
      await executeMarketOrder(
        orderTypeNum,
        answerNum,
        BigInt(Number(amount) * 10 ** 18)
      );
    } else {
      if (!price) return;
      await placeLimitOrder(
        orderTypeNum,
        answerNum,
        BigInt(price),
        BigInt(Number(amount) * 10 ** 18)
      );
    }

    setAmount("");
    setPrice("");
  };

  const timeUntilEnd = market?.endTime
    ? new Date(parseInt(market.endTime) * 1000).getTime() - Date.now()
    : 0;
  const daysLeft = Math.floor(timeUntilEnd / (1000 * 60 * 60 * 24));
  const hoursLeft = Math.floor(
    (timeUntilEnd % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60)
  );
  const minutesLeft = Math.floor(
    (timeUntilEnd % (1000 * 60 * 60)) / (1000 * 60)
  );

  const network = getCurrentNetwork();
  const contracts = getCoreContractAddresses(network.chainId);

  const getMarketInfo = async () => {
    if (!marketId) return;
    setMarketLoading(true);
    try {
      setMarket(DUMMY_MARKETS[0]);
      // const data = await getMarket(marketId);
      // setMarket(data?.data?.markets?.[0]);
    } catch (err: any) {
      console.error(err.message);
    }
    setMarketLoading(false);
  };

  const getMonaBalance = async (address: `0x${string}`) => {
    if (!publicClient) return BigInt(0);
    return (await publicClient.readContract({
      address: contracts.mona,
      abi: [
        {
          type: "function",
          name: "balanceOf",
          inputs: [{ name: "owner", type: "address", internalType: "address" }],
          outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
          stateMutability: "view",
        },
      ],
      functionName: "balanceOf",
      args: [address],
    })) as bigint;
  };

  const getMonaAllowance = async (
    owner: `0x${string}`,
    spender: `0x${string}`
  ) => {
    if (!publicClient) return BigInt(0);
    return (await publicClient.readContract({
      address: contracts.mona,
      abi: [
        {
          type: "function",
          name: "allowance",
          inputs: [
            { name: "owner", type: "address", internalType: "address" },
            { name: "spender", type: "address", internalType: "address" },
          ],
          outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
          stateMutability: "view",
        },
      ],
      functionName: "allowance",
      args: [owner, spender],
    })) as bigint;
  };

  const approveMonaSpending = async (
    spender: `0x${string}`,
    amount: bigint
  ) => {
    if (!walletClient || !address) throw new Error("Wallet not connected");
    const approveHash = await walletClient.writeContract({
      address: contracts.mona,
      abi: [
        {
          type: "function",
          name: "approve",
          inputs: [
            { name: "spender", type: "address", internalType: "address" },
            { name: "amount", type: "uint256", internalType: "uint256" },
          ],
          outputs: [{ name: "", type: "bool", internalType: "bool" }],
          stateMutability: "nonpayable",
        },
      ],
      functionName: "approve",
      args: [spender, amount],
      account: address,
    });
    await publicClient?.waitForTransactionReceipt({ hash: approveHash });
  };

  const executeMarketOrder = async (
    orderType: number,
    answer: number,
    amount: bigint
  ) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);
    try {
      const monaBalance = await getMonaBalance(address);
      const allowance = await getMonaAllowance(address, contracts.market);

      if (allowance < monaBalance) {
        await approveMonaSpending(contracts.market, monaBalance);
      }

      const hash = await walletClient.writeContract({
        address: contracts.market,
        abi: ABIS.Markets,
        functionName: "marketOrder",
        args: [BigInt(Number(market?.marketId)), orderType, answer, amount],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const placeLimitOrder = async (
    orderType: number,
    answer: number,
    price: bigint,
    amount: bigint
  ) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);
    try {
      const estimatedCost = (amount * price) / BigInt(10000);

      const monaBalance = await getMonaBalance(address);

      if (monaBalance < estimatedCost) {
        throw new Error("Insufficient MONA balance");
      }

      const allowance = await getMonaAllowance(address, contracts.market);

      if (allowance < estimatedCost) {
        await approveMonaSpending(contracts.market, estimatedCost);
      }

      const hash = await walletClient.writeContract({
        address: contracts.market,
        abi: ABIS.Markets,
        functionName: "placeLimitOrder",
        args: [
          BigInt(Number(market?.marketId)),
          orderType,
          answer,
          price,
          amount,
        ],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const createProposal = async (answer: number, monaAmount: bigint) => {
    if (!walletClient || !publicClient || !address) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.proposer) {
      context?.showError("You must have Proposer role to create proposals");
      return;
    }

    setProposalLoading(true);

    try {
      const allowance = await getMonaAllowance(address, contracts.proposal);
      if (allowance < monaAmount) {
        await approveMonaSpending(contracts.proposal, monaAmount);
      }

      const marketIdBigInt = BigInt(marketId!);
      const hash = await walletClient.writeContract({
        address: contracts.proposal,
        abi: ABIS.Proposal,
        functionName: "proposeAnswer",
        args: [marketIdBigInt, answer, monaAmount],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }

    setProposalLoading(false);
  };

  const disputeProposal = async (marketId: number, monaAmount: bigint) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);

    try {
      const allowance = await getMonaAllowance(address, contracts.proposal);
      if (allowance < monaAmount) {
        await approveMonaSpending(contracts.proposal, monaAmount);
      }

      const marketIdBigInt = BigInt(marketId);
      const hash = await walletClient.writeContract({
        address: contracts.proposal,
        abi: ABIS.Proposal,
        functionName: "disputeProposal",
        args: [marketIdBigInt, monaAmount],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const proposeBlacklist = async (marketId: number, reason: string) => {
    if (!walletClient || !publicClient || !address) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.blacklister) {
      context?.showError("You must have Blacklister role to propose blacklists");
      return;
    }

    setExecuteLoading(true);

    try {
      const marketIdBigInt = BigInt(marketId);
      const hash = await walletClient.writeContract({
        address: contracts.council,
        abi: ABIS.Council,
        functionName: "proposeMarketBlacklist",
        args: [marketIdBigInt, reason],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const voteOnProposal = async (requestId: number, support: boolean) => {
    if (!walletClient || !publicClient || !address) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to vote on proposals");
      return;
    }

    setExecuteLoading(true);

    try {
      const hash = await walletClient.writeContract({
        address: contracts.council,
        abi: ABIS.Council,
        functionName: "vote",
        args: [BigInt(requestId), support],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const executeDecision = async (requestId: number) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);

    try {
      const hash = await walletClient.writeContract({
        address: contracts.council,
        abi: ABIS.Council,
        functionName: "executeDecision",
        args: [BigInt(requestId)],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const voteOnBlacklist = async (voteId: number, support: boolean) => {
    if (!walletClient || !publicClient || !address) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to vote on blacklists");
      return;
    }

    setExecuteLoading(true);

    try {
      const hash = await walletClient.writeContract({
        address: contracts.council,
        abi: ABIS.Council,
        functionName: "voteOnMarketBlacklist",
        args: [BigInt(voteId), support],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const executeBlacklist = async (voteId: number) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);

    try {
      const hash = await walletClient.writeContract({
        address: contracts.council,
        abi: ABIS.Council,
        functionName: "executeMarketBlacklist",
        args: [BigInt(voteId)],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const settleExpiredDispute = async (marketId: number) => {
    if (!walletClient || !publicClient || !address) return;
    setExecuteLoading(true);

    try {
      const hash = await walletClient.writeContract({
        address: contracts.proposal,
        abi: ABIS.Proposal,
        functionName: "settleExpiredDispute",
        args: [BigInt(marketId)],
        account: address,
      });

      await publicClient.waitForTransactionReceipt({ hash });
      await getMarketInfo();
    } catch (err: any) {
      console.error(err.message);
    }
    setExecuteLoading(false);
  };

  const canSettleExpiredDispute = async (
    marketId: number
  ): Promise<boolean> => {
    if (!publicClient) return false;

    try {
      const isEscalated = await publicClient.readContract({
        address: contracts.proposal,
        abi: ABIS.Proposal,
        functionName: "isEscalated",
        args: [BigInt(marketId)],
      });

      if (!isEscalated) return false;

      const escalationDeadline = (await publicClient.readContract({
        address: contracts.proposal,
        abi: ABIS.Proposal,
        functionName: "getEscalationDeadline",
        args: [BigInt(marketId)],
      })) as bigint;

      return Number(escalationDeadline) < Date.now() / 1000;
    } catch (err: any) {
      console.error(err.message);
      return false;
    }
  };

  useEffect(() => {
    if (!marketLoading && !market && marketId) {
      getMarketInfo();
    }
  }, [marketId]);

  useEffect(() => {
    if (marketId) {
      canSettleExpiredDispute(marketId).then(setCanSettle);
    }
  }, [marketId]);

  return {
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
  };
};

export default useMarket;
