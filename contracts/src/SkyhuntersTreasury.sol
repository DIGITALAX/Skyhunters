// SPDX-License-Identifier: UNLICENSE
pragma solidity ^0.8.28;

import "./SkyhuntersAccessControl.sol";
import "./SkyhuntersErrors.sol";
import "./SkyhuntersLibrary.sol";


contract SkyhuntersTreasury {
    SkyhuntersAccessControl public accessControl;
    IERC20 public monaToken;
    uint256 private _totalFeesCollected;
    uint256 private _totalSlashedFunds;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert SkyhuntersErrors.Unauthorized();
        }
        _;
    }

    event FeesReceived(address indexed from, uint256 amount);
    event SlashedFundsReceived(address indexed from, uint256 amount);
    event Withdrawal(address indexed to, uint256 amount);

    constructor(
        address _accessControl,
        address _monaToken
    ) {
        accessControl = SkyhuntersAccessControl(_accessControl);
        monaToken = IERC20(_monaToken);
    }

    function receiveFees(uint256 amount) external {
        monaToken.transferFrom(msg.sender, address(this), amount);
        _totalFeesCollected += amount;
        emit FeesReceived(msg.sender, amount);
    }

    function receiveSlashedFunds(uint256 amount) external {
        monaToken.transferFrom(msg.sender, address(this), amount);
        _totalSlashedFunds += amount;
        emit SlashedFundsReceived(msg.sender, amount);
    }


    function withdraw(address to, uint256 amount) external onlyAdmin {
        if (to == address(0)) revert SkyhuntersErrors.InvalidAddress();
        if (amount == 0) revert SkyhuntersErrors.InvalidAmount();

        uint256 balance = monaToken.balanceOf(address(this));
        if (amount > balance) revert SkyhuntersErrors.InsufficientBalance();

        monaToken.transfer(to, amount);
        emit Withdrawal(to, amount);
    }


    function emergencyWithdraw(
        address token,
        address to,
        uint256 amount
    ) external onlyAdmin {
        if (to == address(0)) revert SkyhuntersErrors.InvalidAddress();

        if (token == address(0)) {
            if (amount > address(this).balance)
                revert SkyhuntersErrors.InsufficientBalance();
            (bool success, ) = payable(to).call{value: amount}("");
            if (!success) revert SkyhuntersErrors.InvalidAmount();
        } else {
            IERC20(token).transfer(to, amount);
        }
    }

    function setAccessControls(address _accessControl) public onlyAdmin {
        accessControl = SkyhuntersAccessControl(_accessControl);
    }

    function getBalance() external view returns (uint256) {
        return monaToken.balanceOf(address(this));
    }

    function getTotalFeesCollected() external view returns (uint256) {
        return _totalFeesCollected;
    }

    function getTotalSlashedFunds() external view returns (uint256) {
        return _totalSlashedFunds;
    }



}
