import { Address, BigInt, ByteArray, Bytes } from "@graphprotocol/graph-ts";
import {
  MarketCreated as MarketCreatedEvent,
  MarketFinalized as MarketFinalizedEvent,
  MarketExpired as MarketExpiredEvent,
  Markets,
  OrderCancelled as OrderCancelledEvent,
  OrderMatched as OrderMatchedEvent,
  OrderPlaced as OrderPlacedEvent,
  WinningsRedeemed as WinningsRedeemedEvent,
  SharesMinted as SharesMintedEvent,
  SharesBurned as SharesBurnedEvent,
  MarketCancelled as MarketCancelledEvent,
} from "../generated/Markets/Markets";
import {
  Market,
  Order,
  User,
  MarketUserBalance,
  UserWinnings,
} from "../generated/schema";
import { MarketMetadata as MarketMetadataTemplate } from "../generated/templates";

export function handleMarketCreated(event: MarketCreatedEvent): void {
  let entity = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
  );

  if (!entity) {
    entity = new Market(
      Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
    );
  }
  entity.marketId = event.params.marketId;
  entity.creator = event.params.creator;
  let contract = Markets.bind(event.address);
  let data = contract.getMarket(event.params.marketId);
  entity.uri = data.uri;

  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    MarketMetadataTemplate.create(ipfsHash);
  }

  entity.endTime = data.endTime;
  entity.isFinalized = data.isFinalized;
  entity.isBlacklisted = data.isBlacklisted;
  entity.isExpired = data.isExpired;
  entity.proposalWindowEnds = data.proposalWindowEnds;
  entity.isCancelled = data.isCancelled;
  entity.minPrice = data.minPrice;
  entity.maxPrice = data.maxPrice;
  entity.precision = data.precision;
  entity.finalAnswer = BigInt.fromI32(data.finalAnswer);
  entity.totalVolume = data.totalVolume;
  entity.marketFees = data.marketFees;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();
}

export function handleMarketFinalized(event: MarketFinalizedEvent): void {
  let entity = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
  );
  if (entity) {
    let contract = Markets.bind(event.address);
    let data = contract.getMarket(event.params.marketId);
    entity.finalAnswer = BigInt.fromI32(event.params.finalAnswer);
    entity.isFinalized = data.isFinalized;

    entity.save();
  }
}

export function handleMarketExpired(event: MarketExpiredEvent): void {
  let entity = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
  );
  if (entity) {
    let contract = Markets.bind(event.address);
    let data = contract.getMarket(event.params.marketId);
    entity.isExpired = data.isExpired;

    entity.save();
  }
}

export function handleMarketCancelled(event: MarketCancelledEvent): void {
  let entity = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
  );
  if (entity) {
    let contract = Markets.bind(event.address);
    let data = contract.getMarket(event.params.marketId);
    entity.isCancelled = data.isCancelled;

    entity.save();
  }
}

export function handleOrderCancelled(event: OrderCancelledEvent): void {
  let entity = Order.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.orderId))
  );
  if (entity) {
    entity.cancelled = true;
    entity.save();
  }
}

export function handleOrderMatched(event: OrderMatchedEvent): void {
  let entity = Order.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.orderId))
  );
  let contract = Markets.bind(event.address);

  if (entity) {
    entity.filler = event.params.filler;
    let data = contract.getOrder(event.params.orderId);
    entity.amountFilled = data.filled;
    entity.filled = data.filled == data.amount;

    entity.save();

    let marketBalanceEntitySeller = MarketUserBalance.load(
      Bytes.fromUTF8(
        entity.maker.toHexString() + "-" + event.params.marketId.toString()
      )
    );

    if (marketBalanceEntitySeller) {
      let data = contract.getUserBalance(
        Address.fromBytes(entity.maker),
        event.params.marketId
      );
      marketBalanceEntitySeller.yesShares = data.yesShares;
      marketBalanceEntitySeller.noShares = data.noShares;

      marketBalanceEntitySeller.save();
    }
    let buyer = User.load(event.params.filler);

    if (!buyer) {
      buyer = new User(event.params.filler);
    }

    let marketBalanceEntity = MarketUserBalance.load(
      Bytes.fromUTF8(
        event.params.filler.toHexString() +
          "-" +
          event.params.marketId.toString()
      )
    );

    if (!marketBalanceEntity) {
      marketBalanceEntity = new MarketUserBalance(
        Bytes.fromUTF8(
          event.params.filler.toHexString() +
            "-" +
            event.params.marketId.toString()
        )
      );
      marketBalanceEntity.winningsRedeemed = false;
      marketBalanceEntity.market = Bytes.fromByteArray(
        ByteArray.fromBigInt(event.params.marketId)
      );
    }

    let buyerData = contract.getUserBalance(
      event.params.filler,
      event.params.marketId
    );
    marketBalanceEntity.yesShares = buyerData.yesShares;
    marketBalanceEntity.noShares = buyerData.noShares;
    let orders = marketBalanceEntity.orders;
    if (!orders) {
      orders = [];
    }
    orders.push(
      Bytes.fromByteArray(ByteArray.fromBigInt(event.params.orderId))
    );
    marketBalanceEntity.orders = orders;
    marketBalanceEntity.save();

    let marketActivity = buyer.marketActivity;
    if (!marketActivity) {
      marketActivity = [];
    }
    if (!marketActivity.includes(marketBalanceEntity.id)) {
      marketActivity.push(marketBalanceEntity.id);
      buyer.marketActivity = marketActivity;
      buyer.save();
    }
  }

  let market = Market.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.marketId))
  );

  if (market) {
    let data = contract.getMarket(event.params.marketId);
    market.totalVolume = data.totalVolume;
    market.marketFees = data.marketFees;

    market.save();
  }
}

export function handleOrderPlaced(event: OrderPlacedEvent): void {
  let entity = new Order(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.orderId))
  );

  entity.maker = event.params.maker;
  entity.orderId = event.params.orderId;
  entity.orderType = BigInt.fromI32(event.params.orderType);
  entity.answer = BigInt.fromI32(event.params.answer);
  entity.price = event.params.price;
  entity.amount = event.params.amount;

  let contract = Markets.bind(event.address);
  entity.filled = false;
  entity.cancelled = false;

  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  let marketId = Bytes.fromByteArray(
    ByteArray.fromBigInt(event.params.marketId)
  );
  entity.market = marketId;
  entity.save();

  let marketEntity = Market.load(marketId);

  if (!marketEntity) {
    marketEntity = new Market(marketId);
  }

  if (marketEntity) {
    let orders: Bytes[] | null = [];
    if (event.params.orderType == 1) {
      if (marketEntity.sellOrders) {
        orders = marketEntity.sellOrders;
      }
    } else {
      if (marketEntity.buyOrders) {
        orders = marketEntity.buyOrders;
      }
    }

    if (!orders) {
      orders = [];
    }

    orders.push(entity.id);

    if (event.params.orderType == 1) {
      marketEntity.sellOrders = orders;
    } else {
      marketEntity.buyOrders = orders;
    }

    let data = contract.getMarket(event.params.marketId);
    marketEntity.totalVolume = data.totalVolume;

    marketEntity.save();
  }

  let user = User.load(event.params.maker);

  if (!user) {
    user = new User(event.params.maker);
  }

  let marketBalanceEntity = MarketUserBalance.load(
    Bytes.fromUTF8(
      event.params.maker.toHexString() + "-" + event.params.marketId.toString()
    )
  );

  if (!marketBalanceEntity) {
    marketBalanceEntity = new MarketUserBalance(
      Bytes.fromUTF8(
        event.params.maker.toHexString() +
          "-" +
          event.params.marketId.toString()
      )
    );
    marketBalanceEntity.winningsRedeemed = false;
    marketBalanceEntity.market = Bytes.fromByteArray(
      ByteArray.fromBigInt(event.params.marketId)
    );
  }
  let data = contract.getUserBalance(event.params.maker, event.params.marketId);
  marketBalanceEntity.yesShares = data.yesShares;
  marketBalanceEntity.noShares = data.noShares;

  let orders = marketBalanceEntity.orders;

  if (!orders) {
    orders = [];
  }

  orders.push(Bytes.fromByteArray(ByteArray.fromBigInt(event.params.orderId)));

  marketBalanceEntity.orders = orders;
  marketBalanceEntity.save();

  let marketActivity = user.marketActivity;
  if (!marketActivity) {
    marketActivity = [];
  }
  if (!marketActivity.includes(marketBalanceEntity.id)) {
    marketActivity.push(marketBalanceEntity.id);
    user.marketActivity = marketActivity;
    user.save();
  }
}

export function handleWinningsRedeemed(event: WinningsRedeemedEvent): void {
  let entity = User.load(event.params.user);

  if (entity) {
    let userWinnings = new UserWinnings(
      Bytes.fromUTF8(
        event.params.user.toHexString() + "-" + event.params.marketId.toString()
      )
    );
    userWinnings.market = Bytes.fromByteArray(
      ByteArray.fromBigInt(event.params.marketId)
    );
    userWinnings.blockNumber = event.block.number;
    userWinnings.blockTimestamp = event.block.timestamp;
    userWinnings.transactionHash = event.transaction.hash;
    userWinnings.amount = event.params.amount;
    userWinnings.save();

    let winnings = entity.winnings;

    if (!winnings) {
      winnings = [];
    }

    winnings.push(userWinnings.id);
    entity.winnings = winnings;

    entity.save();

    let marketBalanceEntity = MarketUserBalance.load(
      Bytes.fromUTF8(
        event.params.user.toHexString() + "-" + event.params.marketId.toString()
      )
    );

    if (marketBalanceEntity) {
      marketBalanceEntity.winningsRedeemed = true;
      marketBalanceEntity.save();
    }
  }
}

export function handleSharesMinted(event: SharesMintedEvent): void {
  let entity = User.load(event.params.user);
  if (!entity) {
    entity = new User(event.params.user);
  }

  let marketBalanceEntity = MarketUserBalance.load(
    Bytes.fromUTF8(
      event.params.user.toHexString() + "-" + event.params.marketId.toString()
    )
  );

  if (!marketBalanceEntity) {
    marketBalanceEntity = new MarketUserBalance(
      Bytes.fromUTF8(
        event.params.user.toHexString() + "-" + event.params.marketId.toString()
      )
    );
    marketBalanceEntity.winningsRedeemed = false;
    marketBalanceEntity.market = Bytes.fromByteArray(
      ByteArray.fromBigInt(event.params.marketId)
    );
  }

  let contract = Markets.bind(event.address);
  let data = contract.getUserBalance(event.params.user, event.params.marketId);
  marketBalanceEntity.yesShares = data.yesShares;
  marketBalanceEntity.noShares = data.noShares;
  marketBalanceEntity.save();

  let marketActivity = entity.marketActivity;
  if (!marketActivity) {
    marketActivity = [];
  }
  if (!marketActivity.includes(marketBalanceEntity.id)) {
    marketActivity.push(marketBalanceEntity.id);
    entity.marketActivity = marketActivity;
    entity.save();
  }
}

export function handleSharesBurned(event: SharesBurnedEvent): void {
  let entity = User.load(event.params.user);
  if (!entity) {
    entity = new User(event.params.user);
  }

  let marketBalanceEntity = MarketUserBalance.load(
    Bytes.fromUTF8(
      event.params.user.toHexString() + "-" + event.params.marketId.toString()
    )
  );

  if (marketBalanceEntity) {
    let contract = Markets.bind(event.address);
    let data = contract.getUserBalance(
      event.params.user,
      event.params.marketId
    );
    marketBalanceEntity.yesShares = data.yesShares;
    marketBalanceEntity.noShares = data.noShares;
    marketBalanceEntity.save();
  }
}
