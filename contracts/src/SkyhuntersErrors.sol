// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

contract SkyhuntersErrors {
    error Unauthorized();
    error AlreadyExists();
    error CantRemoveSelf();
    error InvalidToken();
    error InvalidAmount();
    error InvalidAddress();
    error InsufficientBalance();
    error MarketExpired();
    error MarketNotExpired();
    error MarketFinalized();
    error InvalidResolution();
    error DisputeWindowClosed();
    error CouncilWindowClosed();
    error AlreadyDisputed();
    error ProposalNotReady();
    error NoProposal();
    error BondNotFound();
    error ProposalExpired();
    error BondAlreadySlashed();
}
