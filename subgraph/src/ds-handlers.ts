import {
  Bytes,
  JSONValue,
  JSONValueKind,
  dataSource,
  json,
  log,
} from "@graphprotocol/graph-ts";
import { MarketMetadata, BlacklistMetadata } from "../generated/schema";

function extractString(
  value: JSONValue | null,
  fieldName: string
): string | null {
  if (!value || value.kind !== JSONValueKind.STRING) {
    return null;
  }
  let stringValue = value.toString();
  if (stringValue.includes("base64")) {
    log.warning("Skipping base64 encoded field: {}", [fieldName]);
    return null;
  }
  return stringValue;
}

export function handleMarketMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for MarketMetadata: {}", [entityId]);
    return;
  }

  let metadata = new MarketMetadata(entityId);

  let question = extractString(obj.get("question"), "question");
  if (question) metadata.question = question;
  let source = extractString(obj.get("source"), "source");
  if (source) metadata.source = source;
  let roundingMethod = extractString(
    obj.get("roundingMethod"),
    "roundingMethod"
  );
  if (roundingMethod) metadata.roundingMethod = roundingMethod;
  let failoverSource = extractString(
    obj.get("failoverSource"),
    "failoverSource"
  );
  if (failoverSource) metadata.failoverSource = failoverSource;

  metadata.save();
}

export function handleBlacklistMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for BlacklistMetadata: {}", [entityId]);
    return;
  }

  let metadata = new BlacklistMetadata(entityId);

  let reason = extractString(obj.get("reason"), "reason");
  if (reason) metadata.reason = reason;
  let comments = extractString(obj.get("comments"), "comments");
  if (comments) metadata.comments = comments;

  metadata.save();
}
