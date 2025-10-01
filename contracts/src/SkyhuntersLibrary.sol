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
        bool isNFT;
        bool isActive;
    }

    struct ResolutionSpec {
        string source;
        string roundingMethod;
        string failoverSource;

    }

    struct Order {
        address maker;
        uint256 marketId;
        uint8 orderType;
        uint8 answer;
        uint256 price;
        uint256 amount;
        uint256 filled;
        bool cancelled;
    }

    struct Market {
        address creator;
        string question;
        ResolutionSpec resolutionSpec;
        uint256 endTime;
        uint256 fee;
        bool isFinalized;
        bool isBlacklisted;
        uint256 finalAnswer;
        uint256 totalVolume;
        uint256 marketFees;
        uint256[] buyOrderIds;
        uint256[] sellOrderIds;
    }

    struct UserBalance {
        uint256 yesShares;
        uint256 noShares;
        uint256[] orderIds;
    }

    struct Bond {
        uint256 monaAmount;
        address[] nftAddresses;
        uint256[] nftTokenIds;
        bool isSlashed;
    }

    struct Proposal {
        address proposer;
        uint8 answer;
        uint256 proposerBondId;
        uint256 livenessEnds;
        bool disputed;
        address disputer;
        uint256 disputerBondId;
    }

    struct Decision {
        uint256 requestId;
        uint256 proposedAnswer;
        address[] voters;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 deadline;
        bool executed;
        bool passed;
    }

    struct PenaltyForgiveness {
        address targetUser;
        address proposer;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 deadline;
        bool executed;
    }

    struct BlacklistVote {
        uint256 marketId;
        address proposer;
        string reason;
        uint256 yesVotes;
        uint256 noVotes;
        uint256 deadline;
        bool executed;
    }

    struct Voter {
        uint256[] disputeIds;
        uint256[] missedDisputeIds;
        uint256 totalPendingRewards;
        uint256 participationPoints;
    }
}
