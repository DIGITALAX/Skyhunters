import { newMockEvent } from "matchstick-as"
import { ethereum, BigInt, Address } from "@graphprotocol/graph-ts"
import {
  BondParametersUpdated,
  ProposalCreated,
  ProposalDisputed,
  ProposalResolved,
  TreasuryUpdated
} from "../generated/Proposal/Proposal"

export function createBondParametersUpdatedEvent(
  baseBond: BigInt,
  scalingFactor: BigInt
): BondParametersUpdated {
  let bondParametersUpdatedEvent =
    changetype<BondParametersUpdated>(newMockEvent())

  bondParametersUpdatedEvent.parameters = new Array()

  bondParametersUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "baseBond",
      ethereum.Value.fromUnsignedBigInt(baseBond)
    )
  )
  bondParametersUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "scalingFactor",
      ethereum.Value.fromUnsignedBigInt(scalingFactor)
    )
  )

  return bondParametersUpdatedEvent
}

export function createProposalCreatedEvent(
  proposalId: BigInt,
  proposer: Address,
  answer: i32
): ProposalCreated {
  let proposalCreatedEvent = changetype<ProposalCreated>(newMockEvent())

  proposalCreatedEvent.parameters = new Array()

  proposalCreatedEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  proposalCreatedEvent.parameters.push(
    new ethereum.EventParam("proposer", ethereum.Value.fromAddress(proposer))
  )
  proposalCreatedEvent.parameters.push(
    new ethereum.EventParam(
      "answer",
      ethereum.Value.fromUnsignedBigInt(BigInt.fromI32(answer))
    )
  )

  return proposalCreatedEvent
}

export function createProposalDisputedEvent(
  proposalId: BigInt,
  disputer: Address
): ProposalDisputed {
  let proposalDisputedEvent = changetype<ProposalDisputed>(newMockEvent())

  proposalDisputedEvent.parameters = new Array()

  proposalDisputedEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  proposalDisputedEvent.parameters.push(
    new ethereum.EventParam("disputer", ethereum.Value.fromAddress(disputer))
  )

  return proposalDisputedEvent
}

export function createProposalResolvedEvent(
  proposalId: BigInt,
  finalAnswer: BigInt
): ProposalResolved {
  let proposalResolvedEvent = changetype<ProposalResolved>(newMockEvent())

  proposalResolvedEvent.parameters = new Array()

  proposalResolvedEvent.parameters.push(
    new ethereum.EventParam(
      "proposalId",
      ethereum.Value.fromUnsignedBigInt(proposalId)
    )
  )
  proposalResolvedEvent.parameters.push(
    new ethereum.EventParam(
      "finalAnswer",
      ethereum.Value.fromUnsignedBigInt(finalAnswer)
    )
  )

  return proposalResolvedEvent
}

export function createTreasuryUpdatedEvent(
  newTreasury: Address
): TreasuryUpdated {
  let treasuryUpdatedEvent = changetype<TreasuryUpdated>(newMockEvent())

  treasuryUpdatedEvent.parameters = new Array()

  treasuryUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "newTreasury",
      ethereum.Value.fromAddress(newTreasury)
    )
  )

  return treasuryUpdatedEvent
}
