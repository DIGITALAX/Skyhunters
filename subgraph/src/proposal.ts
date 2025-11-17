import { Address, BigInt, ByteArray, Bytes } from "@graphprotocol/graph-ts";
import {
  ProposalCreated as ProposalCreatedEvent,
  ProposalDisputed as ProposalDisputedEvent,
  ProposalResolved as ProposalResolvedEvent,
  Proposal as ProposalContract,
} from "../generated/Proposal/Proposal";
import { Market, Proposal, Bond, User } from "../generated/schema";
import { Markets } from "../generated/Markets/Markets";

export function handleProposalCreated(event: ProposalCreatedEvent): void {
  let entity = new Proposal(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );

  entity.proposalId = event.params.proposalId;
  entity.proposer = event.params.proposer;
  entity.answer = BigInt.fromI32(event.params.answer);
  entity.proposalBlockNumber = event.block.number;
  entity.proposalBlockTimestamp = event.block.timestamp;
  entity.proposalTransactionHash = event.transaction.hash;
  entity.yesDisputeVotes = BigInt.fromI32(0);
  entity.noDisputeVotes = BigInt.fromI32(0);
  let contract = ProposalContract.bind(event.address);
  let data = contract.getProposal(event.params.proposalId);

  entity.disputeWindowEnds = data.disputeWindowEnds;
  entity.disputed = false;
  entity.proposerBond = Bytes.fromByteArray(
    ByteArray.fromBigInt(data.proposerBondId)
  );

  let bondData = contract.getBond(data.proposerBondId);
  let bond = new Bond(
    Bytes.fromByteArray(ByteArray.fromBigInt(data.proposerBondId))
  );
  bond.monaAmount = bondData.monaAmount;
  bond.isSlashed = false;
  bond.save();
  entity.market =  Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId));
  entity.save();

  let market = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );

  if (market) {
    market.proposal = entity.id;
    market.save();
  }

  let user = User.load(event.params.proposer);

  if (!user) {
    user = new User(event.params.proposer);
  }

  let proposals = user.proposals;
  if (!proposals) {
    proposals = [];
  }
  proposals.push(entity.id);
  user.proposals = proposals;
  user.save();
}

export function handleProposalDisputed(event: ProposalDisputedEvent): void {
  let entity = Proposal.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );

  if (entity) {
    let contract = ProposalContract.bind(event.address);
    let data = contract.getProposal(event.params.proposalId);
    entity.councilWindowEnds = data.councilWindowEnds;
    entity.disputer = event.params.disputer;
    entity.disputed = true;
    entity.disputerBond = Bytes.fromByteArray(
      ByteArray.fromBigInt(data.disputerBondId)
    );

    let bondData = contract.getBond(data.disputerBondId);
    let bond = new Bond(
      Bytes.fromByteArray(ByteArray.fromBigInt(data.disputerBondId))
    );
    bond.monaAmount = bondData.monaAmount;
    bond.isSlashed = false;
    bond.save();

    entity.disputeBlockNumber = event.block.number;
    entity.disputeBlockTimestamp = event.block.timestamp;
    entity.disputeTransactionHash = event.transaction.hash;

    entity.save();

    let user = User.load(event.params.disputer);

    if (!user) {
      user = new User(event.params.disputer);
    }

    let disputes = user.disputes;
    if (!disputes) {
      disputes = [];
    }
    if (!disputes.includes(entity.id)) {
      disputes.push(entity.id);
    }

    user.disputes = disputes;
    user.save();
  }
}

export function handleProposalResolved(event: ProposalResolvedEvent): void {
  let entity = Proposal.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );
  let contract = ProposalContract.bind(event.address);

  if (entity) {
    if (event.transaction.from != contract.council()) {
      if (entity.disputed) {
        entity.expired = true;
        entity.disputePassed = false;

        entity.proposerReward = BigInt.fromI32(0);
      } else {
        let proposer = User.load(entity.proposer);
        if (proposer) {
          let data = contract.getUserReputation(Address.fromBytes(entity.proposer));

          proposer.successfulProposals = data.successfulProposals;
          proposer.save();
        }
      }
      entity.proposerReward = event.params.reward;
      entity.disputerReward = BigInt.fromI32(0);
    } else {
      if (BigInt.fromI32(event.params.finalAnswer) == entity.answer as BigInt) {
        entity.disputePassed = false;
        entity.proposerReward = event.params.reward;
        entity.disputerReward = BigInt.fromI32(0);

        let proposer = User.load(entity.proposer);
        if (proposer) {
          let data = contract.getUserReputation(Address.fromBytes(entity.proposer));
          proposer.successfulProposals = data.successfulProposals;

          proposer.save();
        }

        let disputer = User.load(entity.disputer as Bytes);
        if (disputer) {
          let data = contract.getUserReputation(Address.fromBytes(entity.disputer as Bytes));
          disputer.failedActions = data.failedActions;
          disputer.slashMultiplier = data.slashMultiplier;

          disputer.save();
        }
      } else {
        entity.disputePassed = true;
        entity.disputerReward = event.params.reward;
        entity.proposerReward = BigInt.fromI32(0);

        let disputer = User.load(entity.disputer as Bytes);
        if (disputer) {
          let data = contract.getUserReputation(Address.fromBytes(entity.disputer as Bytes));
          disputer.successfulDisputes = data.successfulDisputes;
          disputer.save();
        }

        let proposer = User.load(entity.proposer);
        if (proposer) {
          let data = contract.getUserReputation(Address.fromBytes(entity.proposer));
          proposer.failedActions = data.failedActions;
          proposer.slashMultiplier = data.slashMultiplier;
          proposer.save();
        }
      }
    }
    entity.finalAnswer = BigInt.fromI32(event.params.finalAnswer);
    entity.save();
  }

  let market = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.proposalId))
  );

  if (market) {
    let marketContract = Markets.bind(contract.markets());
    let data = marketContract.getMarket(event.params.proposalId);
    market.totalVolume = data.totalVolume;
    market.finalAnswer = BigInt.fromI32(event.params.finalAnswer);
    market.isFinalized = true;
    market.save();
  }
}
