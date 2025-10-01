import { newMockEvent } from "matchstick-as"
import { ethereum, Address } from "@graphprotocol/graph-ts"
import {
  AdminAdded,
  AdminRemoved,
  AdminRevoked,
  RoleThresholdUpdated,
  TokenAllowlisted,
  TokenRemovedFromAllowlist,
  TokenRequirementUpdated
} from "../generated/AccessControl/AccessControl"

export function createAdminAddedEvent(admin: Address): AdminAdded {
  let adminAddedEvent = changetype<AdminAdded>(newMockEvent())

  adminAddedEvent.parameters = new Array()

  adminAddedEvent.parameters.push(
    new ethereum.EventParam("admin", ethereum.Value.fromAddress(admin))
  )

  return adminAddedEvent
}

export function createAdminRemovedEvent(admin: Address): AdminRemoved {
  let adminRemovedEvent = changetype<AdminRemoved>(newMockEvent())

  adminRemovedEvent.parameters = new Array()

  adminRemovedEvent.parameters.push(
    new ethereum.EventParam("admin", ethereum.Value.fromAddress(admin))
  )

  return adminRemovedEvent
}

export function createAdminRevokedEvent(): AdminRevoked {
  let adminRevokedEvent = changetype<AdminRevoked>(newMockEvent())

  adminRevokedEvent.parameters = new Array()

  return adminRevokedEvent
}

export function createRoleThresholdUpdatedEvent(
  role: i32
): RoleThresholdUpdated {
  let roleThresholdUpdatedEvent =
    changetype<RoleThresholdUpdated>(newMockEvent())

  roleThresholdUpdatedEvent.parameters = new Array()

  roleThresholdUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "role",
      ethereum.Value.fromUnsignedBigInt(BigInt.fromI32(role))
    )
  )

  return roleThresholdUpdatedEvent
}

export function createTokenAllowlistedEvent(token: Address): TokenAllowlisted {
  let tokenAllowlistedEvent = changetype<TokenAllowlisted>(newMockEvent())

  tokenAllowlistedEvent.parameters = new Array()

  tokenAllowlistedEvent.parameters.push(
    new ethereum.EventParam("token", ethereum.Value.fromAddress(token))
  )

  return tokenAllowlistedEvent
}

export function createTokenRemovedFromAllowlistEvent(
  token: Address
): TokenRemovedFromAllowlist {
  let tokenRemovedFromAllowlistEvent =
    changetype<TokenRemovedFromAllowlist>(newMockEvent())

  tokenRemovedFromAllowlistEvent.parameters = new Array()

  tokenRemovedFromAllowlistEvent.parameters.push(
    new ethereum.EventParam("token", ethereum.Value.fromAddress(token))
  )

  return tokenRemovedFromAllowlistEvent
}

export function createTokenRequirementUpdatedEvent(
  token: Address
): TokenRequirementUpdated {
  let tokenRequirementUpdatedEvent =
    changetype<TokenRequirementUpdated>(newMockEvent())

  tokenRequirementUpdatedEvent.parameters = new Array()

  tokenRequirementUpdatedEvent.parameters.push(
    new ethereum.EventParam("token", ethereum.Value.fromAddress(token))
  )

  return tokenRequirementUpdatedEvent
}
