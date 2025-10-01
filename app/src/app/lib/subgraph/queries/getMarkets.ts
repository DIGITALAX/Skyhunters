import { skyhuntersClient } from "../clients/graphql";
import { gql } from "@apollo/client";

const ALL_MARKETS = `
query($first: Int!, $skip: Int!) {
  markets(orderBy: blockTimestamp, orderDirection: desc, first: $first, skip: $skip) {
    
  }
}
`;

export const getAllMarkets = async (
  first: number,
  skip: number
): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(ALL_MARKETS),
    variables: {
      first,
      skip,
    },
    fetchPolicy: "no-cache",
    errorPolicy: "all",
  });
  const timeoutPromise = new Promise((resolve) => {
    setTimeout(() => {
      resolve({ timedOut: true });
    }, 60000);
  });

  const result: any = await Promise.race([queryPromise, timeoutPromise]);
  if (result.timedOut) {
    return;
  } else {
    return result;
  }
};

const MARKET = `
query($marketId: Int!) {
  markets(where: {marketId: $marketId}) {
    
  }
}
`;

export const getMarket = async (marketId: number): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(MARKET),
    variables: {
      marketId,
    },
    fetchPolicy: "no-cache",
    errorPolicy: "all",
  });
  const timeoutPromise = new Promise((resolve) => {
    setTimeout(() => {
      resolve({ timedOut: true });
    }, 60000);
  });

  const result: any = await Promise.race([queryPromise, timeoutPromise]);
  if (result.timedOut) {
    return;
  } else {
    return result;
  }
};
