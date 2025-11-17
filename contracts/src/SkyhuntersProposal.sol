// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "./SkyhuntersMarkets.sol";
import "./SkyhuntersCouncil.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract SkyhuntersProposal {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersMarkets public markets;
    SkyhuntersCouncil public council;
    uint256 private _disputeWindow;
    uint256 private _councilWindow;
    uint256 private _baseBondAmount;
    uint256 private _bondCounter;
    uint256 private _totalBondsHeld;

    mapping(uint256 => SkyhuntersLibrary.Proposal) private _proposals;
    mapping(uint256 => SkyhuntersLibrary.Bond) private _bonds;
    mapping(address => SkyhuntersLibrary.Reputation) private _reputations;
    mapping(address => SkyhuntersLibrary.Dispute) private _disputes;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyProposer() {
        if (
            !accessControl.hasRole(SkyhuntersLibrary.Role.PROPOSER, msg.sender)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyCouncilContract() {
        if (msg.sender != address(council)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        uint8 answer
    );
    event ProposalDisputed(
        uint256 indexed proposalId,
        address indexed disputer
    );
    event BondParametersUpdated(uint256 baseBond);
    event ProposalResolved(
        uint256 indexed proposalId,
        uint256 reward,
        uint8 finalAnswer
    );

    constructor(
        address _accessControl,
        uint256 disputeWindow,
        uint256 councilWindow
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        _disputeWindow = disputeWindow;
        _councilWindow = councilWindow;
        _baseBondAmount = 1 * 10 ** 18;
        _bondCounter = 0;
        _totalBondsHeld = 0;
    }

    function createProposal(
        uint256 marketId,
        uint256 monaAmount,
        uint8 answer
    ) external onlyProposer {
        if (_proposals[marketId].proposer != address(0))
            revert SkyhuntersErrors.AlreadyExists();
        if (answer > 1) revert SkyhuntersErrors.InvalidResolution();
        if (monaAmount < _baseBondAmount) revert SkyhuntersErrors.InvalidAmount();

        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        if (market.creator == address(0)) revert SkyhuntersErrors.InvalidMarket();
        if (block.timestamp < market.endTime) revert SkyhuntersErrors.MarketNotEnded();
        if (block.timestamp >= market.proposalWindowEnds) revert SkyhuntersErrors.ProposalNotReady();
        if (market.isExpired) revert SkyhuntersErrors.MarketNotExpired();
        if (market.isBlacklisted) revert SkyhuntersErrors.Unauthorized();
        if (market.isCancelled) revert SkyhuntersErrors.Unauthorized();
        if (market.isFinalized) revert SkyhuntersErrors.MarketFinalized();

        if (_reputations[msg.sender].firstActivityBlock == 0) {
            _reputations[msg.sender].firstActivityBlock = block.timestamp;
        }

        uint256 bondId = _createBond(monaAmount);

        uint256 windowStart = block.timestamp > market.endTime ? block.timestamp : market.endTime;
        uint256 disputeWindowEnds = windowStart + _disputeWindow;

        _proposals[marketId] = SkyhuntersLibrary.Proposal({
            proposer: msg.sender,
            answer: answer,
            proposerBondId: bondId,
            createdAt: block.timestamp,
            disputeWindowEnds: disputeWindowEnds,
            councilWindowEnds: 0,
            disputed: false,
            disputer: address(0),
            disputerBondId: 0,
            disputePassed: false,
            yesDisputeVotes: 0,
            noDisputeVotes: 0,
            voters: new address[](0)
        });

        emit ProposalCreated(marketId, msg.sender, answer);
    }

    function _createBond(uint256 monaAmount) internal returns (uint256) {
        if (monaAmount == 0) revert SkyhuntersErrors.InvalidAmount();

        IERC20(accessControl.mona()).transferFrom(
            msg.sender,
            address(this),
            monaAmount
        );
        _totalBondsHeld += monaAmount;

        _bondCounter++;

        _bonds[_bondCounter] = SkyhuntersLibrary.Bond({
            monaAmount: monaAmount,
            isSlashed: false
        });

        return _bondCounter;
    }

    function disputeProposal(uint256 proposalId) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[proposalId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (proposal.disputed) revert SkyhuntersErrors.AlreadyDisputed();

        if (block.timestamp > proposal.disputeWindowEnds)
            revert SkyhuntersErrors.DisputeWindowClosed();

        if (_reputations[msg.sender].firstActivityBlock == 0) {
            _reputations[msg.sender].firstActivityBlock = block.timestamp;
        }

        uint256 bondId = _createBond(
            _bonds[proposal.proposerBondId].monaAmount
        );

        proposal.disputed = true;
        proposal.disputer = msg.sender;
        proposal.disputerBondId = bondId;
        proposal.councilWindowEnds = block.timestamp + _councilWindow;

        _disputes[msg.sender] = SkyhuntersLibrary.Dispute({
            timestamp: block.timestamp,
            proposalId: proposalId,
            participated: false
        });
        emit ProposalDisputed(proposalId, msg.sender);
    }

    function updateVoteCount(
        uint256 proposalId,
        address voter,
        bool support
    ) external onlyCouncilContract {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[proposalId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();

        if (support) {
            proposal.yesDisputeVotes++;
        } else {
            proposal.noDisputeVotes++;
        }

        proposal.voters.push(voter);
    }

    function settleExpiredDispute(uint256 proposalId) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[proposalId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (!proposal.disputed) revert SkyhuntersErrors.InvalidResolution();
        if (block.timestamp <= proposal.councilWindowEnds)
            revert SkyhuntersErrors.ProposalNotReady();

        _refundBond(proposal.proposerBondId, proposal.proposer);
        _refundBond(proposal.disputerBondId, proposal.disputer);

        council.processExpiredDisputeParticipation(proposalId);

        SkyhuntersLibrary.Market memory market = markets.getMarket(proposalId);
        if (!market.isBlacklisted && !market.isExpired) {
            markets.finalize(proposalId, proposal.answer);
        }

        emit ProposalResolved(proposalId, 0, proposal.answer);
    }

    function settleUndisputed(uint256 proposalId) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[proposalId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (proposal.disputed) revert SkyhuntersErrors.AlreadyDisputed();

        if (block.timestamp < proposal.disputeWindowEnds)
            revert SkyhuntersErrors.ProposalNotReady();

        SkyhuntersLibrary.Market memory market = markets.getMarket(proposalId);
        if (!market.isBlacklisted && !market.isExpired) {
            markets.finalize(proposalId, proposal.answer);
        }

        _refundBond(proposal.proposerBondId, proposal.proposer);
        _reputations[proposal.proposer].successfulProposals++;

        uint256 rewardPercentage = _calculateRewardPercentage(
            proposal.proposer,
            block.timestamp - markets.getMarket(proposalId).endTime
        );
        uint256 reward = 0;
        if (
            rewardPercentage > 0 && markets.getMarket(proposalId).marketFees > 0
        ) {
            reward = markets.withdrawReward(
                proposalId,
                proposal.proposer,
                rewardPercentage
            );
        }

        emit ProposalResolved(proposalId, reward, proposal.answer);
    }

    function resolveDispute(uint256 proposalId) external onlyCouncilContract {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[proposalId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (!proposal.disputed) revert SkyhuntersErrors.InvalidResolution();
        uint256 reward;
        uint8 finalAnswer;
        bool proposerWins;

        if (proposal.yesDisputeVotes > proposal.noDisputeVotes) {
            finalAnswer = proposal.answer == 1 ? 0 : 1;
            proposerWins = false;
        } else {
            finalAnswer = proposal.answer;
            proposerWins = true;
        }

        if (proposerWins) {
            _refundBond(proposal.proposerBondId, proposal.proposer);
            _slashBond(proposal.disputerBondId, proposal.proposer);

            _reputations[proposal.proposer].successfulProposals++;
            _reputations[proposal.disputer].failedActions++;

            if (_reputations[proposal.disputer].slashMultiplier < 50) {
                _reputations[proposal.disputer].slashMultiplier += 10;
            }

            uint256 rewardPercentage = _calculateRewardPercentage(
                proposal.proposer,
                block.timestamp - markets.getMarket(proposalId).endTime
            );
            if (
                rewardPercentage > 0 &&
                markets.getMarket(proposalId).marketFees > 0
            ) {
                reward = markets.withdrawReward(
                    proposalId,
                    proposal.proposer,
                    rewardPercentage
                );
            }
        } else {
            _refundBond(proposal.disputerBondId, proposal.disputer);
            _slashBond(proposal.proposerBondId, proposal.disputer);

            _reputations[proposal.disputer].successfulDisputes++;
            _reputations[proposal.proposer].failedActions++;

            if (_reputations[proposal.proposer].slashMultiplier < 50) {
                _reputations[proposal.proposer].slashMultiplier += 10;
            }

            uint256 rewardPercentage = _calculateRewardPercentage(
                proposal.disputer,
                block.timestamp - markets.getMarket(proposalId).endTime
            );
            if (
                rewardPercentage > 0 &&
                markets.getMarket(proposalId).marketFees > 0
            ) {
                reward = markets.withdrawReward(
                    proposalId,
                    proposal.disputer,
                    rewardPercentage
                );
            }
        }

        SkyhuntersLibrary.Market memory market = markets.getMarket(proposalId);
        if (!market.isBlacklisted && !market.isExpired) {
            markets.finalize(proposalId, finalAnswer);
        }

        emit ProposalResolved(proposalId, reward, finalAnswer);
    }

    function _refundBond(uint256 bondId, address recipient) internal {
        SkyhuntersLibrary.Bond storage bond = _bonds[bondId];
        if (bond.monaAmount == 0) revert SkyhuntersErrors.BondNotFound();
        if (bond.isSlashed) revert SkyhuntersErrors.BondAlreadySlashed();

        uint256 amount = bond.monaAmount;
        _totalBondsHeld -= amount;
        IERC20(accessControl.mona()).transfer(recipient, amount);

        delete _bonds[bondId];
    }

    function _slashBond(uint256 bondId, address recipient) internal {
        SkyhuntersLibrary.Bond storage bond = _bonds[bondId];
        if (bond.monaAmount == 0) revert SkyhuntersErrors.BondNotFound();
        if (bond.isSlashed) revert SkyhuntersErrors.BondAlreadySlashed();

        uint256 amount = bond.monaAmount;
        _totalBondsHeld -= amount;
        bond.isSlashed = true;
        IERC20(accessControl.mona()).transfer(recipient, amount);
    }

    function setCouncil(address _council) external onlyAdmin {
        council = SkyhuntersCouncil(_council);
    }

    function setWindows(
        uint256 disputeWindow,
        uint256 councilWindow
    ) external onlyAdmin {
        if (disputeWindow == 0 || councilWindow == 0)
            revert SkyhuntersErrors.InvalidAmount();
        _councilWindow = councilWindow;
        _disputeWindow = disputeWindow;
    }

    function setBondParameters(uint256 baseBond) external onlyAdmin {
        if (baseBond == 0) revert SkyhuntersErrors.InvalidAmount();
        _baseBondAmount = baseBond;
        emit BondParametersUpdated(baseBond);
    }

    function resetSlashPenalty(address user) external onlyCouncilContract {
        _reputations[user].slashMultiplier = 0;
    }

    function setMarkets(address _markets) external onlyAdmin {
        if (_markets == address(0)) revert SkyhuntersErrors.InvalidAddress();
        markets = SkyhuntersMarkets(_markets);
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function _calculateRewardPercentage(
        address user,
        uint256 timeSinceExpiry
    ) internal view returns (uint256) {
        uint256 basePercentage;
        if (timeSinceExpiry <= 1 hours) {
            basePercentage = 1000;
        } else if (timeSinceExpiry <= 3 hours) {
            basePercentage = 700;
        } else if (timeSinceExpiry <= 6 hours) {
            basePercentage = 500;
        } else if (timeSinceExpiry <= 12 hours) {
            basePercentage = 300;
        } else {
            basePercentage = 100;
        }

        if (_reputations[user].slashMultiplier > 0) {
            basePercentage =
                (basePercentage * (100 - _reputations[user].slashMultiplier)) /
                100;
        }

        uint256 successCount = _reputations[user].successfulProposals +
            _reputations[user].successfulDisputes;
        if (successCount >= 10) {
            basePercentage = (basePercentage * 150) / 100;
        } else if (successCount >= 5) {
            basePercentage = (basePercentage * 125) / 100;
        }

        return basePercentage;
    }

    function getProposal(
        uint256 proposalId
    ) external view returns (SkyhuntersLibrary.Proposal memory) {
        return _proposals[proposalId];
    }

    function getTimeWindows() external view returns (uint256, uint256) {
        return (_disputeWindow, _councilWindow);
    }

    function getUserReputation(
        address user
    ) external view returns (SkyhuntersLibrary.Reputation memory) {
        return _reputations[user];
    }

    function getBond(
        uint256 bondId
    ) external view returns (SkyhuntersLibrary.Bond memory) {
        return _bonds[bondId];
    }

    function getBaseBondAmount() external view returns (uint256) {
        return _baseBondAmount;
    }

    function getBondCounter() external view returns (uint256) {
        return _bondCounter;
    }

    function getTotalBondsHeld() external view returns (uint256) {
        return _totalBondsHeld;
    }
}
