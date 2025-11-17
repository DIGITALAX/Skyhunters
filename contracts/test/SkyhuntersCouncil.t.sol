// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersTestBase.sol";

contract SkyhuntersCouncilTest is SkyhuntersTestBase {

    function test_VoteOnProposalDispute() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        SkyhuntersLibrary.Vote memory vote = council.getProposalDisputeVote(
            marketId,
            councilMember1
        );

        assertEq(vote.voted, true);
        assertEq(vote.support, true);

        SkyhuntersLibrary.Proposal memory prop = proposal.getProposal(marketId);
        assertEq(prop.yesDisputeVotes, 1);
    }

    function test_VoteOnProposalDispute_RevertsIfAlreadyVoted() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember1);
        vm.expectRevert(SkyhuntersErrors.AlreadyExists.selector);
        council.voteOnProposalDispute(marketId, false);
    }

    function test_ExecuteProposalDispute() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
    }

    function test_ExecuteProposalDispute_RevertsIfQuorumNotMet() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        vm.expectRevert(SkyhuntersErrors.InvalidAmount.selector);
        council.executeProposalDispute(marketId);
    }

    function test_ClaimRewards_WithBonus() public {
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            100 * 10 ** 18,
            4000,
            6000,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId, 10 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Voter memory voter = council.getVoter(councilMember1);
        assertGt(voter.totalPendingRewards, 0);
        assertEq(voter.participationPoints, 1);
    }

    function test_ClaimRewards_WithPenalty() public {
        uint256 marketId1 = _createMarketWithLiquidity(
            creator1,
            100 * 10 ** 18,
            4000,
            6000,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId1, 10 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId1);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId1, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId1, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId1);

        uint256 marketId2 = _createBasicMarket(creator2);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer2);
        proposal.createProposal(marketId2, 2 * 10 ** 18, 0);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId2);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        proposal.settleExpiredDispute(marketId2);

        SkyhuntersLibrary.Voter memory voter1 = council.getVoter(councilMember1);
        assertEq(voter1.participationPoints, 1);

        SkyhuntersLibrary.Voter memory voter2 = council.getVoter(councilMember2);
        assertEq(voter2.participationPoints, 1);
    }

    function test_ProposeMarketBlacklist() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.prank(blacklister1);
        council.proposeMarketBlacklist(marketId, "ipfs://evidence");

        uint256 blacklistId = council.getBlacklistsCounter();
        SkyhuntersLibrary.Blacklist memory blacklist = council.getBlacklist(
            blacklistId
        );

        assertEq(blacklist.marketId, marketId);
        assertEq(blacklist.proposer, blacklister1);
        assertEq(blacklist.uri, "ipfs://evidence");
        assertEq(blacklist.executed, false);
    }

    function test_VoteOnMarketBlacklist() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.prank(blacklister1);
        council.proposeMarketBlacklist(marketId, "ipfs://evidence");

        uint256 blacklistId = council.getBlacklistsCounter();

        vm.prank(councilMember1);
        council.voteOnMarketBlacklist(blacklistId, true);

        SkyhuntersLibrary.Blacklist memory blacklist = council.getBlacklist(
            blacklistId
        );

        assertEq(blacklist.yesVotes, 1);

        vm.prank(councilMember2);
        council.voteOnMarketBlacklist(blacklistId, false);

        blacklist = council.getBlacklist(blacklistId);
        assertEq(blacklist.noVotes, 1);
    }

    function test_ExecuteMarketBlacklist() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.prank(blacklister1);
        council.proposeMarketBlacklist(marketId, "ipfs://evidence");

        uint256 blacklistId = council.getBlacklistsCounter();

        vm.prank(councilMember1);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.prank(councilMember2);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);

        council.executeMarketBlacklist(blacklistId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isBlacklisted, true);

        SkyhuntersLibrary.Blacklist memory blacklist = council.getBlacklist(
            blacklistId
        );
        assertEq(blacklist.executed, true);
    }

    function test_ProposePenaltyForgiveness() public {
        vm.prank(councilMember1);
        council.proposePenaltyForgiveness(proposer1);

        uint256 penaltyForgiveId = council.getPenaltyForgiveCounter();
        SkyhuntersLibrary.PenaltyForgive memory forgiveness = council
            .getPenaltyForgive(penaltyForgiveId);

        assertEq(forgiveness.targetUser, proposer1);
        assertEq(forgiveness.proposer, councilMember1);
        assertEq(forgiveness.executed, false);
    }

    function test_VoteOnPenaltyForgiveness() public {
        vm.prank(councilMember1);
        council.proposePenaltyForgiveness(proposer1);

        uint256 penaltyForgiveId = council.getPenaltyForgiveCounter();

        vm.prank(councilMember2);
        council.voteOnPenaltyForgiveness(penaltyForgiveId, true);

        SkyhuntersLibrary.PenaltyForgive memory forgiveness = council
            .getPenaltyForgive(penaltyForgiveId);

        assertEq(forgiveness.yesVotes, 1);
    }

    function test_ExecutePenaltyForgiveness() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Reputation memory repBefore = proposal.getUserReputation(
            proposer1
        );
        assertEq(repBefore.slashMultiplier, 10);

        vm.prank(councilMember1);
        council.proposePenaltyForgiveness(proposer1);

        uint256 penaltyForgiveId = council.getPenaltyForgiveCounter();

        vm.prank(councilMember2);
        council.voteOnPenaltyForgiveness(penaltyForgiveId, true);

        vm.prank(councilMember3);
        council.voteOnPenaltyForgiveness(penaltyForgiveId, true);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);

        council.executePenaltyForgiveness(penaltyForgiveId);

        SkyhuntersLibrary.Reputation memory repAfter = proposal.getUserReputation(
            proposer1
        );
        assertEq(repAfter.slashMultiplier, 0);
    }

    function test_ProcessExpiredDisputeParticipation() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        uint256 totalExpiredBefore = council.getTotalExpiredDisputes();

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        proposal.settleExpiredDispute(marketId);

        uint256 totalExpiredAfter = council.getTotalExpiredDisputes();
        assertEq(totalExpiredAfter, totalExpiredBefore + 1);
    }

    function test_CouncilRewardDistribution() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, false);

        vm.prank(councilMember3);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Voter memory voter1 = council.getVoter(councilMember1);
        SkyhuntersLibrary.Voter memory voter2 = council.getVoter(councilMember2);
        SkyhuntersLibrary.Voter memory voter3 = council.getVoter(councilMember3);

        uint256 expectedRewardPerVoter = voter1.totalPendingRewards;

        assertEq(voter1.totalPendingRewards, expectedRewardPerVoter);
        assertEq(voter2.totalPendingRewards, expectedRewardPerVoter);
        assertEq(voter3.totalPendingRewards, expectedRewardPerVoter);
    }

    function test_ClaimRewards_Success() public {
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            100 * 10 ** 18,
            4000,
            6000,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId, 10 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Voter memory voterBefore = council.getVoter(councilMember1);
        uint256 pendingRewards = voterBefore.totalPendingRewards;
        assertGt(pendingRewards, 0);

        uint256 balanceBefore = mona.balanceOf(councilMember1);

        vm.prank(councilMember1);
        council.claimAllRewards();

        uint256 balanceAfter = mona.balanceOf(councilMember1);
        assertGt(balanceAfter, balanceBefore);

        SkyhuntersLibrary.Voter memory voterAfter = council.getVoter(councilMember1);
        assertEq(voterAfter.totalPendingRewards, 0);
    }

    function test_ClaimRewards_WithBonusMultiplier() public {
        uint256 marketId1 = _createMarketWithLiquidity(
            creator1,
            100 * 10 ** 18,
            4000,
            6000,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId1, 10 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId1);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId1, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId1, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId1);

        vm.warp(block.timestamp + 365 days);

        uint256 balanceBefore = mona.balanceOf(councilMember1);

        vm.prank(councilMember1);
        council.claimAllRewards();

        uint256 balanceAfter = mona.balanceOf(councilMember1);

        SkyhuntersLibrary.Voter memory voter = council.getVoter(councilMember1);
        assertGt(balanceAfter, balanceBefore);
        assertEq(voter.totalPendingRewards, 0);
    }

    function test_ClaimRewards_WithPenaltyMultiplier() public {
        uint256 marketId1 = _createMarketWithLiquidity(
            creator1,
            100 * 10 ** 18,
            4000,
            6000,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId1, 10 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 2 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId1);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId1, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId1, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId1);

        uint256 marketId2 = _createBasicMarket(creator2);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer2);
        proposal.createProposal(marketId2, 2 * 10 ** 18, 0);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId2);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        proposal.settleExpiredDispute(marketId2);

        uint256 balanceBefore = mona.balanceOf(councilMember1);

        vm.prank(councilMember1);
        council.claimAllRewards();

        uint256 balanceAfter = mona.balanceOf(councilMember1);

        SkyhuntersLibrary.Voter memory voter = council.getVoter(councilMember1);
        assertGt(balanceAfter, balanceBefore);
        assertEq(voter.totalPendingRewards, 0);
    }
}