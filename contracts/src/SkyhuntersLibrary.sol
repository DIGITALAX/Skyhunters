// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

library SkyhuntersLibrary {
    enum Role {
        CREATOR,
        PROPOSER,
        BLACKLISTER,
        COUNCIL
    }

    struct TokenRequirement {
        uint256 minAmount;
        address tokenAddress;
        bool isNFT;
    }

    struct Order {
        uint256 marketId;
        uint256 price;
        uint256 amount;
        uint256 filled;
        address maker;
        uint8 orderType;
        uint8 answer;
        bool cancelled;
    }

    struct Market {
        uint256 endTime;
        uint256 totalVolume;
        uint256 marketFees;
        uint256 precision;
        uint256 minPrice;
        uint256 maxPrice;
        address creator;
        uint8 finalAnswer;
        bool isFinalized;
        bool isBlacklisted;
        string uri;
        uint256[] buyOrderIds;
        uint256[] sellOrderIds;
    }

    struct UserBalance {
        uint256 yesShares;
        uint256 noShares;
        uint256[] orderIds;
    }

    struct InitialLiquidity {
        uint256 initialLiquidity;
        uint256 initialBuyPrice;
        uint256 initialSellPrice;
        uint8 initialAnswer;
    }

    struct Bond {
        uint256 monaAmount;
        bool isSlashed;
    }

    struct Proposal {
        uint256 proposerBondId;
        uint256 disputeWindowEnds;
        uint256 councilWindowEnds;
        uint256 disputerBondId;
        uint256 yesDisputeVotes;
        uint256 noDisputeVotes;
        address proposer;
        address disputer;
        uint8 answer;
        bool disputed;
        bool disputePassed;
        address[] voters;
    }

    struct Vote {
        bool voted;
        bool support;
    }

    struct PenaltyForgive {
        uint256 deadline;
        uint256 yesVotes;
        uint256 noVotes;
        address targetUser;
        address proposer;
        bool executed;
    }

    struct Blacklist {
        uint256 marketId;
        uint256 deadline;
        uint256 yesVotes;
        uint256 noVotes;
        address proposer;
        bool executed;
        string uri;
    }

    struct Voter {
        uint256 totalPendingRewards;
        uint256 participationPoints;
        uint256 firstActivityBlock;
        uint256 eligibleDisputeCount;
    }

    struct Reputation {
        uint256 successfulProposals;
        uint256 successfulDisputes;
        uint256 failedActions;
        uint256 firstActivityBlock;
        uint256 slashMultiplier;
    }

    struct Dispute {
        uint256 timestamp;
        uint256 proposalId;
        bool participated;
    }
}
