// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "./SkyhuntersProposal.sol";
import "./SkyhuntersMarkets.sol";
import "./SkyhuntersTreasury.sol";

contract SkyhuntersCouncil {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersProposal public proposal;
    SkyhuntersMarkets public markets;
    SkyhuntersTreasury public treasury;
    uint256 private _penaltyVoteCounter;
    uint256 private _votingPeriod;
    uint256 private _quorumThreshold;
    uint256 private _executionDelay;
    uint256 private _minCouncilSize;
    uint256 private _blacklistVoteCounter;
    uint256[] private _pendingDecisions;
    uint256[] private _pendingPenaltyVotes;
    uint256[] private _pendingBlacklistVotes;

    mapping(uint256 => SkyhuntersLibrary.Decision) private _decisions;
    mapping(uint256 => mapping(address => bool)) private _decisionHasVoted;
    mapping(uint256 => mapping(address => bool)) private _decisionVote;
    mapping(uint256 => SkyhuntersLibrary.PenaltyForgiveness)
        private _penaltyVotes;
    mapping(uint256 => mapping(address => bool)) private _penaltyHasVoted;
    mapping(uint256 => mapping(address => bool)) private _penaltyVote;
    mapping(uint256 => SkyhuntersLibrary.BlacklistVote) private _blacklistVotes;
    mapping(uint256 => mapping(address => bool)) private _blacklistHasVoted;
    mapping(uint256 => mapping(address => bool)) private _blacklistVote;

    mapping(address => SkyhuntersLibrary.Voter) private _voters;
    mapping(uint256 => uint256) private _disputeRewards;
    mapping(uint256 => uint256) private _disputeTotalVoters;
    uint256 private _totalExpiredDisputes;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyCouncilMember() {
        if (
            !accessControl.hasRole(msg.sender, SkyhuntersLibrary.Role.COUNCIL)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyBlacklister() {
        if (
            !accessControl.hasRole(msg.sender, SkyhuntersLibrary.Role.BLACKLISTER)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event CouncilMemberAdded(address indexed member);
    event CouncilMemberRemoved(address indexed member);
    event DecisionProposed(uint256 indexed requestId, uint256 proposedAnswer);
    event VoteCast(uint256 indexed requestId, address indexed voter, bool vote);
    event RewardsClaimed(
        address indexed voter,
        uint256 rewards,
        uint256 penalty
    );
    event ExpiredDisputeProcessed(uint256 indexed requestId, uint256 participantCount);
    event DecisionExecuted(
        uint256 indexed requestId,
        bool passed,
        uint256 finalAnswer
    );
    event ParametersUpdated(
        uint256 votingPeriod,
        uint256 quorum,
        uint256 executionDelay
    );
    event BlacklistProposed(
        uint256 indexed voteId,
        uint256 indexed marketId,
        bool blacklistAction,
        address indexed proposer,
        string reason
    );
    event BlacklistVoteCast(
        uint256 indexed voteId,
        address indexed voter,
        bool support
    );
    event BlacklistExecuted(
        uint256 indexed voteId,
        uint256 indexed marketId,
        bool blacklistAction,
        bool passed
    );
    event PenaltyForgivenessProposed(
        uint256 indexed voteId,
        address indexed targetUser,
        address proposer
    );
    event PenaltyForgivenessVote(
        uint256 indexed voteId,
        address indexed voter,
        bool support
    );
    event PenaltyForgiven(uint256 indexed voteId, address indexed targetUser);

    constructor(
        address _accessControl,
        address _proposal,
        address _markets,
        address _treasury,
        uint256 votingPeriod,
        uint256 quorumThreshold,
        uint256 executionDelay
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        proposal = SkyhuntersProposal(_proposal);
        markets = SkyhuntersMarkets(_markets);
        treasury = SkyhuntersTreasury(_treasury);
        _votingPeriod = votingPeriod;
        _quorumThreshold = quorumThreshold;
        _executionDelay = executionDelay;
        _minCouncilSize = 3;
        _penaltyVoteCounter = 0;
        _blacklistVoteCounter = 0;
    }

    function proposeDecision(
        uint256 requestId,
        uint256 proposedAnswer
    ) external onlyCouncilMember returns (bool) {
        if (_decisions[requestId].deadline != 0)
            revert SkyhuntersErrors.AlreadyExists();
        if (proposedAnswer > 1) revert SkyhuntersErrors.InvalidResolution();

        SkyhuntersLibrary.Decision storage decision = _decisions[requestId];
        decision.requestId = requestId;
        decision.proposedAnswer = proposedAnswer;
        decision.deadline = block.timestamp + _votingPeriod;
        decision.executed = false;
        decision.passed = false;

        _pendingDecisions.push(requestId);

        emit DecisionProposed(requestId, proposedAnswer);
        return true;
    }

    function vote(uint256 requestId, bool support) external onlyCouncilMember {
        SkyhuntersLibrary.Decision storage decision = _decisions[requestId];

        if (decision.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (_decisionHasVoted[requestId][msg.sender])
            revert SkyhuntersErrors.AlreadyExists();
        if (block.timestamp > decision.deadline)
            revert SkyhuntersErrors.DisputeWindowClosed();
        if (decision.executed) revert SkyhuntersErrors.MarketFinalized();

        _decisionHasVoted[requestId][msg.sender] = true;
        _decisionVote[requestId][msg.sender] = support;
        decision.voters.push(msg.sender);

        _voters[msg.sender].disputeIds.push(requestId);

        if (support) {
            decision.yesVotes++;
        } else {
            decision.noVotes++;
        }

        emit VoteCast(requestId, msg.sender, support);
    }

    function executeDecision(uint256 requestId) external {
        SkyhuntersLibrary.Decision storage decision = _decisions[requestId];

        if (decision.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (block.timestamp <= decision.deadline + _executionDelay)
            revert SkyhuntersErrors.ProposalNotReady();
        if (block.timestamp > proposal.getEscalationDeadline(requestId))
            revert SkyhuntersErrors.DisputeWindowClosed();
        if (decision.executed) revert SkyhuntersErrors.MarketFinalized();

        uint256 totalVotes = decision.yesVotes + decision.noVotes;
        uint256 requiredQuorum = _quorumThreshold;

        if (totalVotes < requiredQuorum)
            revert SkyhuntersErrors.InvalidAmount();

        decision.executed = true;
        decision.passed = decision.yesVotes > decision.noVotes;

        uint256 finalAnswer;
        bool proposerWins;
        if (decision.passed) {
            finalAnswer = decision.proposedAnswer;
            proposerWins = false;
        } else {
            finalAnswer = decision.proposedAnswer == 1 ? 0 : 1;
            proposerWins = true;
        }

        _calculateDisputeRewards(requestId, decision);
        _removePendingDecision(requestId);

        proposal.resolveDispute(requestId, finalAnswer, proposerWins);

        emit DecisionExecuted(requestId, decision.passed, finalAnswer);
    }

    function _removePendingDecision(uint256 requestId) internal {
        for (uint256 i = 0; i < _pendingDecisions.length; i++) {
            if (_pendingDecisions[i] == requestId) {
                _pendingDecisions[i] = _pendingDecisions[
                    _pendingDecisions.length - 1
                ];
                _pendingDecisions.pop();
                break;
            }
        }
    }

    function setParameters(
        uint256 votingPeriod,
        uint256 quorumThreshold,
        uint256 executionDelay
    ) external onlyAdmin {
        if (
            votingPeriod == 0 || quorumThreshold == 0 || quorumThreshold > 10000
        ) {
            revert SkyhuntersErrors.InvalidAmount();
        }

        _votingPeriod = votingPeriod;
        _quorumThreshold = quorumThreshold;
        _executionDelay = executionDelay;

        emit ParametersUpdated(votingPeriod, quorumThreshold, executionDelay);
    }

    function setMinCouncilSize(uint256 minSize) external onlyAdmin {
        if (minSize == 0) revert SkyhuntersErrors.InvalidAmount();
        _minCouncilSize = minSize;
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function setProposal(address _proposal) public onlyAdmin {
        proposal = SkyhuntersProposal(_proposal);
    }

    function getDecision(
        uint256 requestId
    )
        external
        view
        returns (
            uint256 proposedAnswer,
            uint256 yesVotes,
            uint256 noVotes,
            uint256 deadline,
            bool executed,
            bool passed
        )
    {
        SkyhuntersLibrary.Decision storage decision = _decisions[requestId];
        return (
            decision.proposedAnswer,
            decision.yesVotes,
            decision.noVotes,
            decision.deadline,
            decision.executed,
            decision.passed
        );
    }

    function hasVoted(
        uint256 requestId,
        address voter
    ) external view returns (bool) {
        return _decisionHasVoted[requestId][voter];
    }

    function getVote(
        uint256 requestId,
        address voter
    ) external view returns (bool) {
        if (!_decisionHasVoted[requestId][voter])
            revert SkyhuntersErrors.NoProposal();
        return _decisionVote[requestId][voter];
    }

    function isCouncilMember(address member) external view returns (bool) {
        return accessControl.hasRole(member, SkyhuntersLibrary.Role.COUNCIL);
    }

    function getPendingDecisionsCount() external view returns (uint256) {
        return _pendingDecisions.length;
    }

    function getPendingDecisionAt(
        uint256 index
    ) external view returns (uint256) {
        if (index >= _pendingDecisions.length)
            revert SkyhuntersErrors.InvalidAmount();
        return _pendingDecisions[index];
    }

    function getParameters()
        external
        view
        returns (uint256, uint256, uint256, uint256)
    {
        return (
            _votingPeriod,
            _quorumThreshold,
            _executionDelay,
            _minCouncilSize
        );
    }

    function proposePenaltyForgiveness(
        address targetUser
    ) external onlyCouncilMember returns (uint256) {
        _penaltyVoteCounter++;
        uint256 voteId = _penaltyVoteCounter;

        SkyhuntersLibrary.PenaltyForgiveness
            storage forgiveness = _penaltyVotes[voteId];
        forgiveness.targetUser = targetUser;
        forgiveness.proposer = msg.sender;
        forgiveness.deadline = block.timestamp + _votingPeriod;
        forgiveness.executed = false;

        _pendingPenaltyVotes.push(voteId);

        emit PenaltyForgivenessProposed(voteId, targetUser, msg.sender);
        return voteId;
    }

    function votePenaltyForgiveness(
        uint256 voteId,
        bool support
    ) external onlyCouncilMember {
        SkyhuntersLibrary.PenaltyForgiveness
            storage forgiveness = _penaltyVotes[voteId];

        if (forgiveness.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (_penaltyHasVoted[voteId][msg.sender])
            revert SkyhuntersErrors.AlreadyExists();
        if (block.timestamp > forgiveness.deadline)
            revert SkyhuntersErrors.DisputeWindowClosed();
        if (forgiveness.executed) revert SkyhuntersErrors.MarketFinalized();

        _penaltyHasVoted[voteId][msg.sender] = true;
        _penaltyVote[voteId][msg.sender] = support;

        if (support) {
            forgiveness.yesVotes++;
        } else {
            forgiveness.noVotes++;
        }

        emit PenaltyForgivenessVote(voteId, msg.sender, support);
    }

    function executePenaltyForgiveness(uint256 voteId) external returns (bool) {
        SkyhuntersLibrary.PenaltyForgiveness
            storage forgiveness = _penaltyVotes[voteId];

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
            emit PenaltyForgiven(voteId, forgiveness.targetUser);

            for (uint256 i = 0; i < _pendingPenaltyVotes.length; i++) {
                if (_pendingPenaltyVotes[i] == voteId) {
                    _pendingPenaltyVotes[i] = _pendingPenaltyVotes[
                        _pendingPenaltyVotes.length - 1
                    ];
                    _pendingPenaltyVotes.pop();
                    break;
                }
            }

            return true;
        }

        return false;
    }

    function getPenaltyVote(
        uint256 voteId
    ) external view returns (SkyhuntersLibrary.PenaltyForgiveness memory) {
        return _penaltyVotes[voteId];
    }

    function hasPenaltyVoted(
        uint256 voteId,
        address voter
    ) external view returns (bool) {
        return _penaltyHasVoted[voteId][voter];
    }

    function getPenaltyVoteChoice(
        uint256 voteId,
        address voter
    ) external view returns (bool) {
        if (!_penaltyHasVoted[voteId][voter])
            revert SkyhuntersErrors.NoProposal();
        return _penaltyVote[voteId][voter];
    }

    function getPenaltyVoteCounter() external view returns (uint256) {
        return _penaltyVoteCounter;
    }

    function getPendingPenaltyVotesCount() external view returns (uint256) {
        return _pendingPenaltyVotes.length;
    }

    function getPendingPenaltyVoteAt(
        uint256 index
    ) external view returns (uint256) {
        if (index >= _pendingPenaltyVotes.length)
            revert SkyhuntersErrors.InvalidAmount();
        return _pendingPenaltyVotes[index];
    }

    function getVotingPeriod() external view returns (uint256) {
        return _votingPeriod;
    }

    function getQuorumThreshold() external view returns (uint256) {
        return _quorumThreshold;
    }

    function proposeMarketBlacklist(
        uint256 marketId,
        string calldata reason
    ) external onlyBlacklister returns (uint256 voteId) {
        _blacklistVoteCounter++;
        voteId = _blacklistVoteCounter;

        _blacklistVotes[voteId] = SkyhuntersLibrary.BlacklistVote({
            marketId: marketId,
            proposer: msg.sender,
            reason: reason,
            yesVotes: 0,
            noVotes: 0,
            deadline: block.timestamp + _votingPeriod,
            executed: false
        });

        _pendingBlacklistVotes.push(voteId);

        emit BlacklistProposed(voteId, marketId, true, msg.sender, reason);
        return voteId;
    }

    function voteOnMarketBlacklist(
        uint256 voteId,
        bool support
    ) external onlyCouncilMember {
        SkyhuntersLibrary.BlacklistVote storage blackList = _blacklistVotes[
            voteId
        ];

        if (blackList.deadline == 0) revert SkyhuntersErrors.NoProposal();
        if (block.timestamp > blackList.deadline)
            revert SkyhuntersErrors.ProposalExpired();
        if (blackList.executed) revert SkyhuntersErrors.MarketFinalized();
        if (_blacklistHasVoted[voteId][msg.sender])
            revert SkyhuntersErrors.AlreadyExists();

        _blacklistHasVoted[voteId][msg.sender] = true;
        _blacklistVote[voteId][msg.sender] = support;

        if (support) {
            blackList.yesVotes++;
        } else {
            blackList.noVotes++;
        }

        emit BlacklistVoteCast(voteId, msg.sender, support);
    }

    function executeMarketBlacklist(uint256 voteId) external returns (bool) {
        SkyhuntersLibrary.BlacklistVote storage blackList = _blacklistVotes[
            voteId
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

        for (uint256 i = 0; i < _pendingBlacklistVotes.length; i++) {
            if (_pendingBlacklistVotes[i] == voteId) {
                _pendingBlacklistVotes[i] = _pendingBlacklistVotes[
                    _pendingBlacklistVotes.length - 1
                ];
                _pendingBlacklistVotes.pop();
                break;
            }
        }

        emit BlacklistExecuted(voteId, blackList.marketId, true, passed);
        return passed;
    }

    function getBlacklistVote(
        uint256 voteId
    ) external view returns (SkyhuntersLibrary.BlacklistVote memory) {
        return _blacklistVotes[voteId];
    }

    function hasBlacklistVoted(
        uint256 voteId,
        address voter
    ) external view returns (bool) {
        return _blacklistHasVoted[voteId][voter];
    }

    function getBlacklistVoteChoice(
        uint256 voteId,
        address voter
    ) external view returns (bool) {
        if (!_blacklistHasVoted[voteId][voter])
            revert SkyhuntersErrors.NoProposal();
        return _blacklistVote[voteId][voter];
    }

    function getBlacklistVoteCounter() external view returns (uint256) {
        return _blacklistVoteCounter;
    }

    function getPendingBlacklistVotesCount() external view returns (uint256) {
        return _pendingBlacklistVotes.length;
    }

    function getPendingBlacklistVoteAt(
        uint256 index
    ) external view returns (uint256) {
        if (index >= _pendingBlacklistVotes.length)
            revert SkyhuntersErrors.InvalidAmount();
        return _pendingBlacklistVotes[index];
    }

    function getExecutionDelay() external view returns (uint256) {
        return _executionDelay;
    }

    function _calculateDisputeRewards(
        uint256 requestId,
        SkyhuntersLibrary.Decision storage decision
    ) internal {
        SkyhuntersLibrary.Market memory market = markets.getMarket(requestId);
        uint256 councilReward = (market.marketFees * 2000) / 10000;

        _disputeRewards[requestId] = councilReward;
        _disputeTotalVoters[requestId] = decision.voters.length;

        for (uint256 i = 0; i < decision.voters.length; i++) {
            address voter = decision.voters[i];
            uint256 voterReward = councilReward / decision.voters.length;
            _voters[voter].totalPendingRewards += voterReward;
        }
    }

    function processExpiredDisputeParticipation(uint256 requestId) external {
        if (msg.sender != address(proposal)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        
        SkyhuntersLibrary.Decision storage decision = _decisions[requestId];
        if (decision.deadline == 0) revert SkyhuntersErrors.NoProposal();
        
        _totalExpiredDisputes++;
        
        for (uint256 i = 0; i < decision.voters.length; i++) {
            address voter = decision.voters[i];
            _voters[voter].participationPoints++;
        }
        
        emit ExpiredDisputeProcessed(requestId, decision.voters.length);
    }

    function claimAllRewards() external onlyCouncilMember {
        SkyhuntersLibrary.Voter storage voter = _voters[msg.sender];
        uint256 totalRewards = voter.totalPendingRewards;

        if (totalRewards == 0) revert SkyhuntersErrors.InsufficientBalance();

        uint256 finalRewards = totalRewards;
        uint256 penalty = 0;

        if (_totalExpiredDisputes > 0) {
            uint256 participationRatio = (voter.participationPoints * 10000) / _totalExpiredDisputes;
            
            if (participationRatio >= 8000) {
                finalRewards = (totalRewards * 12000) / 10000;
            } else if (participationRatio >= 6000) {
                finalRewards = (totalRewards * 11000) / 10000;
            } else if (participationRatio >= 4000) {
                finalRewards = totalRewards;
            } else if (participationRatio >= 2000) {
                finalRewards = (totalRewards * 9000) / 10000;
                penalty = totalRewards - finalRewards;
            } else {
                finalRewards = (totalRewards * 8000) / 10000;
                penalty = totalRewards - finalRewards;
            }
        }

        voter.totalPendingRewards = 0;

        if (finalRewards > 0) {
            treasury.withdraw(msg.sender, finalRewards);
        }

        emit RewardsClaimed(msg.sender, finalRewards, penalty);
    }

    function getMinCouncilSize() external view returns (uint256) {
        return _minCouncilSize;
    }

    function getDisputeRewards(
        uint256 disputeId
    ) external view returns (uint256) {
        return _disputeRewards[disputeId];
    }

    function getDisputeTotalVoters(
        uint256 disputeId
    ) external view returns (uint256) {
        return _disputeTotalVoters[disputeId];
    }

    function getVoter(
        address voter
    ) external view returns (SkyhuntersLibrary.Voter memory) {
        return _voters[voter];
    }

    function getTotalExpiredDisputes() external view returns (uint256) {
        return _totalExpiredDisputes;
    }
}
