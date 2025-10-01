// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

contract SkyhuntersAccessControl {
    string public symbol;
    string public name;
    bool public adminControlRevoked;

    mapping(address => bool) private _admins;
    mapping(address => SkyhuntersLibrary.TokenRequirement)
        private _tokenRequirements;
    mapping(SkyhuntersLibrary.Role => uint256) private _roleThresholds;
    address[] private _allowedTokens;

    event AdminAdded(address indexed admin);
    event AdminRemoved(address indexed admin);
    event AdminRevoked();
    event TokenAllowlisted(address token);
    event TokenRemovedFromAllowlist(address token);
    event TokenRequirementUpdated(address token);
    event RoleThresholdUpdated(SkyhuntersLibrary.Role role);

    modifier onlyAdmin() {
        if (adminControlRevoked) {
            revert SkyhuntersErrors.Unauthorized();
        }
        if (!_admins[msg.sender]) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    constructor() {
        _admins[msg.sender] = true;
        symbol = "AC";
        name = "AccessControl";
        _roleThresholds[SkyhuntersLibrary.Role.CREATOR] = 1;
        _roleThresholds[SkyhuntersLibrary.Role.PROPOSER] = 1;
        _roleThresholds[SkyhuntersLibrary.Role.BLACKLISTER] = 1;
        _roleThresholds[SkyhuntersLibrary.Role.COUNCIL] = 1;
    }

    function addAdmin(address admin) external onlyAdmin {
        if (_admins[admin]) {
            revert SkyhuntersErrors.AlreadyExists();
        }
        _admins[admin] = true;
        emit AdminAdded(admin);
    }

    function removeAdmin(address admin) external onlyAdmin {
        if (admin == msg.sender) {
            revert SkyhuntersErrors.CantRemoveSelf();
        }
        if (!_admins[admin]) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _admins[admin] = false;
        emit AdminRemoved(admin);
    }

    function revokeAdminControl() external onlyAdmin {
        adminControlRevoked = true;
        emit AdminRevoked();
    }

    function hasRole(
        address user,
        SkyhuntersLibrary.Role role
    ) external view returns (bool) {
        uint256 totalValue = 0;

        for (uint256 i = 0; i < _allowedTokens.length; i++) {
            address token = _allowedTokens[i];
            SkyhuntersLibrary.TokenRequirement memory req = _tokenRequirements[
                token
            ];

            if (!req.isActive) continue;

            if (req.isNFT) {
                uint256 balance = IERC721(token).balanceOf(user);
                if (balance >= req.minAmount) {
                    totalValue += 1;
                }
            } else {
                uint256 balance = IERC20(token).balanceOf(user);
                if (balance >= req.minAmount) {
                    totalValue += 1;
                }
            }

            if (totalValue >= _roleThresholds[role]) {
                return true;
            }
        }

        return false;
    }

    function setTokenRequirement(
        address token,
        uint256 minAmount,
        bool isNFT
    ) external onlyAdmin {
        if (minAmount == 0) {
            revert SkyhuntersErrors.InvalidAmount();
        }

        if (token == address(0)) {
            revert SkyhuntersErrors.InvalidAddress();
        }

        if (!_tokenRequirements[token].isActive) {
            _allowedTokens.push(token);
            emit TokenAllowlisted(token);
        }

        _tokenRequirements[token] = SkyhuntersLibrary.TokenRequirement({
            minAmount: minAmount,
            isNFT: isNFT,
            isActive: true
        });

        emit TokenRequirementUpdated(token);
    }

    function setRoleThreshold(
        SkyhuntersLibrary.Role role,
        uint256 threshold
    ) external onlyAdmin {
        if (threshold == 0) {
            revert SkyhuntersErrors.InvalidAmount();
        }
        _roleThresholds[role] = threshold;
        emit RoleThresholdUpdated(role);
    }

    function removeToken(address token) external onlyAdmin {
        if (!_tokenRequirements[token].isActive) {
            revert SkyhuntersErrors.InvalidToken();
        }

        _tokenRequirements[token].isActive = false;

        for (uint256 i = 0; i < _allowedTokens.length; i++) {
            if (_allowedTokens[i] == token) {
                _allowedTokens[i] = _allowedTokens[_allowedTokens.length - 1];
                _allowedTokens.pop();
                break;
            }
        }

        emit TokenRemovedFromAllowlist(token);
    }

    function isAdmin(address _address) public view returns (bool) {
        return _admins[_address];
    }

    function getTokenRequirements(
        address token
    ) external view returns (SkyhuntersLibrary.TokenRequirement memory) {
        return _tokenRequirements[token];
    }

    function getRoleThreshold(
        SkyhuntersLibrary.Role role
    ) external view returns (uint256) {
        return _roleThresholds[role];
    }

    function getAllowedTokens() external view returns (address[] memory) {
        return _allowedTokens;
    }
}
