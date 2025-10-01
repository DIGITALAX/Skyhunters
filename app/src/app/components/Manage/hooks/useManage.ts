import { useCallback, useContext, useEffect, useRef, useState } from "react";
import { Market } from "../../Common/types/common.types";
import { useAccount, usePublicClient, useWalletClient } from "wagmi";
import {
  getUserMarkets,
  getUserOrderHistory,
  getUserOrdersActive,
} from "@/app/lib/subgraph/queries/getUserInfo";
import { AppContext } from "@/app/lib/Providers";
import {
  getCoreContractAddresses,
  getCurrentNetwork,
} from "@/app/lib/constants";
import { ABIS } from "@/abis";

const useManage = () => {
  const [marketsCreated, setMarketsCreated] = useState<Market[]>([]);
  const [activeOrders, setActiveOrders] = useState<Market[]>([]);
  const [orderHistory, setOrderHistory] = useState<Market[]>([]);
  const [marketsCreatedLoading, setMarketsCreatedLoading] =
    useState<boolean>(false);
  const [orderHistoryLoading, setOrderHistoryLoading] =
    useState<boolean>(false);
  const [activeOrdersLoading, setActiveOrdersLoading] =
    useState<boolean>(false);
  const [roleStatusLoading, setRoleStatusLoading] = useState<boolean>(false);
  const [marketsCreatedSkip, setMarketsCreatedSkip] = useState<number>(0);
  const [activeOrdersSkip, setActiveOrdersSkip] = useState<number>(0);
  const [orderHistorySkip, setOrderHistorySkip] = useState<number>(0);
  const [hasMoreMarketsCreated, setHasMoreMarketsCreated] =
    useState<boolean>(true);
  const [hasMoreActiveOrders, setHasMoreActiveOrders] = useState<boolean>(true);
  const [hasMoreOrderHistory, setHasMoreOrderHistory] = useState<boolean>(true);
  const lastRequestTime = useRef<number>(0);
  const requestCache = useRef<{ [key: string]: any }>({});
  const { address } = useAccount();
  const publicClient = usePublicClient();
  const { data: walletClient } = useWalletClient();
  const context = useContext(AppContext);
  const network = getCurrentNetwork();
  const contracts = getCoreContractAddresses(network.chainId);

  const checkRoleStatus = async (
    roleType: "creator" | "proposer" | "blacklister" | "council"
  ) => {
    if (!address || !publicClient) return;
    setRoleStatusLoading(true);
    try {
      let roleEnum: number;
      switch (roleType) {
        case "creator":
          roleEnum = 0;
          break;
        case "proposer":
          roleEnum = 1;
          break;
        case "blacklister":
          roleEnum = 2;
          break;
        case "council":
          roleEnum = 3;
          break;
        default:
          return;
      }

      const hasRoleFromContract = await publicClient.readContract({
        address: contracts.accessControl as `0x${string}`,
        abi: ABIS.AccessControl,
        functionName: "hasRole",
        args: [address, roleEnum],
      });

      const currentRoleValue = context?.roles?.[roleType] || false;

      if (hasRoleFromContract !== currentRoleValue) {
        const updatedRoles = {
          creator: context?.roles?.creator || false,
          proposer: context?.roles?.proposer || false,
          blacklister: context?.roles?.blacklister || false,
          council: context?.roles?.council || false,
          [roleType]: hasRoleFromContract,
        };
        context?.setRoles(updatedRoles);
        context?.showSuccess(
          `Role ${roleType} updated: ${hasRoleFromContract ? "TRUE" : "FALSE"}`
        );
      } else {
        context?.showSuccess(
          `Role ${roleType} confirmed: ${
            hasRoleFromContract ? "TRUE" : "FALSE"
          }`
        );
      }
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to check role ${roleType}: ${err.message}`);
    }
    setRoleStatusLoading(false);
  };

  const redeemWinnings = async (marketId: number) => {
    if (!address || !walletClient || !publicClient) return;
    setRoleStatusLoading(true);
    try {
      const hash = await walletClient.writeContract({
        address: contracts.market as `0x${string}`,
        abi: ABIS.Markets,
        functionName: "redeemWinnings",
        args: [marketId],
      });

      await publicClient.waitForTransactionReceipt({ hash });
      context?.showSuccess("Winnings redeemed successfully!", hash);
    } catch (err: any) {
      console.error(err.message);
      context?.showError(`Failed to redeem winnings: ${err.message}`);
    }
    setRoleStatusLoading(false);
  };

  const getMarketsCreated = useCallback(
    async (reset: boolean = false) => {
      if (!address) return;

      const now = Date.now();
      const timeSinceLastRequest = now - lastRequestTime.current;

      if (timeSinceLastRequest < 1000) return;
      if (marketsCreatedLoading) return;

      setMarketsCreatedLoading(true);
      lastRequestTime.current = now;

      try {
        const skipValue = reset ? 0 : marketsCreatedSkip;
        const cacheKey = `markets-created-${address}-${skipValue}`;

        if (requestCache.current[cacheKey] && !reset) {
          const cachedData = requestCache.current[cacheKey];
          const newMarketsCreated = [...marketsCreated, ...(cachedData || [])];
          setMarketsCreatedSkip((prev) => prev + 20);
          setMarketsCreatedLoading(false);
          setMarketsCreated(newMarketsCreated);
          return;
        }

        const data = await getUserMarkets(address, 20, skipValue);
        let allMarketsCreated = data?.data?.markets;

        if (!allMarketsCreated || allMarketsCreated.length < 20) {
          setHasMoreMarketsCreated(false);
        }

        requestCache.current[cacheKey] = allMarketsCreated;

        if (reset) {
          setMarketsCreated(allMarketsCreated || []);
          setMarketsCreatedSkip(20);
        } else {
          const newMarketsCreated = [
            ...marketsCreated,
            ...(allMarketsCreated || []),
          ];
          setMarketsCreated(newMarketsCreated);
          setMarketsCreatedSkip((prev) => prev + 20);
        }
      } catch (err: any) {
        console.error(err.message);
      }
      setMarketsCreatedLoading(false);
    },
    [marketsCreatedSkip, marketsCreated, marketsCreatedLoading, address]
  );

  const getActiveOrders = useCallback(
    async (reset: boolean = false) => {
      if (!address) return;

      const now = Date.now();
      const timeSinceLastRequest = now - lastRequestTime.current;

      if (timeSinceLastRequest < 1000) return;
      if (activeOrdersLoading) return;

      setActiveOrdersLoading(true);
      lastRequestTime.current = now;

      try {
        const skipValue = reset ? 0 : activeOrdersSkip;
        const cacheKey = `active-orders-${address}-${skipValue}`;

        if (requestCache.current[cacheKey] && !reset) {
          const cachedData = requestCache.current[cacheKey];
          const newActiveOrders = [...activeOrders, ...(cachedData || [])];
          setActiveOrdersSkip((prev) => prev + 20);
          setActiveOrdersLoading(false);
          setActiveOrders(newActiveOrders);
          return;
        }

        const data = await getUserOrdersActive(address, 20, skipValue);
        let allActiveOrders = data?.data?.markets;

        if (!allActiveOrders || allActiveOrders.length < 20) {
          setHasMoreActiveOrders(false);
        }

        requestCache.current[cacheKey] = allActiveOrders;

        if (reset) {
          setActiveOrders(allActiveOrders || []);
          setActiveOrdersSkip(20);
        } else {
          const newActiveOrders = [...activeOrders, ...(allActiveOrders || [])];
          setActiveOrders(newActiveOrders);
          setActiveOrdersSkip((prev) => prev + 20);
        }
      } catch (err: any) {
        console.error(err.message);
      }
      setActiveOrdersLoading(false);
    },
    [activeOrdersSkip, activeOrders, activeOrdersLoading, address]
  );

  const getOrderHistory = useCallback(
    async (reset: boolean = false) => {
      if (!address) return;

      const now = Date.now();
      const timeSinceLastRequest = now - lastRequestTime.current;

      if (timeSinceLastRequest < 1000) return;
      if (orderHistoryLoading) return;

      setOrderHistoryLoading(true);
      lastRequestTime.current = now;

      try {
        const skipValue = reset ? 0 : orderHistorySkip;
        const cacheKey = `order-history-${address}-${skipValue}`;

        if (requestCache.current[cacheKey] && !reset) {
          const cachedData = requestCache.current[cacheKey];
          const newOrderHistory = [...orderHistory, ...(cachedData || [])];
          setOrderHistorySkip((prev) => prev + 20);
          setOrderHistoryLoading(false);
          setOrderHistory(newOrderHistory);
          return;
        }

        const data = await getUserOrderHistory(address, 20, skipValue);
        let allOrderHistory = data?.data?.markets;

        if (!allOrderHistory || allOrderHistory.length < 20) {
          setHasMoreOrderHistory(false);
        }

        requestCache.current[cacheKey] = allOrderHistory;

        if (reset) {
          setOrderHistory(allOrderHistory || []);
          setOrderHistorySkip(20);
        } else {
          const newOrderHistory = [...orderHistory, ...(allOrderHistory || [])];
          setOrderHistory(newOrderHistory);
          setOrderHistorySkip((prev) => prev + 20);
        }
      } catch (err: any) {
        console.error(err.message);
      }
      setOrderHistoryLoading(false);
    },
    [orderHistorySkip, orderHistory, orderHistoryLoading, address]
  );

  useEffect(() => {
    if (address) {
      if (marketsCreated.length < 1 && !marketsCreatedLoading) {
        getMarketsCreated(true);
      }
      if (activeOrders.length < 1 && !activeOrdersLoading) {
        getActiveOrders(true);
      }
      if (orderHistory.length < 1 && !orderHistoryLoading) {
        getOrderHistory(true);
      }
    }
  }, [
    address,
    getMarketsCreated,
    getActiveOrders,
    getOrderHistory,
    marketsCreated.length,
    activeOrders.length,
    orderHistory.length,
    marketsCreatedLoading,
    activeOrdersLoading,
    orderHistoryLoading,
  ]);

  const loadMoreMarketsCreated = useCallback(() => {
    if (!marketsCreatedLoading && hasMoreMarketsCreated) {
      getMarketsCreated(false);
    }
  }, [getMarketsCreated, marketsCreatedLoading, hasMoreMarketsCreated]);

  const loadMoreActiveOrders = useCallback(() => {
    if (!activeOrdersLoading && hasMoreActiveOrders) {
      getActiveOrders(false);
    }
  }, [getActiveOrders, activeOrdersLoading, hasMoreActiveOrders]);

  const loadMoreOrderHistory = useCallback(() => {
    if (!orderHistoryLoading && hasMoreOrderHistory) {
      getOrderHistory(false);
    }
  }, [getOrderHistory, orderHistoryLoading, hasMoreOrderHistory]);


  return {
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
  };
};

export default useManage;
