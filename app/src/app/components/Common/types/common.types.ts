import { NETWORKS } from "@/app/lib/constants";
import { SetStateAction } from "react";

export type Page = "explore" | "create" | "manage" | "council";

export type NetworkConfig = (typeof NETWORKS)[keyof typeof NETWORKS];

export interface CoreContractAddresses {
  accessControl: `0x${string}`;
  council: `0x${string}`;
  mona: `0x${string}`;
  market: `0x${string}`;
  proposal: `0x${string}`;
  treasury: `0x${string}`;
}

export interface Market {
  marketId: string;
  creator: string;
  question: string;
  resolutionSpec: ResolutionSpec;
  endTime: string;
  fee: string;
  isFinalized: boolean;
  finalAnswer: string;
  isBlacklisted: boolean;
  totalVolume: string;
  buyOrderIds: Order[];
  sellOrderIds: Order[];
  blockTimestamp: string;
  transactionHash: string;
  marketFees: string;
  proposal?: Proposal;
  blacklistVote?: BlacklistVote;
  decision?: Decision;
  userBalance?: UserBalance;
  isEscalated?: boolean;
  escalationDeadline?: string;
}

export interface Decision {
  requestId: string;
  proposedAnswer: string;
  voters: string[];
  yesVotes: string;
  noVotes: string;
  deadline: string;
  executed: boolean;
  passed: boolean;
  hasVoted: boolean;
  canExecute: boolean;
}

export interface BlacklistVote {
  voteId: string;
  marketId: string;
  proposer: string;
  reason: string;
  yesVotes: string;
  noVotes: string;
  deadline: string;
  executed: boolean;
  hasVoted: boolean;
  canExecute: boolean;
}

export interface Proposal {
  proposer: string;
  answer: string;
  proposerBondId: string;
  livenessEnds: string;
  disputed: boolean;
  disputer: string;
  disputerBondId: string;
}

export interface Order {
  maker: string;
  marketId: string;
  orderType: number;
  answer: number;
  price: string;
  amount: string;
  filled: string;
  cancelled: boolean;
  orderId: string;
  blockTimestamp: string;
  transactionHash: string;
}

export interface ResolutionSpec {
  source: string;
  roundingMethod: string;
  failoverSource: string;
}

export interface UserBalance {
  yesShares: string;
  noShares: string;
  winnings: string;
  orderIds: string[];
}

export interface Council {
  decisions: Decision[];
  penalties: PenaltyVote[];
  blacklists: BlacklistVote[];
  info: VoterInfo;
}

export interface VoterInfo {
  totalPendingRewards: string;
  participationPoints: string;
  disputeIds: string[];
}

export interface PenaltyVote {
  voteId: string;
  targetUser: string;
  proposer: string;
  yesVotes: string;
  noVotes: string;
  deadline: string;
  executed: boolean;
  hasVoted: boolean;
  canExecute: boolean;
}

export interface Bond {
  monaAmount: string;
  nftAddresses: string[];
  nftTokenIds: string[];
  isSlashed: boolean;
}

export interface AppContextType {
  showSuccess: (message: string, txHash?: string) => void;
  showError: (message: string) => void;
  hideSuccess: () => void;
  hideError: () => void;
  successData: SuccessData | null;
  errorData: ErrorData | null;
  roles: Role | undefined;
  setRoles: (e: SetStateAction<Role | undefined>) => void;
}

export interface SuccessData {
  message: string;
  txHash?: string;
}

export interface ErrorData {
  message: string;
}

export interface Role {
  creator: boolean;
  proposer: boolean;
  blacklister: boolean;
  council: boolean;
}
