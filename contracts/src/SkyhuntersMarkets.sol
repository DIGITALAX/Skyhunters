// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "./SkyhuntersCouncil.sol";

contract SkyhuntersMarkets is ReentrancyGuard {
    SkyhuntersAccessControl public accessControl;
    SkyhuntersCouncil public council;
    address public proposal;
    uint256 private _marketCounter;
    uint256 private _protocolFeePercent;
    uint256 private _orderCounter;
    uint256 private _totalFeesCollected;
    uint256 private _minInitialLiquidity;
    uint256 private _proposalWindow;
    uint256 public constant DEFAULT_PRECISION = 10000;
    uint256 public constant DEFAULT_MAX_PRICE = 9900;
    uint256 public constant DEFAULT_MIN_PRICE = 100;

    mapping(uint256 => SkyhuntersLibrary.Market) private _markets;
    mapping(uint256 => SkyhuntersLibrary.Order) private _orders;
    mapping(address => mapping(uint256 => SkyhuntersLibrary.UserBalance))
        private _userBalances;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyCreator() {
        if (
            !accessControl.hasRole(SkyhuntersLibrary.Role.CREATOR, msg.sender)
        ) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyProposalContract() {
        if (msg.sender != proposal) {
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

    modifier onlyContracts() {
        if (msg.sender != proposal && msg.sender != address(council)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier marketOpen(uint256 marketId) {
        if (block.timestamp >= _markets[marketId].endTime) {
            revert SkyhuntersErrors.MarketExpired();
        }
        if (_markets[marketId].isFinalized) {
            revert SkyhuntersErrors.MarketFinalized();
        }
        if (_markets[marketId].isBlacklisted) {
            revert SkyhuntersErrors.Unauthorized();
        }
        if (_markets[marketId].isCancelled) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event MarketCreated(uint256 indexed marketId, address indexed creator);
    event MarketExpired(uint256 indexed marketId, address indexed caller);
    event OrderPlaced(
        uint256 indexed marketId,
        uint256 indexed orderId,
        address indexed maker,
        uint8 orderType,
        uint8 answer,
        uint256 price,
        uint256 amount
    );
    event OrderCancelled(uint256 indexed orderId, address indexed maker);
    event OrderMatched(
        uint256 indexed marketId,
        uint256 indexed orderId,
        address indexed filler,
        uint256 amountFilled
    );
    event MarketFinalized(uint256 indexed marketId, uint8 finalAnswer);
    event MarketCancelled(uint256 indexed marketId);
    event WinningsRedeemed(
        uint256 indexed marketId,
        address indexed user,
        uint256 amount
    );
    event SharesMinted(
        uint256 indexed marketId,
        address indexed user,
        uint256 amount
    );
    event SharesBurned(
        uint256 indexed marketId,
        address indexed user,
        uint256 amount
    );

    constructor(
        address _accessControl,
        address _proposal,
        address _council,
        uint256 protocolFee,
        uint256 proposalWindow
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        proposal = _proposal;
        council = SkyhuntersCouncil(_council);
        _protocolFeePercent = protocolFee;
        _proposalWindow = proposalWindow;
        _marketCounter = 0;
        _orderCounter = 0;
        _minInitialLiquidity = 10 ** 6;
    }

    function createMarket(
        string calldata uri,
        uint256 endTime,
        uint256 precision,
        uint256 minPrice,
        uint256 maxPrice,
        SkyhuntersLibrary.InitialLiquidity memory liquidity
    ) external onlyCreator {
        uint256 minDuration = council.getVotingPeriod() + 1 hours;
        if (endTime <= block.timestamp + minDuration)
            revert SkyhuntersErrors.InvalidAmount();
        if (
            liquidity.initialLiquidity > 0 &&
            liquidity.initialLiquidity < _minInitialLiquidity
        ) revert SkyhuntersErrors.InvalidAmount();

        _marketCounter++;

        SkyhuntersLibrary.Market storage market = _markets[_marketCounter];
        market.creator = msg.sender;
        market.uri = uri;
        market.endTime = endTime;
        market.proposalWindowEnds = endTime + _proposalWindow;
        market.precision = precision > 0 ? precision : DEFAULT_PRECISION;
        market.minPrice = minPrice > 0 ? minPrice : DEFAULT_MIN_PRICE;
        market.maxPrice = maxPrice > 0 ? maxPrice : DEFAULT_MAX_PRICE;

        if (market.minPrice >= market.maxPrice)
            revert SkyhuntersErrors.InvalidAmount();

        if (liquidity.initialLiquidity > 0) {
            if (liquidity.initialAnswer > 1)
                revert SkyhuntersErrors.InvalidAmount();
            if (liquidity.initialBuyPrice >= liquidity.initialSellPrice)
                revert SkyhuntersErrors.InvalidAmount();
            if (
                liquidity.initialBuyPrice < market.minPrice ||
                liquidity.initialSellPrice > market.maxPrice
            ) revert SkyhuntersErrors.InvalidAmount();

            IERC20(accessControl.mona()).transferFrom(
                msg.sender,
                address(this),
                liquidity.initialLiquidity
            );
            _userBalances[msg.sender][_marketCounter].yesShares += liquidity
                .initialLiquidity;
            _userBalances[msg.sender][_marketCounter].noShares += liquidity
                .initialLiquidity;

            uint256 halfShares = liquidity.initialLiquidity / 2;

            if (liquidity.initialAnswer == 1) {
                _userBalances[msg.sender][_marketCounter]
                    .yesShares -= halfShares;

                _orderCounter++;
                uint256 sellOrderId = _orderCounter;
                _orders[sellOrderId] = SkyhuntersLibrary.Order({
                    maker: msg.sender,
                    marketId: _marketCounter,
                    orderType: 1,
                    answer: 1,
                    price: liquidity.initialSellPrice,
                    amount: halfShares,
                    filled: 0,
                    cancelled: false
                });
                market.sellOrderIds.push(sellOrderId);
                _userBalances[msg.sender][_marketCounter].orderIds.push(
                    sellOrderId
                );

                _userBalances[msg.sender][_marketCounter]
                    .noShares -= halfShares;

                _orderCounter++;
                uint256 noSellOrderId = _orderCounter;
                _orders[noSellOrderId] = SkyhuntersLibrary.Order({
                    maker: msg.sender,
                    marketId: _marketCounter,
                    orderType: 1,
                    answer: 0,
                    price: liquidity.initialBuyPrice,
                    amount: halfShares,
                    filled: 0,
                    cancelled: false
                });
                market.sellOrderIds.push(noSellOrderId);
                _userBalances[msg.sender][_marketCounter].orderIds.push(
                    noSellOrderId
                );

                emit OrderPlaced(
                    _marketCounter,
                    sellOrderId,
                    msg.sender,
                    1,
                    1,
                    liquidity.initialSellPrice,
                    halfShares
                );
                emit OrderPlaced(
                    _marketCounter,
                    noSellOrderId,
                    msg.sender,
                    1,
                    0,
                    liquidity.initialBuyPrice,
                    halfShares
                );
            } else {
                _userBalances[msg.sender][_marketCounter]
                    .noShares -= halfShares;

                _orderCounter++;
                uint256 sellOrderId = _orderCounter;
                _orders[sellOrderId] = SkyhuntersLibrary.Order({
                    maker: msg.sender,
                    marketId: _marketCounter,
                    orderType: 1,
                    answer: 0,
                    price: liquidity.initialSellPrice,
                    amount: halfShares,
                    filled: 0,
                    cancelled: false
                });
                market.sellOrderIds.push(sellOrderId);
                _userBalances[msg.sender][_marketCounter].orderIds.push(
                    sellOrderId
                );

                _userBalances[msg.sender][_marketCounter]
                    .yesShares -= halfShares;

                _orderCounter++;
                uint256 yesSellOrderId = _orderCounter;
                _orders[yesSellOrderId] = SkyhuntersLibrary.Order({
                    maker: msg.sender,
                    marketId: _marketCounter,
                    orderType: 1,
                    answer: 1,
                    price: liquidity.initialBuyPrice,
                    amount: halfShares,
                    filled: 0,
                    cancelled: false
                });
                market.sellOrderIds.push(yesSellOrderId);
                _userBalances[msg.sender][_marketCounter].orderIds.push(
                    yesSellOrderId
                );

                emit OrderPlaced(
                    _marketCounter,
                    sellOrderId,
                    msg.sender,
                    1,
                    0,
                    liquidity.initialSellPrice,
                    halfShares
                );
                emit OrderPlaced(
                    _marketCounter,
                    yesSellOrderId,
                    msg.sender,
                    1,
                    1,
                    liquidity.initialBuyPrice,
                    halfShares
                );
            }
        }

        emit MarketCreated(_marketCounter, msg.sender);
    }

    function placeLimitOrder(
        uint256 marketId,
        uint256 price,
        uint256 amount,
        uint8 orderType,
        uint8 answer
    ) external nonReentrant marketOpen(marketId) {
        SkyhuntersLibrary.Market storage market = _markets[marketId];
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (price < market.minPrice || price > market.maxPrice)
            revert SkyhuntersErrors.InvalidAmount();
        if (answer > 1) revert SkyhuntersErrors.InvalidAmount();
        if (orderType > 1) revert SkyhuntersErrors.InvalidAmount();

        if (orderType == 0) {
            uint256 cost = (amount * price) / market.precision;
            IERC20(accessControl.mona()).transferFrom(
                msg.sender,
                address(this),
                cost
            );
        } else {
            if (answer == 1) {
                if (_userBalances[msg.sender][marketId].yesShares < amount)
                    revert SkyhuntersErrors.InsufficientBalance();
                _userBalances[msg.sender][marketId].yesShares -= amount;
            } else {
                if (_userBalances[msg.sender][marketId].noShares < amount)
                    revert SkyhuntersErrors.InsufficientBalance();
                _userBalances[msg.sender][marketId].noShares -= amount;
            }
        }

        _orderCounter++;

        _orders[_orderCounter] = SkyhuntersLibrary.Order({
            maker: msg.sender,
            marketId: marketId,
            orderType: orderType,
            answer: answer,
            price: price,
            amount: amount,
            filled: 0,
            cancelled: false
        });

        if (orderType == 0) {
            _markets[marketId].buyOrderIds.push(_orderCounter);
        } else {
            _markets[marketId].sellOrderIds.push(_orderCounter);
        }

        _userBalances[msg.sender][marketId].orderIds.push(_orderCounter);

        emit OrderPlaced(
            marketId,
            _orderCounter,
            msg.sender,
            orderType,
            answer,
            price,
            amount
        );
    }

    function marketOrder(
        uint256 marketId,
        uint256 amount,
        uint8 orderType,
        uint8 answer
    ) external nonReentrant marketOpen(marketId) {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (answer > 1) revert SkyhuntersErrors.InvalidAmount();
        if (orderType > 1) revert SkyhuntersErrors.InvalidAmount();

        uint256[] storage orderBook = orderType == 0
            ? _markets[marketId].sellOrderIds
            : _markets[marketId].buyOrderIds;
        uint256 remaining = amount;
        uint256 totalCost = 0;

        for (uint256 i = 0; i < orderBook.length && remaining > 0; i++) {
            SkyhuntersLibrary.Order storage order = _orders[orderBook[i]];

            if (order.cancelled || order.answer != answer) continue;

            uint256 available = order.amount - order.filled;
            if (available == 0) continue;

            uint256 fillAmount = remaining > available ? available : remaining;
            uint256 cost = (fillAmount * order.price) /
                _markets[marketId].precision;

            order.filled += fillAmount;
            remaining -= fillAmount;
            totalCost += cost;

            _transfers(marketId, fillAmount, cost, orderType, answer, order);

            _markets[marketId].totalVolume += cost;
            emit OrderMatched(marketId, orderBook[i], msg.sender, fillAmount);
        }

        if (remaining > 0) revert SkyhuntersErrors.InsufficientBalance();
    }

    function _transfers(
        uint256 marketId,
        uint256 fillAmount,
        uint256 cost,
        uint8 orderType,
        uint8 answer,
        SkyhuntersLibrary.Order storage order
    ) internal {
        if (orderType == 0) {
            uint256 fee = (cost * _protocolFeePercent) / 10000;
            IERC20(accessControl.mona()).transferFrom(
                msg.sender,
                address(this),
                cost
            );

            if (answer == 1) {
                _userBalances[msg.sender][marketId].yesShares += fillAmount;
            } else {
                _userBalances[msg.sender][marketId].noShares += fillAmount;
            }

            if (fee > 0) {
                _markets[marketId].marketFees += fee;
                _totalFeesCollected += fee;
                _userBalances[msg.sender][marketId].feesPaid += fee;
                cost -= fee;
            }
            IERC20(accessControl.mona()).transfer(order.maker, cost);
        } else {
            if (answer == 1) {
                if (_userBalances[msg.sender][marketId].yesShares < fillAmount)
                    revert SkyhuntersErrors.InsufficientBalance();
                _userBalances[msg.sender][marketId].yesShares -= fillAmount;
                _userBalances[order.maker][marketId].yesShares += fillAmount;
            } else {
                if (_userBalances[msg.sender][marketId].noShares < fillAmount)
                    revert SkyhuntersErrors.InsufficientBalance();
                _userBalances[msg.sender][marketId].noShares -= fillAmount;
                _userBalances[order.maker][marketId].noShares += fillAmount;
            }

            uint256 fee = (cost * _protocolFeePercent) / 10000;
            uint256 paymentToSeller = cost;
            if (fee > 0) {
                _markets[marketId].marketFees += fee;
                _totalFeesCollected += fee;
                _userBalances[msg.sender][marketId].feesPaid += fee;
                paymentToSeller = cost - fee;
            }
            IERC20(accessControl.mona()).transfer(msg.sender, paymentToSeller);
        }
    }

    function cancelOrder(uint256 orderId) external {
        SkyhuntersLibrary.Order storage order = _orders[orderId];
        if (order.maker != msg.sender) revert SkyhuntersErrors.Unauthorized();
        if (order.cancelled) revert SkyhuntersErrors.AlreadyExists();

        order.cancelled = true;

        uint256 unfilled = order.amount - order.filled;
        if (unfilled > 0) {
            if (order.orderType == 0) {
                uint256 refund = (unfilled * order.price) /
                    _markets[order.marketId].precision;
                IERC20(accessControl.mona()).transfer(msg.sender, refund);
            } else {
                if (order.answer == 1) {
                    _userBalances[msg.sender][order.marketId]
                        .yesShares += unfilled;
                } else {
                    _userBalances[msg.sender][order.marketId]
                        .noShares += unfilled;
                }
            }
        }

        emit OrderCancelled(orderId, msg.sender);
    }

    function finalize(
        uint256 marketId,
        uint8 finalAnswer
    ) external onlyProposalContract {
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (_markets[marketId].isBlacklisted)
            revert SkyhuntersErrors.Unauthorized();

        _markets[marketId].isFinalized = true;
        _markets[marketId].finalAnswer = finalAnswer;

        _refundUnfilledOrders(marketId);

        emit MarketFinalized(marketId, finalAnswer);
    }

    function expireMarket(uint256 marketId) external {
        if (_markets[marketId].creator == address(0))
            revert SkyhuntersErrors.InvalidAddress();
        if (block.timestamp < _markets[marketId].endTime)
            revert SkyhuntersErrors.MarketNotExpired();
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (_markets[marketId].isExpired)
            revert SkyhuntersErrors.AlreadyExists();
        if (_markets[marketId].isBlacklisted)
            revert SkyhuntersErrors.Unauthorized();

        if (block.timestamp < _markets[marketId].proposalWindowEnds)
            revert SkyhuntersErrors.ProposalNotReady();

        _markets[marketId].isExpired = true;

        _refundUnfilledOrders(marketId);

        emit MarketExpired(marketId, msg.sender);
    }

    function _refundPairedShares(uint256 marketId, address user) internal {
        uint256 yesShares = _userBalances[user][marketId].yesShares;
        uint256 noShares = _userBalances[user][marketId].noShares;

        if (yesShares == 0 || noShares == 0) return;

        uint256 pairedAmount = yesShares < noShares ? yesShares : noShares;

        if (pairedAmount > 0) {
            _userBalances[user][marketId].yesShares -= pairedAmount;
            _userBalances[user][marketId].noShares -= pairedAmount;
            IERC20(accessControl.mona()).transfer(user, pairedAmount);
            emit SharesBurned(marketId, user, pairedAmount);
        }
    }

    function _refundUnfilledOrders(uint256 marketId) internal {
        uint256[] storage buyOrderIds = _markets[marketId].buyOrderIds;
        uint256[] storage sellOrderIds = _markets[marketId].sellOrderIds;

        for (uint256 i = 0; i < buyOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[buyOrderIds[i]];
            if (!order.cancelled && order.filled < order.amount) {
                uint256 unfilled = order.amount - order.filled;
                uint256 refund = (unfilled * order.price) /
                    _markets[marketId].precision;
                if (refund > 0) {
                    IERC20(accessControl.mona()).transfer(order.maker, refund);
                }
                if (_markets[marketId].isBlacklisted) {
                    order.cancelled = true;
                }
            }
        }

        for (uint256 i = 0; i < sellOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[sellOrderIds[i]];
            if (!order.cancelled && order.filled < order.amount) {
                uint256 unfilled = order.amount - order.filled;
                if (order.answer == 1) {
                    _userBalances[order.maker][marketId].yesShares += unfilled;
                } else {
                    _userBalances[order.maker][marketId].noShares += unfilled;
                }
                if (_markets[marketId].isBlacklisted) {
                    order.cancelled = true;
                }
            }
        }
    }

    function splitPosition(uint256 marketId, uint256 amount) external {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (block.timestamp >= _markets[marketId].endTime)
            revert SkyhuntersErrors.MarketExpired();

        IERC20(accessControl.mona()).transferFrom(
            msg.sender,
            address(this),
            amount
        );
        _userBalances[msg.sender][marketId].yesShares += amount;
        _userBalances[msg.sender][marketId].noShares += amount;

        emit SharesMinted(marketId, msg.sender, amount);
    }

    function mergePositions(uint256 marketId, uint256 amount) external {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (_userBalances[msg.sender][marketId].yesShares < amount)
            revert SkyhuntersErrors.InsufficientBalance();
        if (_userBalances[msg.sender][marketId].noShares < amount)
            revert SkyhuntersErrors.InsufficientBalance();

        _userBalances[msg.sender][marketId].yesShares -= amount;
        _userBalances[msg.sender][marketId].noShares -= amount;
        IERC20(accessControl.mona()).transfer(msg.sender, amount);

        emit SharesBurned(marketId, msg.sender, amount);
    }

    function redeemWinnings(uint256 marketId) external {
        if (!_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketNotExpired();

        uint256 winningShares = 0;

        if (_markets[marketId].finalAnswer == 1) {
            winningShares = _userBalances[msg.sender][marketId].yesShares;
            _userBalances[msg.sender][marketId].yesShares = 0;
        } else {
            winningShares = _userBalances[msg.sender][marketId].noShares;
            _userBalances[msg.sender][marketId].noShares = 0;
        }

        if (winningShares == 0) revert SkyhuntersErrors.InsufficientBalance();

        IERC20(accessControl.mona()).transfer(msg.sender, winningShares);

        emit WinningsRedeemed(marketId, msg.sender, winningShares);
    }

    function redeemFailedMarket(uint256 marketId) external {
        if (!_markets[marketId].isBlacklisted && !_markets[marketId].isExpired)
            revert SkyhuntersErrors.MarketNotExpired();
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (_markets[marketId].isCancelled)
            revert SkyhuntersErrors.AlreadyExists();

        uint256 yesShares = _userBalances[msg.sender][marketId].yesShares;
        uint256 noShares = _userBalances[msg.sender][marketId].noShares;
        uint256 feesPaid = _userBalances[msg.sender][marketId].feesPaid;

        if (yesShares == 0 && noShares == 0 && feesPaid == 0)
            revert SkyhuntersErrors.InsufficientBalance();

        _userBalances[msg.sender][marketId].yesShares = 0;
        _userBalances[msg.sender][marketId].noShares = 0;
        _userBalances[msg.sender][marketId].feesPaid = 0;

        uint256 pairedShares = yesShares < noShares ? yesShares : noShares;
        uint256 refundAmount = pairedShares + feesPaid;

        IERC20(accessControl.mona()).transfer(msg.sender, refundAmount);

        emit WinningsRedeemed(marketId, msg.sender, refundAmount);
    }

    function blacklistMarket(uint256 marketId) external onlyCouncilContract {
        if (_markets[marketId].creator == address(0))
            revert SkyhuntersErrors.InvalidAddress();
        if (_markets[marketId].isBlacklisted)
            revert SkyhuntersErrors.AlreadyExists();
        if (block.timestamp >= _markets[marketId].endTime)
            revert SkyhuntersErrors.MarketExpired();
        if (_markets[marketId].isExpired)
            revert SkyhuntersErrors.Unauthorized();

        _markets[marketId].isBlacklisted = true;

        _refundUnfilledOrders(marketId);

        emit MarketFinalized(marketId, 0);
    }

    function cancelMarket(uint256 marketId) external {
        if (_markets[marketId].creator != msg.sender)
            revert SkyhuntersErrors.Unauthorized();
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();
        if (_markets[marketId].isBlacklisted)
            revert SkyhuntersErrors.AlreadyExists();
        if (_markets[marketId].isExpired)
            revert SkyhuntersErrors.AlreadyExists();
        if (_markets[marketId].isCancelled)
            revert SkyhuntersErrors.AlreadyExists();
        if (_markets[marketId].totalVolume > 0)
            revert SkyhuntersErrors.Unauthorized();

        _markets[marketId].isCancelled = true;

        _refundUnfilledOrders(marketId);
        _refundPairedShares(marketId, msg.sender);

        emit MarketCancelled(marketId);
    }

    function emergencyWithdraw(
        address token,
        address to,
        uint256 amount
    ) external onlyAdmin {
        if (to == address(0)) revert SkyhuntersErrors.InvalidAddress();
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();

        if (token == address(0)) {
            if (amount > address(this).balance)
                revert SkyhuntersErrors.InsufficientBalance();
            (bool success, ) = payable(to).call{value: amount}("");
            if (!success) revert SkyhuntersErrors.InvalidAmount();
        } else {
            IERC20(token).transfer(to, amount);
        }
    }

    function withdrawReward(
        uint256 marketId,
        address recipient,
        uint256 amountOrPercentage
    ) external onlyContracts returns (uint256) {
        if (recipient == address(0)) revert SkyhuntersErrors.InvalidAddress();
        uint256 reward = 0;
        if (marketId > 0) {
            if (amountOrPercentage > 10000)
                revert SkyhuntersErrors.InvalidAmount();
            uint256 marketFees = _markets[marketId].marketFees;
            if (marketFees == 0) revert SkyhuntersErrors.InvalidAmount();
            reward = (marketFees * amountOrPercentage) / 10000;
        } else {
            reward = amountOrPercentage;
        }

        if (reward > 0) {
            uint256 balance = IERC20(accessControl.mona()).balanceOf(
                address(this)
            );
            if (reward > balance) {
                reward = balance;
            }
            IERC20(accessControl.mona()).transfer(recipient, reward);

            if (marketId > 0) {
                _markets[marketId].marketFees -= reward;
            }
        }

        return (reward);
    }

    function setProtocolFee(uint256 newFee) external onlyAdmin {
        if (newFee > 1000) revert SkyhuntersErrors.InvalidAmount();
        _protocolFeePercent = newFee;
    }

    function setMinInitialLiquidity(uint256 newMin) external onlyAdmin {
        _minInitialLiquidity = newMin;
    }

    function setProposal(address _proposal) public onlyAdmin {
        proposal = _proposal;
    }

    function setCouncil(address _council) public onlyAdmin {
        council = SkyhuntersCouncil(_council);
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function getUserBalance(
        address user,
        uint256 marketId
    ) external view returns (SkyhuntersLibrary.UserBalance memory) {
        return _userBalances[user][marketId];
    }

    function getMarket(
        uint256 marketId
    ) external view returns (SkyhuntersLibrary.Market memory) {
        return _markets[marketId];
    }

    function getOrder(
        uint256 orderId
    ) external view returns (SkyhuntersLibrary.Order memory) {
        return _orders[orderId];
    }

    function getMarketCount() public view returns (uint256) {
        return _marketCounter;
    }

    function getOrderCount() public view returns (uint256) {
        return _orderCounter;
    }

    function getProtocolFee() public view returns (uint256) {
        return _protocolFeePercent;
    }

    function getTotalFeesCollected() external view returns (uint256) {
        return _totalFeesCollected;
    }

    function getMinInitialLiquidity() external view returns (uint256) {
        return _minInitialLiquidity;
    }
}
