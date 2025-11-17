// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "./SkyhuntersProposal.sol";
import "./SkyhuntersMarkets.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract SkyhuntersCouncil {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersProposal public proposal;
    SkyhuntersMarkets public markets;
    address public protocol;
    uint256 private _votingPeriod;
    uint256 private _quorumThreshold;
    uint256 private _totalExpiredDisputes;
    uint256 private _totalResolvedDisputes;
    uint256 private _minCouncilSize;
    uint256 private _blacklistsCounter;
    uint256 private _penaltyForgiveCounter;
    uint256 private _penaltyPool;

    mapping(address => SkyhuntersLibrary.Voter) private _voters;
    mapping(uint256 => SkyhuntersLibrary.Blacklist) private _blacklists;
    mapping(uint256 => SkyhuntersLibrary.PenaltyForgive)
        private _penaltyForgives;
    mapping(address => mapping(uint256 => SkyhuntersLibrary.Vote))
        private _blacklistVotes;
    mapping(address => mapping(uint256 => SkyhuntersLibrary.Vote))
        private _proposalDisputeVotes;
    mapping(address => mapping(uint256 => SkyhuntersLibrary.Vote))
        private _penaltyForgiveVotes;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyCouncilMember() {
        if (
            !accessControl.hasRole(SkyhuntersLibrary.Role.COUNCIL, msg.sender)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyBlacklister() {
        if (
            !accessControl.hasRole(
                SkyhuntersLibrary.Role.BLACKLISTER,
                msg.sender
            )
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event ProposalDisputeVoteCast(uint256 indexed proposalId);
    event ProposalDisputeExecuted(uint256 indexed proposalId);
    event RewardsClaimed(
        address claimer,
        uint256 finalRewards,
        uint256 penalty
    );
    event ParametersUpdated(
        uint256 votingPeriod,
        uint256 quorum,
        uint256 minSize
    );
    event ExpiredProposalDisputeProcessed(uint256 indexed proposalId);
    event BlacklistProposed(uint256 indexed blacklistId);
    event BlacklistVoteCast(uint256 indexed blacklistId);
    event BlacklistExecuted(uint256 indexed blacklistId);
    event PenaltyForgiveProposed(uint256 indexed penaltyForgiveId);
    event PenaltyForgiveVoteCast(uint256 indexed penaltyForgiveId);
    event PenaltyForgiveExecuted(uint256 indexed penaltyForgiveId);

    constructor(
        address _accessControl,
        address _proposal,
        address _protocol,
        uint256 votingPeriod,
        uint256 quorumThreshold
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        proposal = SkyhuntersProposal(_proposal);
        _votingPeriod = votingPeriod;
        _quorumThreshold = quorumThreshold;
        _minCouncilSize = 3;
        _penaltyForgiveCounter = 0;
        _totalExpiredDisputes = 0;
        _totalResolvedDisputes = 0;
        _blacklistsCounter = 0;
        protocol = _protocol;
    }

    function voteOnProposalDispute(
        uint256 proposalId,
        bool support
    ) external onlyCouncilMember {
        SkyhuntersLibrary.Proposal memory proposalData = proposal.getProposal(
            proposalId
        );

        if (block.timestamp > proposalData.councilWindowEnds)
            revert SkyhuntersErrors.CouncilWindowClosed();
        if (_proposalDisputeVotes[msg.sender][proposalId].voted)
            revert SkyhuntersErrors.AlreadyExists();

        if (_voters[msg.sender].firstActivityBlock == 0) {
            _voters[msg.sender].firstActivityBlock = block.timestamp;
            _voters[msg.sender].eligibleDisputeCount =
                _totalResolvedDisputes +
                _totalExpiredDisputes;
        }

        _proposalDisputeVotes[msg.sender][proposalId].voted = true;
        _proposalDisputeVotes[msg.sender][proposalId].support = support;

        proposal.updateVoteCount(proposalId, msg.sender, support);

        emit ProposalDisputeVoteCast(proposalId);
    }

    function executeProposalDispute(uint256 proposalId) external {
        SkyhuntersLibrary.Proposal memory proposalData = proposal.getProposal(
            proposalId
        );
        SkyhuntersLibrary.Market memory marketData = markets.getMarket(
            proposalId
        );
        if (block.timestamp < proposalData.councilWindowEnds)
            revert SkyhuntersErrors.CouncilWindowClosed();

        if (marketData.isFinalized) revert SkyhuntersErrors.MarketFinalized();

        uint256 totalVotes = proposalData.yesDisputeVotes +
            proposalData.noDisputeVotes;

        if (totalVotes < _quorumThreshold)
            revert SkyhuntersErrors.InvalidAmount();

        _calculateDisputeRewards(proposalId);

        _totalResolvedDisputes++;

        for (uint256 i = 0; i < proposalData.voters.length; i++) {
            _voters[proposalData.voters[i]].participationPoints++;
        }

        proposal.resolveDispute(proposalId);

        emit ProposalDisputeExecuted(proposalId);
    }

    function setParameters(
        uint256 votingPeriod,
        uint256 quorumThreshold,
        uint256 minSize
    ) external onlyAdmin {
        if (votingPeriod == 0 || quorumThreshold == 0) {
            revert SkyhuntersErrors.InvalidAmount();
        }

        _votingPeriod = votingPeriod;
        _quorumThreshold = quorumThreshold;
        _minCouncilSize = minSize;

        emit ParametersUpdated(votingPeriod, quorumThreshold, minSize);
    }

    function proposeMarketBlacklist(
        uint256 marketId,
        string calldata uri
    ) external onlyBlacklister {
        _blacklistsCounter++;

        _blacklists[_blacklistsCounter] = SkyhuntersLibrary.Blacklist({
            marketId: marketId,
            proposer: msg.sender,
            uri: uri,
            yesVotes: 0,
            noVotes: 0,
            deadline: block.timestamp + _votingPeriod,
            executed: false
        });

        emit BlacklistProposed(_blacklistsCounter);
    }

    function voteOnMarketBlacklist(
        uint256 blacklistId,
        bool support
    ) external onlyCouncilMember {
        SkyhuntersLibrary.Blacklist storage blackList = _blacklists[
            blacklistId
        ];

        if (blackList.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (block.timestamp > blackList.deadline)
            revert SkyhuntersErrors.ProposalExpired();
        if (blackList.executed) revert SkyhuntersErrors.MarketFinalized();
        if (_blacklistVotes[msg.sender][blacklistId].voted)
            revert SkyhuntersErrors.AlreadyExists();

        _blacklistVotes[msg.sender][blacklistId].voted = true;
        _blacklistVotes[msg.sender][blacklistId].support = support;

        if (support) {
            blackList.yesVotes++;
        } else {
            blackList.noVotes++;
        }

        emit BlacklistVoteCast(blacklistId);
    }

    function executeMarketBlacklist(uint256 blacklistId) external {
        SkyhuntersLibrary.Blacklist storage blackList = _blacklists[
            blacklistId
        ];

        if (blackList.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (block.timestamp <= blackList.deadline)
            revert SkyhuntersErrors.ProposalNotReady();
        if (blackList.executed) revert SkyhuntersErrors.MarketFinalized();

        uint256 totalVotes = blackList.yesVotes + blackList.noVotes;
        if (totalVotes < _quorumThreshold)
            revert SkyhuntersErrors.InvalidAmount();

        blackList.executed = true;
        bool passed = blackList.yesVotes > blackList.noVotes;

        if (passed) {
            markets.blacklistMarket(blackList.marketId);
        }

        emit BlacklistExecuted(blacklistId);
    }

    function proposePenaltyForgiveness(
        address targetUser
    ) external onlyCouncilMember {
        _penaltyForgiveCounter++;

        SkyhuntersLibrary.PenaltyForgive storage forgiveness = _penaltyForgives[
            _penaltyForgiveCounter
        ];
        forgiveness.targetUser = targetUser;
        forgiveness.proposer = msg.sender;
        forgiveness.deadline = block.timestamp + _votingPeriod;
        forgiveness.executed = false;

        emit PenaltyForgiveProposed(_penaltyForgiveCounter);
    }

    function voteOnPenaltyForgiveness(
        uint256 penaltyForgiveId,
        bool support
    ) external onlyCouncilMember {
        SkyhuntersLibrary.PenaltyForgive storage forgiveness = _penaltyForgives[
            penaltyForgiveId
        ];

        if (forgiveness.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (_penaltyForgiveVotes[msg.sender][penaltyForgiveId].voted)
            revert SkyhuntersErrors.AlreadyExists();
        if (block.timestamp > forgiveness.deadline)
            revert SkyhuntersErrors.DisputeWindowClosed();
        if (forgiveness.executed) revert SkyhuntersErrors.MarketFinalized();

        _penaltyForgiveVotes[msg.sender][penaltyForgiveId].voted = true;
        _penaltyForgiveVotes[msg.sender][penaltyForgiveId].support = support;

        if (support) {
            forgiveness.yesVotes++;
        } else {
            forgiveness.noVotes++;
        }

        emit PenaltyForgiveVoteCast(penaltyForgiveId);
    }

    function executePenaltyForgiveness(uint256 penaltyForgiveId) external {
        SkyhuntersLibrary.PenaltyForgive storage forgiveness = _penaltyForgives[
            penaltyForgiveId
        ];

        if (forgiveness.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (block.timestamp <= forgiveness.deadline)
            revert SkyhuntersErrors.ProposalNotReady();
        if (forgiveness.executed) revert SkyhuntersErrors.MarketFinalized();

        uint256 totalVotes = forgiveness.yesVotes + forgiveness.noVotes;
        if (totalVotes < _quorumThreshold)
            revert SkyhuntersErrors.InvalidAmount();

        forgiveness.executed = true;

        if (forgiveness.yesVotes > forgiveness.noVotes) {
            proposal.resetSlashPenalty(forgiveness.targetUser);
        }

        emit PenaltyForgiveExecuted(penaltyForgiveId);
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function setProtocol(address _protocol) public onlyAdmin {
        protocol = _protocol;
    }

    function setProposal(address _proposal) public onlyAdmin {
        proposal = SkyhuntersProposal(_proposal);
    }

    function setMarkets(address _markets) public onlyAdmin {
        markets = SkyhuntersMarkets(_markets);
    }

    function _calculateDisputeRewards(uint256 proposalId) internal {
        SkyhuntersLibrary.Market memory market = markets.getMarket(proposalId);
        SkyhuntersLibrary.Proposal memory proposalData = proposal.getProposal(
            proposalId
        );
        if (proposalData.voters.length == 0) return;
        if (market.marketFees == 0) return;

        uint256 totalReward = markets.withdrawReward(
            proposalId,
            address(this),
            2000
        );
        if (totalReward == 0) return;

        uint256 baseReward = totalReward / proposalData.voters.length;
        uint256 remainder = totalReward % proposalData.voters.length;

        for (uint256 i = 0; i < proposalData.voters.length; i++) {
            uint256 rewardPerVoter = baseReward;
            if (remainder > 0) {
                rewardPerVoter += 1;
                remainder--;
            }
            _voters[proposalData.voters[i]]
                .totalPendingRewards += rewardPerVoter;
        }
    }

    function processExpiredDisputeParticipation(uint256 proposalId) external {
        if (msg.sender != address(proposal)) {
            revert SkyhuntersErrors.Unauthorized();
        }

        SkyhuntersLibrary.Proposal memory proposalData = proposal.getProposal(
            proposalId
        );

        if (proposalData.councilWindowEnds == 0)
            revert SkyhuntersErrors.NoProposal();

        _totalExpiredDisputes++;

        for (uint256 i = 0; i < proposalData.voters.length; i++) {
            address voter = proposalData.voters[i];
            _voters[voter].participationPoints++;
        }

        emit ExpiredProposalDisputeProcessed(proposalId);
    }

    function claimAllRewards() external onlyCouncilMember {
        SkyhuntersLibrary.Voter storage voter = _voters[msg.sender];
        uint256 totalRewards = voter.totalPendingRewards;

        if (totalRewards == 0) revert SkyhuntersErrors.InsufficientBalance();

        uint256 finalRewards = totalRewards;
        uint256 penalty = 0;

        uint256 totalDisputes = _totalResolvedDisputes + _totalExpiredDisputes;
        if (totalDisputes > 0) {
            uint256 disputesSinceJoining = totalDisputes -
                voter.eligibleDisputeCount;

            uint256 participationRatio = disputesSinceJoining > 0
                ? (voter.participationPoints * 10000) / disputesSinceJoining
                : 10000;

            if (participationRatio >= 4000) {
                finalRewards = totalRewards;
            } else if (participationRatio >= 2000) {
                finalRewards = (totalRewards * 9000) / 10000;
            } else {
                finalRewards = (totalRewards * 8000) / 10000;
            }
            penalty = totalRewards - finalRewards;
        }

        uint256 actualPaid = 0;
        if (finalRewards > 0) {
            uint256 councilBalance = IERC20(accessControl.mona()).balanceOf(
                address(this)
            );
            if (finalRewards > councilBalance)
                revert SkyhuntersErrors.InsufficientBalance();
            IERC20(accessControl.mona()).transfer(msg.sender, finalRewards);
            actualPaid = finalRewards;
        }

        if (penalty > 0) {
            _penaltyPool += penalty;
        }
        voter.totalPendingRewards = 0;

        emit RewardsClaimed(msg.sender, actualPaid, penalty);
    }

    function withdrawPenaltyPool(uint256 amount) external onlyAdmin {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (amount > _penaltyPool)
            revert SkyhuntersErrors.InsufficientBalance();

        _penaltyPool -= amount;
        IERC20(accessControl.mona()).transfer(protocol, amount);
    }

    function getVoter(
        address voter
    ) external view returns (SkyhuntersLibrary.Voter memory) {
        return _voters[voter];
    }

    function getTotalExpiredDisputes() external view returns (uint256) {
        return _totalExpiredDisputes;
    }

    function getTotalResolvedDisputes() external view returns (uint256) {
        return _totalResolvedDisputes;
    }

    function getPenaltyPool() external view returns (uint256) {
        return _penaltyPool;
    }

    function getVotingPeriod() external view returns (uint256) {
        return _votingPeriod;
    }

    function getMinCouncilSize() external view returns (uint256) {
        return _minCouncilSize;
    }

    function getQuorumThreshold() external view returns (uint256) {
        return _quorumThreshold;
    }

    function getPenaltyForgiveVote(
        uint256 penaltyForgiveId,
        address voter
    ) external view returns (SkyhuntersLibrary.Vote memory) {
        return _penaltyForgiveVotes[voter][penaltyForgiveId];
    }

    function getBlacklistVote(
        uint256 blacklistId,
        address voter
    ) external view returns (SkyhuntersLibrary.Vote memory) {
        return _blacklistVotes[voter][blacklistId];
    }

    function getProposalDisputeVote(
        uint256 proposalId,
        address voter
    ) external view returns (SkyhuntersLibrary.Vote memory) {
        return _proposalDisputeVotes[voter][proposalId];
    }

    function getBlacklist(
        uint256 blacklistId
    ) public view returns (SkyhuntersLibrary.Blacklist memory) {
        return _blacklists[blacklistId];
    }

    function getPenaltyForgive(
        uint256 penaltyForgiveId
    ) public view returns (SkyhuntersLibrary.PenaltyForgive memory) {
        return _penaltyForgives[penaltyForgiveId];
    }

    function getBlacklistsCounter() public view returns (uint256) {
        return _blacklistsCounter;
    }

    function getPenaltyForgiveCounter() public view returns (uint256) {
        return _penaltyForgiveCounter;
    }
}
