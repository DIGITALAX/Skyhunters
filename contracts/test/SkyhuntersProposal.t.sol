// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersTestBase.sol";

contract SkyhuntersProposalTest is SkyhuntersTestBase {

    function test_CreateProposal() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 1 * 10 ** 18;
        uint256 proposerBalanceBefore = mona.balanceOf(proposer1);

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        SkyhuntersLibrary.Proposal memory prop = proposal.getProposal(marketId);

        assertEq(prop.proposer, proposer1);
        assertEq(prop.answer, 1);
        assertEq(prop.disputed, false);
        assertEq(mona.balanceOf(proposer1), proposerBalanceBefore - bondAmount);
        assertEq(proposal.getTotalBondsHeld(), bondAmount);
    }

    function test_CreateProposal_RevertsIfAlreadyExists() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.prank(proposer2);
        vm.expectRevert(SkyhuntersErrors.AlreadyExists.selector);
        proposal.createProposal(marketId, 1 * 10 ** 18, 0);
    }

    function test_CreateProposal_RevertsInvalidAnswer() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        vm.expectRevert(SkyhuntersErrors.InvalidResolution.selector);
        proposal.createProposal(marketId, 1 * 10 ** 18, 2);
    }

    function test_DisputeProposal() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 1 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        uint256 disputerBalanceBefore = mona.balanceOf(disputer1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        SkyhuntersLibrary.Proposal memory prop = proposal.getProposal(marketId);

        assertEq(prop.disputed, true);
        assertEq(prop.disputer, disputer1);
        assertEq(mona.balanceOf(disputer1), disputerBalanceBefore - bondAmount);
        assertEq(proposal.getTotalBondsHeld(), bondAmount * 2);
    }

    function test_DisputeProposal_RevertsIfWindowClosed() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);

        vm.prank(disputer1);
        vm.expectRevert(SkyhuntersErrors.DisputeWindowClosed.selector);
        proposal.disputeProposal(marketId);
    }

    function test_ResolveDispute_ProposerWins() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 2 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, false);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, false);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        uint256 proposerBalanceBefore = mona.balanceOf(proposer1);

        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
        assertEq(market.finalAnswer, 1);
        assertEq(mona.balanceOf(proposer1), proposerBalanceBefore + (bondAmount * 2));

        SkyhuntersLibrary.Reputation memory rep = proposal.getUserReputation(proposer1);
        assertEq(rep.successfulProposals, 1);

        SkyhuntersLibrary.Reputation memory disputerRep = proposal.getUserReputation(disputer1);
        assertEq(disputerRep.failedActions, 1);
    }

    function test_ResolveDispute_DisputerWins() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 2 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        uint256 disputerBalanceBefore = mona.balanceOf(disputer1);

        council.executeProposalDispute(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
        assertEq(market.finalAnswer, 0);
        assertEq(mona.balanceOf(disputer1), disputerBalanceBefore + (bondAmount * 2));

        SkyhuntersLibrary.Reputation memory rep = proposal.getUserReputation(disputer1);
        assertEq(rep.successfulDisputes, 1);

        SkyhuntersLibrary.Reputation memory proposerRep = proposal.getUserReputation(proposer1);
        assertEq(proposerRep.failedActions, 1);
    }

    function test_SettleUndisputed() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 1 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);

        uint256 proposerBalanceBefore = mona.balanceOf(proposer1);

        proposal.settleUndisputed(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
        assertEq(market.finalAnswer, 1);
        assertEq(mona.balanceOf(proposer1), proposerBalanceBefore + bondAmount);

        SkyhuntersLibrary.Reputation memory rep = proposal.getUserReputation(proposer1);
        assertEq(rep.successfulProposals, 1);
    }

    function test_SettleExpiredDispute() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 1 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        uint256 proposerBalanceBefore = mona.balanceOf(proposer1);
        uint256 disputerBalanceBefore = mona.balanceOf(disputer1);

        proposal.settleExpiredDispute(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
        assertEq(market.finalAnswer, 1);
        assertEq(mona.balanceOf(proposer1), proposerBalanceBefore + bondAmount);
        assertEq(mona.balanceOf(disputer1), disputerBalanceBefore + bondAmount);
    }

    function test_BondSlashing() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 bondAmount = 3 * 10 ** 18;

        vm.prank(proposer1);
        proposal.createProposal(marketId, bondAmount, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);

        uint256 totalBondsBeforeSlash = proposal.getTotalBondsHeld();
        assertEq(totalBondsBeforeSlash, bondAmount * 2);

        council.executeProposalDispute(marketId);

        uint256 totalBondsAfterSlash = proposal.getTotalBondsHeld();
        assertEq(totalBondsAfterSlash, 0);
    }

    function test_ReputationTracking() public {
        uint256 marketId1 = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 1 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId1);

        SkyhuntersLibrary.Reputation memory rep1 = proposal.getUserReputation(proposer1);
        assertEq(rep1.successfulProposals, 1);
        assertEq(rep1.failedActions, 0);

        uint256 marketId2 = _createBasicMarket(creator2);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId2, 1 * 10 ** 18, 0);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId2);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId2, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId2, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId2);

        SkyhuntersLibrary.Reputation memory rep2 = proposal.getUserReputation(proposer1);
        assertEq(rep2.successfulProposals, 1);
        assertEq(rep2.failedActions, 1);
        assertEq(rep2.slashMultiplier, 10);
    }

    function test_MultipleConsecutiveLosses_IncreasesSlash() public {
        uint256 marketId1 = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId1);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId1, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId1, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId1);

        SkyhuntersLibrary.Reputation memory rep1 = proposal.getUserReputation(proposer1);
        assertEq(rep1.slashMultiplier, 10);

        uint256 marketId2 = _createBasicMarket(creator2);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId2, 2 * 10 ** 18, 0);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId2);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId2, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId2, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId2);

        SkyhuntersLibrary.Reputation memory rep2 = proposal.getUserReputation(proposer1);
        assertEq(rep2.slashMultiplier, 20);
        assertEq(rep2.failedActions, 2);
    }

    function test_SuccessDoesNotResetSlashMultiplier() public {
        uint256 marketId1 = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId1, 1 * 10 ** 18, 1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId1);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId1, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId1, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId1);

        SkyhuntersLibrary.Reputation memory rep1 = proposal.getUserReputation(proposer1);
        assertEq(rep1.slashMultiplier, 10);
        assertEq(rep1.failedActions, 1);

        uint256 marketId2 = _createBasicMarket(creator2);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId2, 2 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId2);

        SkyhuntersLibrary.Reputation memory rep2 = proposal.getUserReputation(proposer1);
        assertEq(rep2.slashMultiplier, 10);
        assertEq(rep2.successfulProposals, 1);
        assertEq(rep2.failedActions, 1);
    }

    function test_ProposerReceivesRewardFromMarketFees() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId, 100 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        uint256 proposer1BalanceBefore = mona.balanceOf(proposer1);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        uint256 balanceAfterProposal = mona.balanceOf(proposer1);
        assertEq(balanceAfterProposal, proposer1BalanceBefore - 2 * 10 ** 18);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId);

        uint256 proposer1BalanceAfter = mona.balanceOf(proposer1);

        assertGt(proposer1BalanceAfter, proposer1BalanceBefore);
    }

    function test_DisputerWinsWithMarketFees() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.marketOrder(marketId, 100 * 10 ** 18, 0, 1);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 2 * 10 ** 18, 1);

        uint256 disputer1BalanceBefore = mona.balanceOf(disputer1);

        vm.prank(disputer1);
        proposal.disputeProposal(marketId);

        vm.prank(councilMember1);
        council.voteOnProposalDispute(marketId, true);

        vm.prank(councilMember2);
        council.voteOnProposalDispute(marketId, true);

        vm.warp(block.timestamp + COUNCIL_WINDOW + 1);
        council.executeProposalDispute(marketId);

        uint256 disputer1BalanceAfter = mona.balanceOf(disputer1);

        assertGt(disputer1BalanceAfter, disputer1BalanceBefore);
    }
}