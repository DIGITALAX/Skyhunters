// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "./SkyhuntersMarkets.sol";
import "./SkyhuntersCouncil.sol";
import "./SkyhuntersTreasury.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract SkyhuntersProposal {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersMarkets public markets;
    SkyhuntersCouncil public council;
    SkyhuntersTreasury public treasury;
    IERC20 public monaToken;
    uint256 private _defaultLivenessWindow;
    uint256 private _escalationWindow;
    uint256 private _baseBondAmount;
    uint256 private _bondScalingFactor;
    uint256 private _bondCounter;

    mapping(uint256 => SkyhuntersLibrary.Proposal) private _proposals;
    mapping(uint256 => bool) private _escalatedToCouncil;
    mapping(uint256 => uint256) private _escalationDeadlines;
    mapping(uint256 => SkyhuntersLibrary.Bond) private _bonds;
    mapping(address => uint256) private _successfulProposals;
    mapping(address => uint256) private _successfulDisputes;
    mapping(address => uint256) private _failedActions;
    mapping(address => uint256) private _slashMultiplier;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyProposer() {
        if (
            !accessControl.hasRole(msg.sender, SkyhuntersLibrary.Role.PROPOSER)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event ProposalCreated(
        uint256 indexed requestId,
        address indexed proposer,
        uint8 answer
    );
    event ProposalDisputed(uint256 indexed requestId, address indexed disputer);
    event BondParametersUpdated(uint256 baseBond, uint256 scalingFactor);
    event TreasuryUpdated(address indexed newTreasury);
    event ProposalResolved(uint256 indexed requestId, uint256 finalAnswer);

    constructor(
        address _accessControl,
        address _markets,
        address _treasury,
        address _monaToken,
        uint256 livenessWindow,
        uint256 escalationWindow
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        markets = SkyhuntersMarkets(_markets);
        treasury = SkyhuntersTreasury(_treasury);
        monaToken = IERC20(_monaToken);
        _defaultLivenessWindow = livenessWindow;
        _escalationWindow = escalationWindow;
        _baseBondAmount = 1 * 10 ** 18;
        _bondScalingFactor = 10000;
        _bondCounter = 0;
    }

    function proposeAnswer(
        uint256 marketId,
        uint8 answer,
        uint256 monaAmount
    ) external onlyProposer {
        if (_proposals[marketId].proposer != address(0))
            revert SkyhuntersErrors.AlreadyExists();
        if (answer > 1) revert SkyhuntersErrors.InvalidResolution();

        uint256 bondId = _createBond(monaAmount);
        _proposals[marketId] = SkyhuntersLibrary.Proposal({
            proposer: msg.sender,
            answer: answer,
            proposerBondId: bondId,
            livenessEnds: block.timestamp + _defaultLivenessWindow,
            disputed: false,
            disputer: address(0),
            disputerBondId: 0
        });

        emit ProposalCreated(marketId, msg.sender, answer);
    }

    function _createBond(uint256 monaAmount) internal returns (uint256) {
        if (monaAmount == 0) revert SkyhuntersErrors.InvalidAmount();

        monaToken.transferFrom(msg.sender, address(this), monaAmount);

        _bondCounter++;

        _bonds[_bondCounter] = SkyhuntersLibrary.Bond({
            monaAmount: monaAmount,
            nftAddresses: new address[](0),
            nftTokenIds: new uint256[](0),
            isSlashed: false
        });

        return _bondCounter;
    }

    function disputeProposal(uint256 marketId, uint256 monaAmount) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[marketId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (proposal.disputed) revert SkyhuntersErrors.AlreadyDisputed();
        if (block.timestamp > proposal.livenessEnds)
            revert SkyhuntersErrors.DisputeWindowClosed();

        if (_bonds[proposal.proposerBondId].monaAmount != monaAmount)
            revert SkyhuntersErrors.BondTooLow();

        uint256 bondId = _createBond(monaAmount);

        proposal.disputed = true;
        proposal.disputer = msg.sender;
        proposal.disputerBondId = bondId;

        _escalatedToCouncil[marketId] = true;
        _escalationDeadlines[marketId] = block.timestamp + _escalationWindow;
        council.proposeDecision(marketId, proposal.answer == 1 ? 0 : 1);
        emit ProposalDisputed(marketId, msg.sender);
    }

    function settleExpiredDispute(uint256 marketId) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[marketId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (!proposal.disputed) revert SkyhuntersErrors.InvalidResolution();
        if (!_escalatedToCouncil[marketId])
            revert SkyhuntersErrors.InvalidResolution();
        if (block.timestamp <= _escalationDeadlines[marketId])
            revert SkyhuntersErrors.ProposalNotReady();

        _refundBond(proposal.proposerBondId, proposal.proposer);
        _refundBond(proposal.disputerBondId, proposal.disputer);

        council.processExpiredDisputeParticipation(marketId);
        markets.finalize(marketId, proposal.answer);

        emit ProposalResolved(marketId, proposal.answer);
    }

    function settleUndisputed(uint256 marketId) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[marketId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (proposal.disputed) revert SkyhuntersErrors.AlreadyDisputed();
        if (block.timestamp < proposal.livenessEnds)
            revert SkyhuntersErrors.ProposalNotReady();

        _refundBond(proposal.proposerBondId, proposal.proposer);

        _successfulProposals[proposal.proposer]++;

        uint256 reward = _calculateMarketReward(marketId, proposal.proposer);

        if (reward > 0) {
            treasury.withdraw(proposal.proposer, reward);
        }

        markets.finalize(marketId, proposal.answer);

        emit ProposalResolved(marketId, proposal.answer);
    }

    function resolveDispute(
        uint256 requestId,
        uint256 finalAnswer,
        bool proposerWins
    ) external {
        SkyhuntersLibrary.Proposal storage proposal = _proposals[requestId];

        if (proposal.proposer == address(0))
            revert SkyhuntersErrors.NoProposal();
        if (!proposal.disputed) revert SkyhuntersErrors.InvalidResolution();

        if (_escalatedToCouncil[requestId]) {
            if (
                msg.sender != address(council) &&
                !accessControl.isAdmin(msg.sender)
            ) {
                revert SkyhuntersErrors.Unauthorized();
            }
        } else {
            if (!accessControl.isAdmin(msg.sender)) {
                revert SkyhuntersErrors.Unauthorized();
            }
        }

        if (proposerWins) {
            _refundBond(proposal.proposerBondId, proposal.proposer);
            _slashBond(proposal.disputerBondId, proposal.proposer);

            _successfulProposals[proposal.proposer]++;
            _failedActions[proposal.disputer]++;

            if (_slashMultiplier[proposal.disputer] < 50) {
                _slashMultiplier[proposal.disputer] += 10;
            }

            uint256 reward = _calculateMarketReward(
                requestId,
                proposal.proposer
            );
            if (reward > 0) {
                treasury.withdraw(proposal.proposer, reward);
            }
        } else {
            _refundBond(proposal.disputerBondId, proposal.disputer);
            _slashBond(proposal.proposerBondId, proposal.disputer);

            _successfulDisputes[proposal.disputer]++;
            _failedActions[proposal.proposer]++;

            if (_slashMultiplier[proposal.proposer] < 50) {
                _slashMultiplier[proposal.proposer] += 10;
            }

            uint256 reward = _calculateMarketReward(
                requestId,
                proposal.disputer
            );
            if (reward > 0) {
                treasury.withdraw(proposal.disputer, reward);
            }
        }

        markets.finalize(requestId, finalAnswer);

        emit ProposalResolved(requestId, finalAnswer);
    }

    function _refundBond(uint256 bondId, address recipient) internal {
        SkyhuntersLibrary.Bond storage bond = _bonds[bondId];
        if (bond.monaAmount == 0) revert SkyhuntersErrors.BondNotFound();
        if (bond.isSlashed) revert SkyhuntersErrors.BondAlreadySlashed();

        monaToken.transfer(recipient, bond.monaAmount);

        delete _bonds[bondId];
    }

    function _slashBond(uint256 bondId, address recipient) internal {
        SkyhuntersLibrary.Bond storage bond = _bonds[bondId];
        if (bond.monaAmount == 0) revert SkyhuntersErrors.BondNotFound();
        if (bond.isSlashed) revert SkyhuntersErrors.BondAlreadySlashed();

        bond.isSlashed = true;
        monaToken.transfer(recipient, bond.monaAmount);
    }

    function setCouncil(address _council) external onlyAdmin {
        council = SkyhuntersCouncil(_council);
    }

    function setLivenessWindow(uint256 livenessWindow) external onlyAdmin {
        if (livenessWindow == 0) revert SkyhuntersErrors.InvalidAmount();
        _defaultLivenessWindow = livenessWindow;
    }

    function setEscalationWindow(uint256 escalationWindow) external onlyAdmin {
        if (escalationWindow == 0) revert SkyhuntersErrors.InvalidAmount();
        _escalationWindow = escalationWindow;
    }

    function setMarkets(address _markets) external onlyAdmin {
        if (_markets == address(0)) revert SkyhuntersErrors.InvalidAddress();
        markets = SkyhuntersMarkets(_markets);
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function getProposal(
        uint256 requestId
    ) external view returns (SkyhuntersLibrary.Proposal memory) {
        return _proposals[requestId];
    }

    function isEscalated(uint256 requestId) external view returns (bool) {
        return _escalatedToCouncil[requestId];
    }

    function getEscalationDeadline(
        uint256 requestId
    ) external view returns (uint256) {
        return _escalationDeadlines[requestId];
    }

    function getTimeWindows() external view returns (uint256, uint256) {
        return (_defaultLivenessWindow, _escalationWindow);
    }

    function _calculateMarketReward(
        uint256 marketId,
        address user
    ) internal view returns (uint256) {
        SkyhuntersLibrary.Market memory market = markets.getMarket(marketId);
        if (market.creator == address(0)) return 0;
        uint256 timeSinceExpiry = block.timestamp - market.endTime;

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

        if (_slashMultiplier[user] > 0) {
            basePercentage =
                (basePercentage * (100 - _slashMultiplier[user])) /
                100;
        }

        uint256 successCount = _successfulProposals[user] +
            _successfulDisputes[user];
        if (successCount >= 10) {
            basePercentage = (basePercentage * 150) / 100;
        } else if (successCount >= 5) {
            basePercentage = (basePercentage * 125) / 100;
        }

        uint256 reward = (market.marketFees * basePercentage) / 10000;

        return reward;
    }

    function setTreasury(address _treasury) external onlyAdmin {
        treasury = SkyhuntersTreasury(_treasury);
    }

    function setBondParameters(
        uint256 baseBond,
        uint256 scalingFactor
    ) external onlyAdmin {
        if (baseBond == 0) revert SkyhuntersErrors.InvalidAmount();
        _baseBondAmount = baseBond;
        _bondScalingFactor = scalingFactor;
        emit BondParametersUpdated(baseBond, scalingFactor);
    }

    function resetSlashPenalty(address user) external {
        if (msg.sender != address(council)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _slashMultiplier[user] = 0;
    }

    function getSlashPenalty(address user) external view returns (uint256) {
        return _slashMultiplier[user];
    }

    function getUserReputation(
        address user
    )
        external
        view
        returns (
            uint256 successfulProposals,
            uint256 successfulDisputes,
            uint256 failedActions
        )
    {
        return (
            _successfulProposals[user],
            _successfulDisputes[user],
            _failedActions[user]
        );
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

    function getBondScalingFactor() external view returns (uint256) {
        return _bondScalingFactor;
    }
}
