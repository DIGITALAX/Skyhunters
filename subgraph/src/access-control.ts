import {
  AdminAdded as AdminAddedEvent,
  AdminRemoved as AdminRemovedEvent,
  AdminRevoked as AdminRevokedEvent,
  RoleThresholdUpdated as RoleThresholdUpdatedEvent,
  TokenAllowlisted as TokenAllowlistedEvent,
  TokenRemovedFromAllowlist as TokenRemovedFromAllowlistEvent,
  TokenRequirementUpdated as TokenRequirementUpdatedEvent
} from "../generated/AccessControl/AccessControl"
import {
  AdminAdded,
  AdminRemoved,
  AdminRevoked,
  RoleThresholdUpdated,
  TokenAllowlisted,
  TokenRemovedFromAllowlist,
  TokenRequirementUpdated
} from "../generated/schema"

export function handleAdminAdded(event: AdminAddedEvent): void {
  let entity = new AdminAdded(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.admin = event.params.admin

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleAdminRemoved(event: AdminRemovedEvent): void {
  let entity = new AdminRemoved(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.admin = event.params.admin

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleAdminRevoked(event: AdminRevokedEvent): void {
  let entity = new AdminRevoked(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleRoleThresholdUpdated(
  event: RoleThresholdUpdatedEvent
): void {
  let entity = new RoleThresholdUpdated(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.role = event.params.role

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleTokenAllowlisted(event: TokenAllowlistedEvent): void {
  let entity = new TokenAllowlisted(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.token = event.params.token

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleTokenRemovedFromAllowlist(
  event: TokenRemovedFromAllowlistEvent
): void {
  let entity = new TokenRemovedFromAllowlist(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.token = event.params.token

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}

export function handleTokenRequirementUpdated(
  event: TokenRequirementUpdatedEvent
): void {
  let entity = new TokenRequirementUpdated(
    event.transaction.hash.concatI32(event.logIndex.toI32())
  )
  entity.token = event.params.token

  entity.blockNumber = event.block.number
  entity.blockTimestamp = event.block.timestamp
  entity.transactionHash = event.transaction.hash

  entity.save()
}
