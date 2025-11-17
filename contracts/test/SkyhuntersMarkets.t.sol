// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersTestBase.sol";

contract SkyhuntersMarketsTest is SkyhuntersTestBase {

    function test_CreateMarket() public {
        vm.prank(creator1);
        markets.createMarket(
            "ipfs://market1",
            block.timestamp + 7 days,
            10000,
            100,
            9900,
            SkyhuntersLibrary.InitialLiquidity({
                initialLiquidity: 0,
                initialBuyPrice: 0,
                initialSellPrice: 0,
                initialAnswer: 0
            })
        );

        uint256 marketId = markets.getMarketCount();
        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);

        assertEq(market.creator, creator1);
        assertEq(market.uri, "ipfs://market1");
        assertEq(market.precision, 10000);
        assertEq(market.minPrice, 100);
        assertEq(market.maxPrice, 9900);
        assertEq(market.isFinalized, false);
    }

    function test_CreateMarketWithLiquidity() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 buyPrice = 4500;
        uint256 sellPrice = 5500;

        uint256 creatorBalanceBefore = mona.balanceOf(creator1);

        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            buyPrice,
            sellPrice,
            1
        );

        assertEq(mona.balanceOf(creator1), creatorBalanceBefore - liquidity);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            creator1,
            marketId
        );

        assertEq(balance.yesShares, liquidity / 2);
        assertEq(balance.noShares, liquidity / 2);
        assertEq(balance.orderIds.length, 2);
    }

    function test_PlaceLimitOrder_Buy() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 price = 5000;
        uint256 amount = 100 * 10 ** 18;
        uint256 cost = (amount * price) / 10000;

        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.placeLimitOrder(marketId, price, amount, 0, 1);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore - cost);

        uint256 orderId = markets.getOrderCount();
        SkyhuntersLibrary.Order memory order = markets.getOrder(orderId);

        assertEq(order.maker, trader1);
        assertEq(order.orderType, 0);
        assertEq(order.answer, 1);
        assertEq(order.price, price);
        assertEq(order.amount, amount);
    }

    function test_PlaceLimitOrder_Sell() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        SkyhuntersLibrary.UserBalance memory balanceBefore = markets.getUserBalance(
            trader1,
            marketId
        );

        uint256 price = 6000;
        uint256 amount = 50 * 10 ** 18;

        vm.prank(trader1);
        markets.placeLimitOrder(marketId, price, amount, 1, 1);

        SkyhuntersLibrary.UserBalance memory balanceAfter = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balanceAfter.yesShares, balanceBefore.yesShares - amount);
    }

    function test_MarketOrder_Buy() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        uint256 buyAmount = 100 * 10 ** 18;

        vm.prank(trader1);
        markets.marketOrder(marketId, buyAmount, 0, 1);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balance.yesShares, buyAmount);
    }

    function test_MarketOrder_Sell() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            0
        );

        uint256 buyAmount = 100 * 10 ** 18;

        vm.prank(trader1);
        markets.marketOrder(marketId, buyAmount, 0, 0);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balance.noShares, buyAmount);
    }

    function test_CancelOrder() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 price = 5000;
        uint256 amount = 100 * 10 ** 18;
        uint256 cost = (amount * price) / 10000;

        vm.prank(trader1);
        markets.placeLimitOrder(marketId, price, amount, 0, 1);

        uint256 orderId = markets.getOrderCount();
        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.cancelOrder(orderId);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + cost);

        SkyhuntersLibrary.Order memory order = markets.getOrder(orderId);
        assertEq(order.cancelled, true);
    }

    function test_SplitPosition() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore - splitAmount);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balance.yesShares, splitAmount);
        assertEq(balance.noShares, splitAmount);
    }

    function test_MergePositions() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        uint256 mergeAmount = 50 * 10 ** 18;
        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.mergePositions(marketId, mergeAmount);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + mergeAmount);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balance.yesShares, splitAmount - mergeAmount);
        assertEq(balance.noShares, splitAmount - mergeAmount);
    }

    function test_FinalizeMarket() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isFinalized, true);
        assertEq(market.finalAnswer, 1);
    }

    function test_RedeemWinnings() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId);

        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.redeemWinnings(marketId);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + splitAmount);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );
        assertEq(balance.yesShares, 0);
    }

    function test_RedeemWinnings_NoShares() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 0);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId);

        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.redeemWinnings(marketId);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + splitAmount);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );
        assertEq(balance.noShares, 0);
    }

    function test_BlacklistMarket() public {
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
    }

    function test_ProtocolFeeCollection() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        uint256 buyAmount = 100 * 10 ** 18;

        vm.prank(trader1);
        markets.marketOrder(marketId, buyAmount, 0, 1);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertGt(market.marketFees, 0);
        assertGt(markets.getTotalFeesCollected(), 0);
    }

    function test_ExpireMarket_WithoutProposal() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.warp(block.timestamp + 8 days + 1);

        markets.expireMarket(marketId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        assertEq(market.isExpired, true);
        assertEq(market.isFinalized, false);
    }

    function test_ExpireMarket_RefundsPairedShares() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        uint256 creatorBalanceBefore = mona.balanceOf(creator1);

        vm.warp(block.timestamp + 8 days + 1);
        markets.expireMarket(marketId);

        vm.prank(creator1);
        markets.redeemFailedMarket(marketId);

        uint256 creatorBalanceAfter = mona.balanceOf(creator1);

        assertEq(creatorBalanceAfter, creatorBalanceBefore + liquidity);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            creator1,
            marketId
        );
        assertEq(balance.yesShares, 0);
        assertEq(balance.noShares, 0);
    }

    function test_ExpireMarket_RevertsIfNotExpired() public {
        uint256 marketId = _createBasicMarket(creator1);

        vm.expectRevert(SkyhuntersErrors.MarketNotExpired.selector);
        markets.expireMarket(marketId);
    }

    function test_ExpireMarket_RevertsIfFinalized() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 7 days + 12 hours);

        vm.prank(proposer1);
        proposal.createProposal(marketId, 1 * 10 ** 18, 1);

        vm.warp(block.timestamp + DISPUTE_WINDOW + 1);
        proposal.settleUndisputed(marketId);

        vm.expectRevert(SkyhuntersErrors.MarketFinalized.selector);
        markets.expireMarket(marketId);
    }

    function test_ExpireMarket_RevertsIfAlreadyExpired() public {
        uint256 marketId = _createBasicMarket(creator1);
        vm.warp(block.timestamp + 8 days + 1);

        markets.expireMarket(marketId);

        vm.expectRevert(SkyhuntersErrors.AlreadyExists.selector);
        markets.expireMarket(marketId);
    }

    function test_MergePositions_AfterBlacklist() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        vm.prank(blacklister1);
        council.proposeMarketBlacklist(marketId, "ipfs://evidence");

        uint256 blacklistId = council.getBlacklistsCounter();

        vm.prank(councilMember1);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.prank(councilMember2);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);
        council.executeMarketBlacklist(blacklistId);

        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.mergePositions(marketId, splitAmount);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + splitAmount);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );
        assertEq(balance.yesShares, 0);
        assertEq(balance.noShares, 0);
    }

    function test_BlacklistMarket_RefundsUnfilledOrders() public {
        uint256 marketId = _createBasicMarket(creator1);

        uint256 splitAmount = 100 * 10 ** 18;
        vm.prank(trader1);
        markets.splitPosition(marketId, splitAmount);

        uint256 price = 6000;
        uint256 amount = 50 * 10 ** 18;

        vm.prank(trader1);
        markets.placeLimitOrder(marketId, price, amount, 1, 1);

        uint256 orderId = markets.getOrderCount();

        vm.prank(blacklister1);
        council.proposeMarketBlacklist(marketId, "ipfs://evidence");

        uint256 blacklistId = council.getBlacklistsCounter();

        vm.prank(councilMember1);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.prank(councilMember2);
        council.voteOnMarketBlacklist(blacklistId, true);

        vm.warp(block.timestamp + VOTING_PERIOD + 1);
        council.executeMarketBlacklist(blacklistId);

        SkyhuntersLibrary.Order memory order = markets.getOrder(orderId);
        assertEq(order.cancelled, true);
    }

    function test_PartialOrderFill() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        uint256 buyAmount = 100 * 10 ** 18;

        vm.prank(trader1);
        markets.marketOrder(marketId, buyAmount, 0, 1);

        uint256 orderId = 1;
        SkyhuntersLibrary.Order memory order = markets.getOrder(orderId);

        assertEq(order.filled, buyAmount);
        assertEq(order.amount - order.filled, (liquidity / 2) - buyAmount);
    }

    function test_MultipleOrdersMatching() public {
        uint256 liquidity = 1000 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        uint256 buyAmount = liquidity / 2;

        vm.prank(trader1);
        markets.marketOrder(marketId, buyAmount, 0, 1);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );

        assertEq(balance.yesShares, buyAmount);

        uint256 orderId1 = 1;
        SkyhuntersLibrary.Order memory order1 = markets.getOrder(orderId1);
        assertEq(order1.filled, order1.amount);
    }

    function test_MergePositionsAfterEndTime() public {
        uint256 liquidity = 100 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.splitPosition(marketId, 10 * 10 ** 18);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        vm.warp(market.endTime + 1);

        uint256 trader1BalanceBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.mergePositions(marketId, 10 * 10 ** 18);

        assertEq(mona.balanceOf(trader1), trader1BalanceBefore + 10 * 10 ** 18);

        SkyhuntersLibrary.UserBalance memory balance = markets.getUserBalance(
            trader1,
            marketId
        );
        assertEq(balance.yesShares, 0);
        assertEq(balance.noShares, 0);
    }

    function test_RedeemFailedMarketBlacklisted() public {
        uint256 liquidity = 100 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.splitPosition(marketId, 10 * 10 ** 18);

        vm.prank(trader1);
        markets.marketOrder(marketId, 3 * 10 ** 18, 0, 1);

        SkyhuntersLibrary.UserBalance memory balanceBefore = markets
            .getUserBalance(trader1, marketId);

        assertEq(balanceBefore.yesShares, 13 * 10 ** 18);
        assertEq(balanceBefore.noShares, 10 * 10 ** 18);

        vm.prank(address(council));
        markets.blacklistMarket(marketId);

        SkyhuntersLibrary.UserBalance memory balanceAfterBlacklist = markets
            .getUserBalance(trader1, marketId);

        uint256 trader1MonaBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.redeemFailedMarket(marketId);

        uint256 pairedShares = balanceAfterBlacklist.yesShares < balanceAfterBlacklist.noShares
            ? balanceAfterBlacklist.yesShares
            : balanceAfterBlacklist.noShares;
        uint256 feesPaid = balanceAfterBlacklist.feesPaid;
        uint256 expectedRefund = pairedShares + feesPaid;

        assertEq(
            mona.balanceOf(trader1),
            trader1MonaBefore + expectedRefund
        );

        SkyhuntersLibrary.UserBalance memory balanceAfter = markets
            .getUserBalance(trader1, marketId);
        assertEq(balanceAfter.yesShares, 0);
        assertEq(balanceAfter.noShares, 0);
        assertEq(balanceAfter.feesPaid, 0);
    }

    function test_RedeemFailedMarketExpired() public {
        uint256 liquidity = 100 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.splitPosition(marketId, 20 * 10 ** 18);

        vm.prank(trader1);
        markets.marketOrder(marketId, 5 * 10 ** 18, 0, 1);

        SkyhuntersLibrary.UserBalance memory balanceBefore = markets
            .getUserBalance(trader1, marketId);

        assertEq(balanceBefore.yesShares, 25 * 10 ** 18);
        assertEq(balanceBefore.noShares, 20 * 10 ** 18);

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        vm.warp(market.proposalWindowEnds + 1);

        vm.prank(trader2);
        markets.expireMarket(marketId);

        SkyhuntersLibrary.UserBalance memory balanceAfterExpire = markets
            .getUserBalance(trader1, marketId);

        uint256 trader1MonaBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.redeemFailedMarket(marketId);

        uint256 pairedShares = balanceAfterExpire.yesShares < balanceAfterExpire.noShares
            ? balanceAfterExpire.yesShares
            : balanceAfterExpire.noShares;
        uint256 feesPaid = balanceAfterExpire.feesPaid;
        uint256 expectedRefund = pairedShares + feesPaid;

        assertEq(
            mona.balanceOf(trader1),
            trader1MonaBefore + expectedRefund
        );

        SkyhuntersLibrary.UserBalance memory balanceAfter = markets
            .getUserBalance(trader1, marketId);
        assertEq(balanceAfter.yesShares, 0);
        assertEq(balanceAfter.noShares, 0);
        assertEq(balanceAfter.feesPaid, 0);
    }

    function test_RedeemFailedMarketRevertsIfNotFailed() public {
        uint256 liquidity = 100 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.splitPosition(marketId, 10 * 10 ** 18);

        vm.prank(trader1);
        vm.expectRevert(SkyhuntersErrors.MarketNotExpired.selector);
        markets.redeemFailedMarket(marketId);
    }

    function test_RedeemFailedMarketWithUnevenShares() public {
        uint256 liquidity = 100 * 10 ** 18;
        uint256 marketId = _createMarketWithLiquidity(
            creator1,
            liquidity,
            4500,
            5500,
            1
        );

        vm.prank(trader1);
        markets.splitPosition(marketId, 10 * 10 ** 18);

        vm.prank(trader1);
        markets.marketOrder(marketId, 7 * 10 ** 18, 0, 1);

        SkyhuntersLibrary.UserBalance memory balanceBefore = markets
            .getUserBalance(trader1, marketId);

        assertEq(balanceBefore.yesShares, 17 * 10 ** 18);
        assertEq(balanceBefore.noShares, 10 * 10 ** 18);

        vm.prank(address(council));
        markets.blacklistMarket(marketId);

        SkyhuntersLibrary.UserBalance memory balanceAfterBlacklist = markets
            .getUserBalance(trader1, marketId);

        uint256 trader1MonaBefore = mona.balanceOf(trader1);

        vm.prank(trader1);
        markets.redeemFailedMarket(marketId);

        uint256 pairedShares = balanceAfterBlacklist.yesShares < balanceAfterBlacklist.noShares
            ? balanceAfterBlacklist.yesShares
            : balanceAfterBlacklist.noShares;
        uint256 feesPaid = balanceAfterBlacklist.feesPaid;
        uint256 expectedRefund = pairedShares + feesPaid;

        assertEq(
            mona.balanceOf(trader1),
            trader1MonaBefore + expectedRefund
        );

        SkyhuntersLibrary.UserBalance memory balanceAfter = markets
            .getUserBalance(trader1, marketId);
        assertEq(balanceAfter.yesShares, 0);
        assertEq(balanceAfter.noShares, 0);
        assertEq(balanceAfter.feesPaid, 0);
    }
}