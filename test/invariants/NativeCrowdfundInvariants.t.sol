// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {StdInvariant} from "forge-std/StdInvariant.sol";
import {Test} from "forge-std/Test.sol";
import {NativeCrowdfund} from "../../src/NativeCrowdfund.sol";
import {NativeCrowdfundHandler} from "./NativeCrowdfundHandler.t.sol";

contract NativeCrowdfundInvariants is StdInvariant, Test {
    uint256 public constant DURATION = 90 days;
    uint256 public constant AMOUNT = 360 ether;

    NativeCrowdfund public crowdFund;
    NativeCrowdfundHandler public handler;

    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");
    address public charlie = makeAddr("charlie");
    address public owner = makeAddr("owner");

    function setUp() public {
        crowdFund = new NativeCrowdfund(owner, DURATION, AMOUNT);
        handler = new NativeCrowdfundHandler(crowdFund, DURATION, AMOUNT);
        targetSender(alice);
        targetSender(bob);
        targetSender(charlie);
        targetSender(owner);
        targetContract(address(handler));
    }

    function invariant_ContractBalanceCannotSurpassAmountLimit() public view {
        assertGe(AMOUNT, address(crowdFund).balance);
        assertGe(AMOUNT, crowdFund.received());
    }
}
