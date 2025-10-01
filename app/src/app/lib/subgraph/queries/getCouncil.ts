import { skyhuntersClient } from "../clients/graphql";
import { gql } from "@apollo/client";

const COUNCIL = `
query($user: String!) {
  councils(where: {council: $user}) {
    
  }
}
`;

export const getCouncil = async (user: string): Promise<any> => {
  const queryPromise = skyhuntersClient.query({
    query: gql(COUNCIL),
    variables: {
      user,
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
