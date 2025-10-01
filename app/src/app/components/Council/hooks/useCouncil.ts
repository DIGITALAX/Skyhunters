import { getCouncil } from "@/app/lib/subgraph/queries/getCouncil";
import { useContext, useEffect, useState } from "react";
import { useAccount, usePublicClient, useWalletClient } from "wagmi";
import { Council } from "../../Common/types/common.types";
import { AppContext } from "@/app/lib/Providers";
import {
  getCoreContractAddresses,
  getCurrentNetwork,
} from "@/app/lib/constants";
import { ABIS } from "@/abis";

const useCouncil = () => {
  const { address } = useAccount();
  const publicClient = usePublicClient();
  const { data: walletClient } = useWalletClient();
  const context = useContext(AppContext);
  const network = getCurrentNetwork();
  const contracts = getCoreContractAddresses(network.chainId);

  const [councilLoading, setCouncilLoading] = useState<boolean>(false);
  const [council, setCouncil] = useState<Council>();
  const [activeTab, setActiveTab] = useState<string>("decisions");

  const [newDecisionId, setNewDecisionId] = useState<string>("");
  const [newDecisionAnswer, setNewDecisionAnswer] = useState<string>("");
  const [newPenaltyTarget, setNewPenaltyTarget] = useState<string>("");
  const [newBlacklistMarketId, setNewBlacklistMarketId] = useState<string>("");
  const [newBlacklistReason, setNewBlacklistReason] = useState<string>("");
  const getCouncilUser = async () => {
    if (!address) return;
    try {
      const data = await getCouncil(address);
      setCouncil(data?.data?.councils?.[0]);
    } catch (err: any) {
      console.error(err.message);
    }
  };

  const proposeDecision = async () => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to propose decisions");
      return;
    }

    if (!newDecisionId || !newDecisionAnswer) {
      context?.showError("Please fill all required fields");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "proposeDecision",
        args: [BigInt(newDecisionId), BigInt(newDecisionAnswer)],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Decision proposed successfully!", hash);

      setNewDecisionId("");
      setNewDecisionAnswer("");
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to propose decision: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const voteOnDecision = async (requestId: string, support: boolean) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to vote");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "vote",
        args: [BigInt(requestId), support],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess(`Vote cast: ${support ? "YES" : "NO"}`, hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to vote: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const executeDecision = async (requestId: string) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "executeDecision",
        args: [BigInt(requestId)],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Decision executed successfully!", hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to execute decision: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const proposePenaltyForgiveness = async () => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError(
        "You must have Council role to propose penalty forgiveness"
      );
      return;
    }

    if (!newPenaltyTarget) {
      context?.showError("Please enter target user address");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "proposePenaltyForgiveness",
        args: [newPenaltyTarget as `0x${string}`],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Penalty forgiveness proposed successfully!", hash);

      setNewPenaltyTarget("");
    } catch (err: any) {
      console.error(err.message);
      context?.showError(
        `Failed to propose penalty forgiveness: ${err.message}`
      );
    }
    setCouncilLoading(false);
  };

  const voteOnPenaltyForgiveness = async (voteId: string, support: boolean) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to vote");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "votePenaltyForgiveness",
        args: [BigInt(voteId), support],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess(`Vote cast: ${support ? "YES" : "NO"}`, hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to vote: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const executePenaltyForgiveness = async (voteId: string) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "executePenaltyForgiveness",
        args: [BigInt(voteId)],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Penalty forgiveness executed successfully!", hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(
        `Failed to execute penalty forgiveness: ${err.message}`
      );
    }
    setCouncilLoading(false);
  };

  const proposeMarketBlacklist = async () => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.blacklister) {
      context?.showError(
        "You must have Blacklister role to propose blacklists"
      );
      return;
    }

    if (!newBlacklistMarketId || !newBlacklistReason) {
      context?.showError("Please fill all required fields");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "proposeMarketBlacklist",
        args: [BigInt(newBlacklistMarketId), newBlacklistReason],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Market blacklist proposed successfully!", hash);

      setNewBlacklistMarketId("");
      setNewBlacklistReason("");
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to propose blacklist: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const voteOnMarketBlacklist = async (voteId: string, support: boolean) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to vote");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "voteOnMarketBlacklist",
        args: [BigInt(voteId), support],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess(`Vote cast: ${support ? "YES" : "NO"}`, hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to vote: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const executeMarketBlacklist = async (voteId: string) => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "executeMarketBlacklist",
        args: [BigInt(voteId)],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Market blacklist executed successfully!", hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to execute blacklist: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  const claimAllCouncilRewards = async () => {
    if (!address || !walletClient || !publicClient) {
      context?.showError("Please connect your wallet");
      return;
    }

    if (!context?.roles?.council) {
      context?.showError("You must have Council role to claim rewards");
      return;
    }

    setCouncilLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.council as `0x${string}`,
        abi: ABIS.Council,
        functionName: "claimAllRewards",
        args: [],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Council rewards claimed successfully!", hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to claim rewards: ${err.message}`);
    }
    setCouncilLoading(false);
  };

  useEffect(() => {
    if (address && !councilLoading && !council) {
      getCouncilUser();
    }
  }, [address]);

  return {
    councilLoading,
    council,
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
  };
};

export default useCouncil;
