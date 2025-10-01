// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";

contract SkyhuntersMarkets {
    SkyhuntersAccessControl public accessControl;
    IERC20 public mona;
    address public treasury;
    address public proposal;
    address public council;
    uint256 private _marketCounter;
    uint256 private _protocolFeePercent;
    uint256 private _orderCounter;

    mapping(uint256 => SkyhuntersLibrary.Market) private _markets;
    mapping(uint256 => SkyhuntersLibrary.Order) private _orders;
    mapping(address => mapping(uint256 => SkyhuntersLibrary.UserBalance))
        private _userBalances;

    uint256 private constant PRECISION = 10000;
    uint256 private constant MAX_PRICE = 9900;
    uint256 private constant MIN_PRICE = 100;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    modifier onlyCreator() {
        if (
            !accessControl.hasRole(msg.sender, SkyhuntersLibrary.Role.CREATOR)
        ) {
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
        _;
    }

    modifier marketExpired(uint256 marketId) {
        if (block.timestamp < _markets[marketId].endTime) {
            revert SkyhuntersErrors.MarketNotExpired();
        }
        _;
    }

    event MarketCreated(
        uint256 indexed marketId,
        address indexed creator,
        string question
    );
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
        address indexed taker,
        uint256 amountFilled
    );
    event MarketFinalized(uint256 indexed marketId, uint256 finalAnswer);
    event WinningsRedeemed(
        uint256 indexed marketId,
        address indexed user,
        uint256 amount
    );

    constructor(
        address _accessControl,
        address _mona,
        address _treasury,
        address _proposal,
        address _council,
        uint256 protocolFee
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        mona = IERC20(_mona);
        treasury = _treasury;
        proposal = _proposal;
        council = _council;
        _protocolFeePercent = protocolFee;
        _marketCounter = 0;
        _orderCounter = 0;
    }

    function createMarket(
        string calldata question,
        SkyhuntersLibrary.ResolutionSpec calldata resolutionSpec,
        uint256 endTime,
        uint256 initialLiquidity
    ) external onlyCreator returns (uint256 marketId) {
        if (endTime <= block.timestamp) revert SkyhuntersErrors.InvalidAmount();

        _marketCounter++;
        marketId = _marketCounter;

        SkyhuntersLibrary.Market storage market = _markets[marketId];
        market.creator = msg.sender;
        market.question = question;
        market.resolutionSpec = resolutionSpec;
        market.endTime = endTime;
        market.fee = 0;
        market.isFinalized = false;
        market.isBlacklisted = false;
        market.finalAnswer = 0;
        market.totalVolume = 0;
        market.marketFees = 0;

        if (initialLiquidity > 0) {
            uint256 halfAmount = initialLiquidity / 2;
            mona.transferFrom(msg.sender, address(this), initialLiquidity);

            _orderCounter++;
            uint256 buyOrderId = _orderCounter;
            _orders[buyOrderId] = SkyhuntersLibrary.Order({
                maker: msg.sender,
                marketId: marketId,
                orderType: 0,
                answer: 1,
                price: 4500,
                amount: halfAmount,
                filled: 0,
                cancelled: false
            });
            market.buyOrderIds.push(buyOrderId);

            _orderCounter++;
            uint256 sellOrderId = _orderCounter;
            _orders[sellOrderId] = SkyhuntersLibrary.Order({
                maker: msg.sender,
                marketId: marketId,
                orderType: 1,
                answer: 1,
                price: 5500,
                amount: halfAmount,
                filled: 0,
                cancelled: false
            });
            market.sellOrderIds.push(sellOrderId);

            _userBalances[msg.sender][marketId].orderIds.push(buyOrderId);
            _userBalances[msg.sender][marketId].orderIds.push(sellOrderId);

            emit OrderPlaced(
                marketId,
                buyOrderId,
                msg.sender,
                0,
                1,
                4500,
                halfAmount
            );
            emit OrderPlaced(
                marketId,
                sellOrderId,
                msg.sender,
                1,
                1,
                5500,
                halfAmount
            );
        }

        emit MarketCreated(marketId, msg.sender, question);
        return marketId;
    }

    function placeLimitOrder(
        uint256 marketId,
        uint8 orderType,
        uint8 answer,
        uint256 price,
        uint256 amount
    ) external marketOpen(marketId) returns (uint256 orderId) {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();
        if (price < MIN_PRICE || price > MAX_PRICE)
            revert SkyhuntersErrors.InvalidAmount();

        uint256 cost = (amount * price) / PRECISION;

        if (orderType == 0) {
            mona.transferFrom(msg.sender, address(this), cost);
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
        orderId = _orderCounter;

        _orders[orderId] = SkyhuntersLibrary.Order({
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
            _markets[marketId].buyOrderIds.push(orderId);
        } else {
            _markets[marketId].sellOrderIds.push(orderId);
        }

        _userBalances[msg.sender][marketId].orderIds.push(orderId);

        emit OrderPlaced(
            marketId,
            orderId,
            msg.sender,
            orderType,
            answer,
            price,
            amount
        );
        return orderId;
    }

    function marketOrder(
        uint256 marketId,
        uint8 orderType,
        uint8 answer,
        uint256 amount
    ) external marketOpen(marketId) returns (uint256 totalCost) {
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();

        uint256[] storage orderBook = orderType == 0
            ? _markets[marketId].sellOrderIds
            : _markets[marketId].buyOrderIds;
        uint256 remaining = amount;
        totalCost = 0;

        for (uint256 i = 0; i < orderBook.length && remaining > 0; i++) {
            SkyhuntersLibrary.Order storage order = _orders[orderBook[i]];

            if (order.cancelled || order.answer != answer) continue;

            uint256 available = order.amount - order.filled;
            if (available == 0) continue;

            uint256 fillAmount = remaining > available ? available : remaining;
            uint256 cost = (fillAmount * order.price) / PRECISION;

            order.filled += fillAmount;
            remaining -= fillAmount;
            totalCost += cost;

            if (orderType == 0) {
                uint256 fee = (cost * _protocolFeePercent) / PRECISION;
                mona.transferFrom(msg.sender, address(this), cost);

                if (answer == 1) {
                    _userBalances[msg.sender][marketId].yesShares += fillAmount;
                } else {
                    _userBalances[msg.sender][marketId].noShares += fillAmount;
                }

                if (fee > 0) {
                    _markets[marketId].marketFees += fee;
                    mona.transfer(treasury, fee);
                    cost -= fee;
                }
                mona.transfer(order.maker, cost);
            } else {
                if (answer == 1) {
                    if (
                        _userBalances[msg.sender][marketId].yesShares <
                        fillAmount
                    ) revert SkyhuntersErrors.InsufficientBalance();
                    _userBalances[msg.sender][marketId].yesShares -= fillAmount;
                    _userBalances[order.maker][marketId]
                        .yesShares += fillAmount;
                } else {
                    if (
                        _userBalances[msg.sender][marketId].noShares <
                        fillAmount
                    ) revert SkyhuntersErrors.InsufficientBalance();
                    _userBalances[msg.sender][marketId].noShares -= fillAmount;
                    _userBalances[order.maker][marketId].noShares += fillAmount;
                }

                uint256 fee = (cost * _protocolFeePercent) / PRECISION;
                if (fee > 0) {
                    _markets[marketId].marketFees += fee;
                    mona.transfer(treasury, fee);
                    cost -= fee;
                }
                mona.transfer(msg.sender, cost);
            }

            _markets[marketId].totalVolume += cost;
            emit OrderMatched(marketId, orderBook[i], msg.sender, fillAmount);
        }

        if (remaining > 0) revert SkyhuntersErrors.InsufficientBalance();
        return totalCost;
    }

    function cancelOrder(uint256 orderId) external {
        SkyhuntersLibrary.Order storage order = _orders[orderId];
        if (order.maker != msg.sender) revert SkyhuntersErrors.Unauthorized();
        if (order.cancelled) revert SkyhuntersErrors.AlreadyExists();

        order.cancelled = true;

        uint256 unfilled = order.amount - order.filled;
        if (unfilled > 0) {
            if (order.orderType == 0) {
                uint256 refund = (unfilled * order.price) / PRECISION;
                mona.transfer(msg.sender, refund);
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
        uint256 finalAnswer
    ) external marketExpired(marketId) {
        if (_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketFinalized();

        if (msg.sender != proposal)
            revert SkyhuntersErrors.Unauthorized();

        if (finalAnswer > 1) revert SkyhuntersErrors.InvalidResolution();

        _markets[marketId].isFinalized = true;
        _markets[marketId].finalAnswer = finalAnswer;

        uint256[] storage buyOrderIds = _markets[marketId].buyOrderIds;
        uint256[] storage sellOrderIds = _markets[marketId].sellOrderIds;

        for (uint256 i = 0; i < buyOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[buyOrderIds[i]];
            if (!order.cancelled && order.filled < order.amount) {
                uint256 unfilled = order.amount - order.filled;
                uint256 refund = (unfilled * order.price) / PRECISION;
                mona.transfer(order.maker, refund);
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
            }
        }

        emit MarketFinalized(marketId, finalAnswer);
    }

    function redeemWinnings(
        uint256 marketId
    ) external returns (uint256 payout) {
        if (!_markets[marketId].isFinalized)
            revert SkyhuntersErrors.MarketNotExpired();

        uint256 winningShares;

        if (_markets[marketId].finalAnswer == 1) {
            winningShares = _userBalances[msg.sender][marketId].yesShares;
            _userBalances[msg.sender][marketId].yesShares = 0;
        } else {
            winningShares = _userBalances[msg.sender][marketId].noShares;
            _userBalances[msg.sender][marketId].noShares = 0;
        }

        if (winningShares == 0) revert SkyhuntersErrors.InsufficientBalance();

        payout = winningShares;
        mona.transfer(msg.sender, payout);

        emit WinningsRedeemed(marketId, msg.sender, payout);
        return payout;
    }

    function getBestPrices(
        uint256 marketId,
        uint8 answer
    ) external view returns (uint256 bestBuy, uint256 bestSell) {
        bestBuy = 0;
        bestSell = PRECISION;

        uint256[] storage buyOrderIds = _markets[marketId].buyOrderIds;
        uint256[] storage sellOrderIds = _markets[marketId].sellOrderIds;

        for (uint256 i = 0; i < buyOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[buyOrderIds[i]];
            if (
                !order.cancelled &&
                order.answer == answer &&
                order.filled < order.amount
            ) {
                if (order.price > bestBuy) bestBuy = order.price;
            }
        }

        for (uint256 i = 0; i < sellOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[sellOrderIds[i]];
            if (
                !order.cancelled &&
                order.answer == answer &&
                order.filled < order.amount
            ) {
                if (order.price < bestSell) bestSell = order.price;
            }
        }

        return (bestBuy, bestSell);
    }

    function getMarketOrders(
        uint256 marketId
    )
        external
        view
        returns (uint256[] memory buyIds, uint256[] memory sellIds)
    {
        return (
            _markets[marketId].buyOrderIds,
            _markets[marketId].sellOrderIds
        );
    }

    function setProtocolFee(uint256 newFee) external onlyAdmin {
        if (newFee > 1000) revert SkyhuntersErrors.InvalidAmount();
        _protocolFeePercent = newFee;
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

    function getProtocolFee() public view returns (uint256) {
        return _protocolFeePercent;
    }

    function blacklistMarket(uint256 marketId) external {
        if (msg.sender != council) revert SkyhuntersErrors.Unauthorized();
        if (_markets[marketId].creator == address(0)) revert SkyhuntersErrors.InvalidAddress();
        if (_markets[marketId].isBlacklisted) revert SkyhuntersErrors.AlreadyExists();

        _markets[marketId].isBlacklisted = true;

        uint256[] storage buyOrderIds = _markets[marketId].buyOrderIds;
        uint256[] storage sellOrderIds = _markets[marketId].sellOrderIds;

        for (uint256 i = 0; i < buyOrderIds.length; i++) {
            SkyhuntersLibrary.Order storage order = _orders[buyOrderIds[i]];
            if (!order.cancelled && order.filled < order.amount) {
                uint256 unfilled = order.amount - order.filled;
                uint256 refund = (unfilled * order.price) / PRECISION;
                if (refund > 0) {
                    mona.transfer(order.maker, refund);
                }
                order.cancelled = true;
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
                order.cancelled = true;
            }
        }

        emit MarketFinalized(marketId, 0);
    }

    function isMarketBlacklisted(uint256 marketId) external view returns (bool) {
        return _markets[marketId].isBlacklisted;
    }
}
