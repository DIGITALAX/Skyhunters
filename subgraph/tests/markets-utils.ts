import { newMockEvent } from "matchstick-as"
import { ethereum, BigInt, Address } from "@graphprotocol/graph-ts"
import {
  MarketCreated,
  MarketFinalized,
  OrderCancelled,
  OrderMatched,
  OrderPlaced,
  WinningsRedeemed
} from "../generated/Markets/Markets"

export function createMarketCreatedEvent(
  marketId: BigInt,
  creator: Address,
  question: string
): MarketCreated {
  let marketCreatedEvent = changetype<MarketCreated>(newMockEvent())

  marketCreatedEvent.parameters = new Array()

  marketCreatedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  marketCreatedEvent.parameters.push(
    new ethereum.EventParam("creator", ethereum.Value.fromAddress(creator))
  )
  marketCreatedEvent.parameters.push(
    new ethereum.EventParam("question", ethereum.Value.fromString(question))
  )

  return marketCreatedEvent
}

export function createMarketFinalizedEvent(
  marketId: BigInt,
  finalAnswer: BigInt
): MarketFinalized {
  let marketFinalizedEvent = changetype<MarketFinalized>(newMockEvent())

  marketFinalizedEvent.parameters = new Array()

  marketFinalizedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  marketFinalizedEvent.parameters.push(
    new ethereum.EventParam(
      "finalAnswer",
      ethereum.Value.fromUnsignedBigInt(finalAnswer)
    )
  )

  return marketFinalizedEvent
}

export function createOrderCancelledEvent(
  orderId: BigInt,
  maker: Address
): OrderCancelled {
  let orderCancelledEvent = changetype<OrderCancelled>(newMockEvent())

  orderCancelledEvent.parameters = new Array()

  orderCancelledEvent.parameters.push(
    new ethereum.EventParam(
      "orderId",
      ethereum.Value.fromUnsignedBigInt(orderId)
    )
  )
  orderCancelledEvent.parameters.push(
    new ethereum.EventParam("maker", ethereum.Value.fromAddress(maker))
  )

  return orderCancelledEvent
}

export function createOrderMatchedEvent(
  marketId: BigInt,
  orderId: BigInt,
  taker: Address,
  amountFilled: BigInt
): OrderMatched {
  let orderMatchedEvent = changetype<OrderMatched>(newMockEvent())

  orderMatchedEvent.parameters = new Array()

  orderMatchedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  orderMatchedEvent.parameters.push(
    new ethereum.EventParam(
      "orderId",
      ethereum.Value.fromUnsignedBigInt(orderId)
    )
  )
  orderMatchedEvent.parameters.push(
    new ethereum.EventParam("taker", ethereum.Value.fromAddress(taker))
  )
  orderMatchedEvent.parameters.push(
    new ethereum.EventParam(
      "amountFilled",
      ethereum.Value.fromUnsignedBigInt(amountFilled)
    )
  )

  return orderMatchedEvent
}

export function createOrderPlacedEvent(
  marketId: BigInt,
  orderId: BigInt,
  maker: Address,
  orderType: i32,
  answer: i32,
  price: BigInt,
  amount: BigInt
): OrderPlaced {
  let orderPlacedEvent = changetype<OrderPlaced>(newMockEvent())

  orderPlacedEvent.parameters = new Array()

  orderPlacedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam(
      "orderId",
      ethereum.Value.fromUnsignedBigInt(orderId)
    )
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam("maker", ethereum.Value.fromAddress(maker))
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam(
      "orderType",
      ethereum.Value.fromUnsignedBigInt(BigInt.fromI32(orderType))
    )
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam(
      "answer",
      ethereum.Value.fromUnsignedBigInt(BigInt.fromI32(answer))
    )
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam("price", ethereum.Value.fromUnsignedBigInt(price))
  )
  orderPlacedEvent.parameters.push(
    new ethereum.EventParam("amount", ethereum.Value.fromUnsignedBigInt(amount))
  )

  return orderPlacedEvent
}

export function createWinningsRedeemedEvent(
  marketId: BigInt,
  user: Address,
  amount: BigInt
): WinningsRedeemed {
  let winningsRedeemedEvent = changetype<WinningsRedeemed>(newMockEvent())

  winningsRedeemedEvent.parameters = new Array()

  winningsRedeemedEvent.parameters.push(
    new ethereum.EventParam(
      "marketId",
      ethereum.Value.fromUnsignedBigInt(marketId)
    )
  )
  winningsRedeemedEvent.parameters.push(
    new ethereum.EventParam("user", ethereum.Value.fromAddress(user))
  )
  winningsRedeemedEvent.parameters.push(
    new ethereum.EventParam("amount", ethereum.Value.fromUnsignedBigInt(amount))
  )

  return winningsRedeemedEvent
}
