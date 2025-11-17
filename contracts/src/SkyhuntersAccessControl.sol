// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

contract SkyhuntersAccessControl {
    string public symbol;
    string public name;
    address public mona;
    bool public adminControlRevoked;

    mapping(address => bool) private _admins;
    mapping(SkyhuntersLibrary.Role => SkyhuntersLibrary.TokenRequirement[])
        private _roleTokenRequirements;
    mapping(SkyhuntersLibrary.Role => uint256) private _roleThresholds;

    event AdminAdded(address indexed admin);
    event AdminRemoved(address indexed admin);
    event AdminRevoked();
    event RoleRequirementsUpdated(
        SkyhuntersLibrary.Role indexed role,
        uint256 threshold,
        uint256 tokenCount
    );

    modifier onlyAdmin() {
        if (adminControlRevoked) {
            revert SkyhuntersErrors.Unauthorized();
        }
        if (!_admins[msg.sender]) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    constructor(address _mona) {
        _admins[msg.sender] = true;
        symbol = "AC";
        name = "AccessControl";
        mona = _mona;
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
        SkyhuntersLibrary.Role role,
        address user
    ) external view returns (bool) {
        SkyhuntersLibrary.TokenRequirement[]
            memory requirements = _roleTokenRequirements[role];
        uint256 threshold = _roleThresholds[role];

        if (requirements.length == 0 || threshold == 0) {
            return false;
        }

        uint256 validTokenCount = 0;

        for (uint256 i = 0; i < requirements.length; i++) {
            SkyhuntersLibrary.TokenRequirement memory req = requirements[i];

            if (req.isNFT) {
                uint256 balance = IERC721(req.tokenAddress).balanceOf(user);
                if (balance >= req.minAmount) {
                    validTokenCount++;
                }
            } else {
                uint256 balance = IERC20(req.tokenAddress).balanceOf(user);
                if (balance >= req.minAmount) {
                    validTokenCount++;
                }
            }

            if (validTokenCount >= threshold) {
                return true;
            }
        }

        return false;
    }

    function setRoleRequirements(
        SkyhuntersLibrary.Role role,
        uint256 threshold,
        SkyhuntersLibrary.TokenRequirement[] memory tokenRequirements
    ) external onlyAdmin {
        if (threshold == 0) {
            revert SkyhuntersErrors.InvalidAmount();
        }

        if (threshold > tokenRequirements.length) {
            revert SkyhuntersErrors.InvalidAmount();
        }

        for (uint256 i = 0; i < tokenRequirements.length; i++) {
            if (tokenRequirements[i].tokenAddress == address(0)) {
                revert SkyhuntersErrors.InvalidAddress();
            }
            if (tokenRequirements[i].minAmount == 0) {
                revert SkyhuntersErrors.InvalidAmount();
            }
        }

        delete _roleTokenRequirements[role];

        for (uint256 i = 0; i < tokenRequirements.length; i++) {
            _roleTokenRequirements[role].push(tokenRequirements[i]);
        }

        _roleThresholds[role] = threshold;

        emit RoleRequirementsUpdated(role, threshold, tokenRequirements.length);
    }

    function isAdmin(address _address) public view returns (bool) {
        return _admins[_address];
    }

    function getRoleRequirements(
        SkyhuntersLibrary.Role role
    )
        external
        view
        returns (
            SkyhuntersLibrary.TokenRequirement[] memory tokenRequirements,
            uint256 threshold
        )
    {
        return (_roleTokenRequirements[role], _roleThresholds[role]);
    }

    function getRoleThreshold(
        SkyhuntersLibrary.Role role
    ) external view returns (uint256) {
        return _roleThresholds[role];
    }

    function getRoleTokens(
        SkyhuntersLibrary.Role role
    ) external view returns (SkyhuntersLibrary.TokenRequirement[] memory) {
        return _roleTokenRequirements[role];
    }

    function setMona(address _mona) public onlyAdmin {
        mona = _mona;
    }
}
