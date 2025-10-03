import { Address, BigInt, ByteArray, Bytes } from "@graphprotocol/graph-ts";
import {
  ProposalDisputeVoteCast as ProposalDisputeVoteCastEvent,
  ExpiredProposalDisputeProcessed as ExpiredProposalDisputeProcessedEvent,
  BlacklistProposed as BlacklistProposedEvent,
  BlacklistVoteCast as BlacklistVoteCastEvent,
  BlacklistExecuted as BlacklistExecutedEvent,
  PenaltyForgiveProposed as PenaltyForgiveProposedEvent,
  PenaltyForgiveVoteCast as PenaltyForgiveVoteCastEvent,
  PenaltyForgiveExecuted as PenaltyForgiveExecutedEvent,
  RewardsClaimed as RewardsClaimedEvent,
  Council,
} from "../generated/Council/Council";
import { Proposal as ProposalContract } from "../generated/Proposal/Proposal";
import {
  Blacklist,
  BlacklistVote,
  PenaltyForgiveVote,
  PenaltyForgive,
  ProposalDisputeVote,
  Proposal,
  User,
  Market,
} from "../generated/schema";
import { BlacklistMetadata as BlacklistMetadataTemplate } from "../generated/templates";

export function handleProposalDisputeVoteCast(
  event: ProposalDisputeVoteCastEvent
): void {
  let entity = new ProposalDisputeVote(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  );
  let proposalId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.proposalId)
  );
  let contract = Council.bind(event.address);
  let data = contract.getProposalDisputeVote(
    event.params.proposalId,
    event.transaction.from
  );
  entity.marketId = event.params.proposalId;
  entity.proposal = proposalId;
  entity.voter = event.transaction.from;
  entity.support = data.support;
  entity.voted = data.voted;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();

  let proposal = Proposal.load(proposalId);

  if (proposal) {
    let votes = proposal.votes;

    if (!votes) {
      votes = [];
    }
    votes.push(entity.id);
    proposal.votes = votes;

    if (data.support) {
      proposal.yesDisputeVotes = proposal.yesDisputeVotes.plus(
        BigInt.fromI32(1)
      );
    } else {
      proposal.noDisputeVotes = proposal.noDisputeVotes.plus(BigInt.fromI32(1));
    }

    proposal.save();
  }

  let user = User.load(event.transaction.from);

  if (!user) {
    user = new User(event.transaction.from);
  }
  let votes = user.proposalVotes;
  let voterData = contract.getVoter(event.transaction.from);
  if (!votes) {
    votes = [];
  }

  votes.push(entity.id);
  user.proposalVotes = votes;
  user.firstActivityBlock = voterData.firstActivityBlock;
  user.eligibleDisputeCount = voterData.eligibleDisputeCount;
  user.save();
}

export function handleExpiredProposalDisputeProcessed(
  event: ExpiredProposalDisputeProcessedEvent
): void {
  let proposal = Proposal.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );

  if (proposal) {
    for (let i = 0; i < (proposal.votes as Bytes[]).length; i++) {
      let vote = ProposalDisputeVote.load((proposal.votes as Bytes[])[i]);
      if (vote) {
        let user = User.load(vote.voter);
        if (user) {
          let contract = Council.bind(event.address);
          let data = contract.getVoter(Address.fromBytes(vote.voter));

          user.participationPoints = data.participationPoints;
          user.totalPendingRewards = data.totalPendingRewards;
          user.save();
        }
      }
    }

    proposal.save();
  }
}

export function handleBlacklistProposed(event: BlacklistProposedEvent): void {
  let entity = new Blacklist(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.blacklistId))
  );

  let contract = Council.bind(event.address);
  let data = contract.getBlacklist(event.params.blacklistId);
  let marketId = Bytes.fromByteArray(ByteArray.fromBigInt(data.marketId));
  let marketEntity = Market.load(marketId);

  entity.blockNumber = event.block.number;
  entity.blacklistId = event.params.blacklistId;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;
  entity.uri = data.reason;
  entity.market = marketId;
  entity.proposer = data.proposer;
  entity.executed = false;
  entity.yesVotes = BigInt.fromI32(0);
  entity.noVotes = BigInt.fromI32(0);
  entity.deadline = data.deadline;
  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    BlacklistMetadataTemplate.create(ipfsHash);
  }

  entity.save();

  if (marketEntity) {
    marketEntity.blacklist = entity.id;
    marketEntity.save();
  }

  let user = User.load(data.proposer);
  if (user) {
    let blacklists = user.blacklists;
    if (!blacklists) {
      blacklists = [];
    }
    blacklists.push(entity.id);
    user.blacklists = blacklists;
    user.save();
  }
}

export function handleBlacklistVoteCast(event: BlacklistVoteCastEvent): void {
  let entity = new BlacklistVote(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  );
  let blacklistId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.blacklistId)
  );
  let contract = Council.bind(event.address);
  let data = contract.getBlacklistVote(
    event.params.blacklistId,
    event.transaction.from
  );

  entity.blacklist = blacklistId;
  entity.voter = event.transaction.from;
  entity.support = data.support;
  entity.voted = data.voted;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();

  let blacklist = Blacklist.load(blacklistId);

  if (blacklist) {
    let votes = blacklist.votes;

    if (!votes) {
      votes = [];
    }
    votes.push(entity.id);
    blacklist.votes = votes;

    if (data.support) {
      blacklist.yesVotes = blacklist.yesVotes.plus(BigInt.fromI32(1));
    } else {
      blacklist.noVotes = blacklist.noVotes.plus(BigInt.fromI32(1));
    }

    blacklist.save();
  }

  let user = User.load(event.transaction.from);

  if (!user) {
    user = new User(event.transaction.from);
  }
  let votes = user.blacklistVotes;

  if (!votes) {
    votes = [];
  }
  votes.push(entity.id);
  user.blacklistVotes = votes;
  user.save();
}

export function handleBlacklistExecuted(event: BlacklistExecutedEvent): void {
  let blacklistId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.blacklistId)
  );
  let blacklist = Blacklist.load(blacklistId);

  if (blacklist) {
    blacklist.executed = true;
    blacklist.save();
  }

  let contract = Council.bind(event.address);
  let data = contract.getBlacklist(event.params.blacklistId);
  let marketId = Bytes.fromByteArray(ByteArray.fromBigInt(data.marketId));
  let marketEntity = Market.load(marketId);
  if (marketEntity) {
    marketEntity.isBlacklisted = true;
    marketEntity.save();
  }
}

export function handlePenaltyForgiveProposed(
  event: PenaltyForgiveProposedEvent
): void {
  let entity = new PenaltyForgive(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.penaltyForgiveId))
  );

  let contract = Council.bind(event.address);
  let data = contract.getPenaltyForgive(event.params.penaltyForgiveId);

  let proposer = User.load(data.proposer);
  if (!proposer) {
    proposer = new User(data.proposer);
  }
  let penalties = proposer.penalties;
  if (!penalties) {
    penalties = [];
  }
  penalties.push(entity.id);
  proposer.penalties = penalties;
  proposer.save();

  let target = User.load(data.targetUser);
  if (!target) {
    target = new User(data.targetUser);
  }
  let penaltiesReceived = target.penaltiesRecieved;
  if (!penaltiesReceived) {
    penaltiesReceived = [];
  }
  penaltiesReceived.push(entity.id);
  target.penaltiesRecieved = penaltiesReceived;
  target.save();
  entity.penaltyForgiveId = event.params.penaltyForgiveId;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;
  entity.targetUser = data.targetUser;
  entity.proposer = data.proposer;
  entity.executed = false;
  entity.yesVotes = BigInt.fromI32(0);
  entity.noVotes = BigInt.fromI32(0);
  entity.deadline = data.deadline;

  entity.save();
}

export function handlePenaltyForgiveVoteCast(
  event: PenaltyForgiveVoteCastEvent
): void {
  let entity = new PenaltyForgiveVote(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  );
  let penaltyId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.penaltyForgiveId)
  );
  let contract = Council.bind(event.address);
  let data = contract.getPenaltyForgiveVote(
    event.params.penaltyForgiveId,
    event.transaction.from
  );

  entity.penaltyForgive = penaltyId;
  entity.voter = event.transaction.from;
  entity.support = data.support;
  entity.voted = data.voted;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();

  let penalty = PenaltyForgive.load(penaltyId);

  if (penalty) {
    let votes = penalty.votes;

    if (!votes) {
      votes = [];
    }
    votes.push(entity.id);
    penalty.votes = votes;

    if (data.support) {
      penalty.yesVotes = penalty.yesVotes.plus(BigInt.fromI32(1));
    } else {
      penalty.noVotes = penalty.noVotes.plus(BigInt.fromI32(1));
    }

    penalty.save();
  }

  let user = User.load(event.transaction.from);

  if (!user) {
    user = new User(event.transaction.from);
  }
  let votes = user.penaltyVotes;

  if (!votes) {
    votes = [];
  }
  votes.push(entity.id);
  user.penaltyVotes = votes;
  user.save();
}

export function handlePenaltyForgiveExecuted(
  event: PenaltyForgiveExecutedEvent
): void {
  let penaltyId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.penaltyForgiveId)
  );
  let penalty = PenaltyForgive.load(penaltyId);

  if (penalty) {
    penalty.executed = true;
    penalty.save();

    let user = User.load(penalty.targetUser);

    if (user) {
      let councilContract = Council.bind(event.address);
      let contract = ProposalContract.bind(councilContract.proposal());
      let data = contract.getUserReputation(
        Address.fromBytes(penalty.targetUser)
      );
      user.slashMultiplier = data.slashMultiplier;

      user.save();
    }
  }
}

export function handleRewardsClaimed(event: RewardsClaimedEvent): void {
  let user = User.load(event.params.claimer);

  if (user) {
    let rewards = user.councilRewardsClaimed;
    if (!rewards) {
      rewards = BigInt.fromI32(0);
    }
    user.councilRewardsClaimed = rewards.plus(event.params.finalRewards);
    user.save();
  }
}
