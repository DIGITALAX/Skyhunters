import {
  assert,
  describe,
  test,
  clearStore,
  beforeAll,
  afterAll
} from "matchstick-as/assembly/index"
import { BigInt, Address } from "@graphprotocol/graph-ts"
import { BlacklistExecuted } from "../generated/schema"
import { BlacklistExecuted as BlacklistExecutedEvent } from "../generated/Council/Council"
import { handleBlacklistExecuted } from "../src/council"
import { createBlacklistExecutedEvent } from "./council-utils"

// Tests structure (matchstick-as >=0.5.0)
// https://thegraph.com/docs/en/developer/matchstick/#tests-structure-0-5-0

describe("Describe entity assertions", () => {
  beforeAll(() => {
    let voteId = BigInt.fromI32(234)
    let marketId = BigInt.fromI32(234)
    let blacklistAction = "boolean Not implemented"
    let passed = "boolean Not implemented"
    let newBlacklistExecutedEvent = createBlacklistExecutedEvent(
      voteId,
      marketId,
      blacklistAction,
      passed
    )
    handleBlacklistExecuted(newBlacklistExecutedEvent)
  })

  afterAll(() => {
    clearStore()
  })

  // For more test scenarios, see:
  // https://thegraph.com/docs/en/developer/matchstick/#write-a-unit-test

  test("BlacklistExecuted created and stored", () => {
    assert.entityCount("BlacklistExecuted", 1)

    // 0xa16081f360e3847006db660bae1c6d1b2e17ec2a is the default address used in newMockEvent() function
    assert.fieldEquals(
      "BlacklistExecuted",
      "0xa16081f360e3847006db660bae1c6d1b2e17ec2a-1",
      "voteId",
      "234"
    )
    assert.fieldEquals(
      "BlacklistExecuted",
      "0xa16081f360e3847006db660bae1c6d1b2e17ec2a-1",
      "marketId",
      "234"
    )
    assert.fieldEquals(
      "BlacklistExecuted",
      "0xa16081f360e3847006db660bae1c6d1b2e17ec2a-1",
      "blacklistAction",
      "boolean Not implemented"
    )
    assert.fieldEquals(
      "BlacklistExecuted",
      "0xa16081f360e3847006db660bae1c6d1b2e17ec2a-1",
      "passed",
      "boolean Not implemented"
    )

    // More assert options:
    // https://thegraph.com/docs/en/developer/matchstick/#asserts
  })
})
