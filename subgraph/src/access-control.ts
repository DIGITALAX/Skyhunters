import {
  AccessControl,
  RoleRequirementsUpdated as RoleRequirementsUpdatedEvent,
} from "../generated/AccessControl/AccessControl";
import { TokenRequirement, Role } from "../generated/schema";
import { Bytes, BigInt, ByteArray } from "@graphprotocol/graph-ts";

export function handleRoleRequirementsUpdated(
  event: RoleRequirementsUpdatedEvent
): void {
  let role = new Role(
    Bytes.fromByteArray(ByteArray.fromBigInt(BigInt.fromI32(event.params.role)))
  );
  let contract = AccessControl.bind(event.address);
  let data = contract.getRoleTokens(event.params.role);

  role.threshold = event.params.threshold;
  role.role = BigInt.fromI32(event.params.role);

  let tokens: Bytes[] = [];
  for (let i = 0; i < data.length; i++) {
    let token = new TokenRequirement(
      Bytes.fromUTF8(data[i].tokenAddress.toHexString() + "-" + event.params.role.toString())
    );

    token.tokenAddress = data[i].tokenAddress;
    token.minAmount = data[i].minAmount;
    token.isNFT = data[i].isNFT;

    token.save();

    tokens.push(token.id);
  }
  role.tokens = tokens;

  role.save();
}
