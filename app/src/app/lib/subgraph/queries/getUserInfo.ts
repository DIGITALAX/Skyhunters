import { skyhuntersClient } from "../clients/graphql";
import { gql } from "@apollo/client";

const USER_MARKETS = `
query($user: String!, $first: Int!, $skip: Int!) {
  markets(where: {user: $user}, first: $first, skip: $skip) {
    
  }
}
`;

export const getUserMarkets = async (
  user: string,
  first: number,
  skip: number
): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(USER_MARKETS),
    variables: {
      user,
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

const ACTIVE_ORDERS = `
query($user: String!, $first: Int!, $skip: Int!) {
  markets(where: {user: $user}, first: $first, skip: $skip) {
    
  }
}
`;

export const getUserOrdersActive = async (
  user: string,
  first: number,
  skip: number
): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(ACTIVE_ORDERS),
    variables: {
      user,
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

const ORDER_HISTORY = `
query($user: String!, $first: Int!, $skip: Int!) {
  markets(where: {user: $user}, first: $first, skip: $skip) {
    
  }
}
`;

export const getUserOrderHistory = async (
  user: string,
  first: number,
  skip: number
): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(ORDER_HISTORY),
    variables: {
      user,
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
