// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Test} from "forge-std/Test.sol";
import {NativeCrowdfund} from "../src/NativeCrowdfund.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract NativeCrowdfundTest is Test {
    uint256 public constant DURATION = 7 days;
    uint256 public constant AMOUNT = 10 ether;

    NativeCrowdfund public crowdFund;

    address public alice = makeAddr("alice");
    address public owner = makeAddr("owner");

    function setUp() public {
        crowdFund = new NativeCrowdfund(owner, DURATION, AMOUNT);
    }

    function test_active() public view {
        assert(crowdFund.active());
    }

    function test_active__NotActiveByTimeLimit() public {
        vm.warp(crowdFund.timeLimit());
        assert(!crowdFund.active());
    }

    function test_active__NotActiveByAmountLimit() public {
        (bool success,) = address(crowdFund).call{value: AMOUNT}("");
        assert(success);
        assertEq(crowdFund.remaining(), 0);
        assert(!crowdFund.active());
    }

    function test_active__NotActiveByTimeAndAmountLimit() public {
        vm.warp(crowdFund.timeLimit());
        vm.deal(address(crowdFund), crowdFund.amountLimit());
        assert(!crowdFund.active());
    }

    function test_contribute() public {
        uint256 amount = 5 ether;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        crowdFund.contribute{value: amount}();

        uint256 contributions = crowdFund.contributions(alice);
        assertEq(contributions, amount);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
        assertEq(crowdFund.remaining(), AMOUNT - amount);
    }

    function test_contribute__InvalidAmountWithZero() public {
        uint256 amount = 0;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, 5 ether);
        vm.expectRevert(NativeCrowdfund.InvalidAmount.selector);
        crowdFund.contribute{value: amount}();
        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function test_contribute__InvalidAmountWithLimitSurpassed() public {
        uint256 amount = AMOUNT + 1;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        vm.expectRevert(NativeCrowdfund.InvalidAmount.selector);
        crowdFund.contribute{value: amount}();
        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function test_contribute__WhenNotActive() public {
        vm.warp(crowdFund.timeLimit());

        uint256 amount = 5 ether;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        vm.expectRevert(NativeCrowdfund.Ended.selector);
        crowdFund.contribute{value: amount}();
        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function testFuzz_contribute(uint256 amount) public {
        amount = bound(amount, 1, AMOUNT);
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        crowdFund.contribute{value: amount}();

        uint256 contributions = crowdFund.contributions(alice);
        assertEq(contributions, amount);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
        assertEq(crowdFund.remaining(), AMOUNT - amount);
    }

    function test_receiveContribute() public {
        uint256 amount = 5 ether;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        (bool success,) = address(crowdFund).call{value: amount}("");
        assert(success);

        uint256 contributions = crowdFund.contributions(alice);
        assertEq(contributions, amount);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
        assertEq(crowdFund.remaining(), AMOUNT - amount);
    }

    function test_receiveContribute__InvalidAmountWithZero() public {
        uint256 amount = 0;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, 5 ether);
        vm.expectRevert(NativeCrowdfund.InvalidAmount.selector);
        (bool success,) = address(crowdFund).call{value: amount}("");
        assert(success);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function test_receiveContribute__InvalidAmountWithLimitSurpassed() public {
        uint256 amount = AMOUNT + 1;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        vm.expectRevert(NativeCrowdfund.InvalidAmount.selector);
        (bool success,) = address(crowdFund).call{value: amount}("");
        assert(success);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function test_receiveContribute__WhenNotActive() public {
        vm.warp(crowdFund.timeLimit());

        uint256 amount = 5 ether;
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        vm.expectRevert(NativeCrowdfund.Ended.selector);
        (bool success,) = address(crowdFund).call{value: amount}("");
        assert(success);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance, balanceBefore);
        assertEq(crowdFund.remaining(), AMOUNT);
    }

    function testFuzz_receiveContribute(uint256 amount) public {
        amount = bound(amount, 1, AMOUNT);
        uint256 balanceBefore = address(crowdFund).balance;

        hoax(alice, amount);
        (bool success,) = address(crowdFund).call{value: amount}("");
        assert(success);

        uint256 contributions = crowdFund.contributions(alice);
        assertEq(contributions, amount);

        uint256 balance = address(crowdFund).balance;
        assertEq(balance - balanceBefore, amount);
        assertEq(crowdFund.remaining(), AMOUNT - amount);
    }

    function test_withdraw() public {
        test_contribute();

        uint256 balanceBefore = address(crowdFund).balance;
        vm.warp(crowdFund.timeLimit());

        vm.prank(owner);
        crowdFund.withdraw();

        uint256 balance = address(crowdFund).balance;
        assertGt(balanceBefore, balance);
        assertEq(owner.balance, balanceBefore);
        assertEq(balance, 0);
    }

    function test_withdraw__OwnableUnauthorizedAccount() public {
        test_contribute();

        uint256 balanceBefore = address(crowdFund).balance;
        vm.warp(crowdFund.timeLimit());

        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        crowdFund.withdraw();

        uint256 balance = address(crowdFund).balance;
        assertEq(balanceBefore, balance);
    }

    function test_withdraw__WhenStillActive() public {
        test_contribute();

        uint256 balanceBefore = address(crowdFund).balance;

        vm.prank(owner);
        vm.expectRevert(NativeCrowdfund.StillActive.selector);
        crowdFund.withdraw();

        uint256 balance = address(crowdFund).balance;
        assertEq(balanceBefore, balance);
    }

    function test_withdraw__WithdrawFailed() public {
        test_contribute();

        uint256 balanceBefore = address(crowdFund).balance;
        vm.warp(crowdFund.timeLimit());

        vm.prank(owner);
        crowdFund.transferOwnership(address(this));

        vm.prank(address(this));
        vm.expectRevert(NativeCrowdfund.WithdrawFailed.selector);
        crowdFund.withdraw();

        uint256 balance = address(crowdFund).balance;
        assertEq(balanceBefore, balance);
    }
}
