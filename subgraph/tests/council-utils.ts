import { newMockEvent } from "matchstick-as"
import { ethereum, BigInt, Address } from "@graphprotocol/graph-ts"
import {
  BlacklistExecuted,
  BlacklistProposed,
  BlacklistVoteCast,
  CouncilMemberAdded,
  CouncilMemberRemoved,
  DecisionExecuted,
  DecisionProposed,
  ParametersUpdated,
  PenaltyForgiven,
  PenaltyForgivenessProposed,
  PenaltyForgivenessVote,
  RewardsClaimed,
  VoteCast
} from "../generated/Council/Council"

export function createBlacklistExecutedEvent(
  voteId: BigInt,
  marketId: BigInt,
  blacklistAction: boolean,
  passed: boolean
): BlacklistExecuted {
  let blacklistExecutedEvent = changetype<BlacklistExecuted>(newMockEvent())

  blacklistExecutedEvent.parameters = new Array()

  blacklistExecutedEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  blacklistExecutedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  blacklistExecutedEvent.parameters.push(
    new ethereum.EventParam(
      "blacklistAction",
      ethereum.Value.fromBoolean(blacklistAction)
    )
  )
  blacklistExecutedEvent.parameters.push(
    new ethereum.EventParam("passed", ethereum.Value.fromBoolean(passed))
  )

  return blacklistExecutedEvent
}

export function createBlacklistProposedEvent(
  voteId: BigInt,
  marketId: BigInt,
  blacklistAction: boolean,
  proposer: Address,
  reason: string
): BlacklistProposed {
  let blacklistProposedEvent = changetype<BlacklistProposed>(newMockEvent())

  blacklistProposedEvent.parameters = new Array()

  blacklistProposedEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  blacklistProposedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  blacklistProposedEvent.parameters.push(
    new ethereum.EventParam(
      "blacklistAction",
      ethereum.Value.fromBoolean(blacklistAction)
    )
  )
  blacklistProposedEvent.parameters.push(
    new ethereum.EventParam("proposer", ethereum.Value.fromAddress(proposer))
  )
  blacklistProposedEvent.parameters.push(
    new ethereum.EventParam("reason", ethereum.Value.fromString(reason))
  )

  return blacklistProposedEvent
}

export function createBlacklistVoteCastEvent(
  voteId: BigInt,
  voter: Address,
  support: boolean
): BlacklistVoteCast {
  let blacklistVoteCastEvent = changetype<BlacklistVoteCast>(newMockEvent())

  blacklistVoteCastEvent.parameters = new Array()

  blacklistVoteCastEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  blacklistVoteCastEvent.parameters.push(
    new ethereum.EventParam("voter", ethereum.Value.fromAddress(voter))
  )
  blacklistVoteCastEvent.parameters.push(
    new ethereum.EventParam("support", ethereum.Value.fromBoolean(support))
  )

  return blacklistVoteCastEvent
}

export function createCouncilMemberAddedEvent(
  member: Address
): CouncilMemberAdded {
  let councilMemberAddedEvent = changetype<CouncilMemberAdded>(newMockEvent())

  councilMemberAddedEvent.parameters = new Array()

  councilMemberAddedEvent.parameters.push(
    new ethereum.EventParam("member", ethereum.Value.fromAddress(member))
  )

  return councilMemberAddedEvent
}

export function createCouncilMemberRemovedEvent(
  member: Address
): CouncilMemberRemoved {
  let councilMemberRemovedEvent =
    changetype<CouncilMemberRemoved>(newMockEvent())

  councilMemberRemovedEvent.parameters = new Array()

  councilMemberRemovedEvent.parameters.push(
    new ethereum.EventParam("member", ethereum.Value.fromAddress(member))
  )

  return councilMemberRemovedEvent
}

export function createDecisionExecutedEvent(
  proposalId: BigInt,
  passed: boolean,
  finalAnswer: BigInt
): DecisionExecuted {
  let decisionExecutedEvent = changetype<DecisionExecuted>(newMockEvent())

  decisionExecutedEvent.parameters = new Array()

  decisionExecutedEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  decisionExecutedEvent.parameters.push(
    new ethereum.EventParam("passed", ethereum.Value.fromBoolean(passed))
  )
  decisionExecutedEvent.parameters.push(
    new ethereum.EventParam(
      "finalAnswer",
      ethereum.Value.fromUnsignedBigInt(finalAnswer)
    )
  )

  return decisionExecutedEvent
}

export function createDecisionProposedEvent(
  proposalId: BigInt,
  proposedAnswer: BigInt
): DecisionProposed {
  let decisionProposedEvent = changetype<DecisionProposed>(newMockEvent())

  decisionProposedEvent.parameters = new Array()

  decisionProposedEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  decisionProposedEvent.parameters.push(
    new ethereum.EventParam(
      "proposedAnswer",
      ethereum.Value.fromUnsignedBigInt(proposedAnswer)
    )
  )

  return decisionProposedEvent
}

export function createParametersUpdatedEvent(
  votingPeriod: BigInt,
  quorum: BigInt,
  executionDelay: BigInt
): ParametersUpdated {
  let parametersUpdatedEvent = changetype<ParametersUpdated>(newMockEvent())

  parametersUpdatedEvent.parameters = new Array()

  parametersUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "votingPeriod",
      ethereum.Value.fromUnsignedBigInt(votingPeriod)
    )
  )
  parametersUpdatedEvent.parameters.push(
    new ethereum.EventParam("quorum", ethereum.Value.fromUnsignedBigInt(quorum))
  )
  parametersUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "executionDelay",
      ethereum.Value.fromUnsignedBigInt(executionDelay)
    )
  )

  return parametersUpdatedEvent
}

export function createPenaltyForgivenEvent(
  voteId: BigInt,
  targetUser: Address
): PenaltyForgiven {
  let penaltyForgivenEvent = changetype<PenaltyForgiven>(newMockEvent())

  penaltyForgivenEvent.parameters = new Array()

  penaltyForgivenEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  penaltyForgivenEvent.parameters.push(
    new ethereum.EventParam(
      "targetUser",
      ethereum.Value.fromAddress(targetUser)
    )
  )

  return penaltyForgivenEvent
}

export function createPenaltyForgivenessProposedEvent(
  voteId: BigInt,
  targetUser: Address,
  proposer: Address
): PenaltyForgivenessProposed {
  let penaltyForgivenessProposedEvent =
    changetype<PenaltyForgivenessProposed>(newMockEvent())

  penaltyForgivenessProposedEvent.parameters = new Array()

  penaltyForgivenessProposedEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  penaltyForgivenessProposedEvent.parameters.push(
    new ethereum.EventParam(
      "targetUser",
      ethereum.Value.fromAddress(targetUser)
    )
  )
  penaltyForgivenessProposedEvent.parameters.push(
    new ethereum.EventParam("proposer", ethereum.Value.fromAddress(proposer))
  )

  return penaltyForgivenessProposedEvent
}

export function createPenaltyForgivenessVoteEvent(
  voteId: BigInt,
  voter: Address,
  support: boolean
): PenaltyForgivenessVote {
  let penaltyForgivenessVoteEvent =
    changetype<PenaltyForgivenessVote>(newMockEvent())

  penaltyForgivenessVoteEvent.parameters = new Array()

  penaltyForgivenessVoteEvent.parameters.push(
    new ethereum.EventParam("voteId", ethereum.Value.fromUnsignedBigInt(voteId))
  )
  penaltyForgivenessVoteEvent.parameters.push(
    new ethereum.EventParam("voter", ethereum.Value.fromAddress(voter))
  )
  penaltyForgivenessVoteEvent.parameters.push(
    new ethereum.EventParam("support", ethereum.Value.fromBoolean(support))
  )

  return penaltyForgivenessVoteEvent
}

export function createRewardsClaimedEvent(
  voter: Address,
  rewards: BigInt,
  penalty: BigInt
): RewardsClaimed {
  let rewardsClaimedEvent = changetype<RewardsClaimed>(newMockEvent())

  rewardsClaimedEvent.parameters = new Array()

  rewardsClaimedEvent.parameters.push(
    new ethereum.EventParam("voter", ethereum.Value.fromAddress(voter))
  )
  rewardsClaimedEvent.parameters.push(
    new ethereum.EventParam(
      "rewards",
      ethereum.Value.fromUnsignedBigInt(rewards)
    )
  )
  rewardsClaimedEvent.parameters.push(
    new ethereum.EventParam(
      "penalty",
      ethereum.Value.fromUnsignedBigInt(penalty)
    )
  )

  return rewardsClaimedEvent
}

export function createVoteCastEvent(
  proposalId: BigInt,
  voter: Address,
  vote: boolean
): VoteCast {
  let voteCastEvent = changetype<VoteCast>(newMockEvent())

  voteCastEvent.parameters = new Array()

  voteCastEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  voteCastEvent.parameters.push(
    new ethereum.EventParam("voter", ethereum.Value.fromAddress(voter))
  )
  voteCastEvent.parameters.push(
    new ethereum.EventParam("vote", ethereum.Value.fromBoolean(vote))
  )

  return voteCastEvent
}
