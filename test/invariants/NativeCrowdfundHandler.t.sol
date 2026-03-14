// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Test} from "forge-std/Test.sol";
import {NativeCrowdfund} from "../../src/NativeCrowdfund.sol";

contract NativeCrowdfundHandler is Test {
    uint256 public immutable amountLimit;
    uint256 public immutable timeLimit;

    NativeCrowdfund public crowdFund;

    constructor(NativeCrowdfund crowdFund_, uint256 amountLimit_, uint256 timeLimit_) {
        crowdFund = crowdFund_;
        amountLimit = amountLimit_;
        timeLimit = timeLimit_;
    }

    function contribute(uint256 amount) public {
        amount = bound(amount, 1, amountLimit);
        if (!crowdFund.active()) return;

        uint256 balanceBefore = address(crowdFund).balance;

        hoax(msg.sender, amount);
        crowdFund.contribute{value: amount}();

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
    }

    function contributeDirectly(uint256 amount) public {
        amount = bound(amount, 1, amountLimit);
        if (!crowdFund.active()) return;

        uint256 balanceBefore = address(crowdFund).balance;

        hoax(msg.sender, amount);
        (bool success,) = address(crowdFund).call{value: amount}("");
        if (!success) return;

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
    }

    function tryWithdraw() public {
        if (crowdFund.active()) return;

        uint256 balanceBefore = address(crowdFund).balance;

        vm.startPrank(crowdFund.owner());
        crowdFund.withdraw();

        uint256 balance = address(crowdFund).balance;
        assertGt(balanceBefore, balance);
    }
}
