// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Native Crowdfunding
/// @author Gabriel Rosa (https://github.com/gabehellz)
/// @notice This is a basic crowdfunding contract for receiving native tokens.
/// After the timestamp `timeLimit` or balance `amountLimit` is reached, the crowdfund ends.
contract NativeCrowdfund is Ownable {
    /// @dev The timestamp of when the crowdfund will automatically end.
    uint256 public immutable timeLimit;

    /// @dev The amount of native tokens necessary to end the crowdfund.
    uint256 public immutable amountLimit;

    /// @dev Keeping track of the native tokens balance here because `address(this).balance >= amountLimit` is `true` when the contract balance goes from 0 to `amountLimit` in a single transaction.
    uint256 public received;

    /// @dev Mapping to keep track of how much someone contributed.
    mapping(address => uint256) public contributions;

    /// @dev Emitted when someone contributes to the crowdfund.
    event Contribution(address indexed contributor, uint256 indexed amount);

    /// @dev Used in functions where the crowdfund must be still running.
    /// Thrown when the crowdfund has ended.
    error Ended();

    /// @dev Used in functions where the crowdfund must not be active.
    /// Thrown when the crowdfund is still running.
    error StillActive();

    /// @dev Thrown when someone tries to contribute 0 native tokens.
    error InvalidAmount();

    /// @dev Thrown when the transfer of funds from the contract to the target has failed.
    error WithdrawFailed();

    /// @dev Constructor used to initiate the crowdfunding contract.
    /// @param owner_ Address of the owner of this contract.
    /// @param timeLimit_ Timestamp of when the crowdfund will stop, counting from now.
    /// @param amountLimit_ Amount of native tokens necessary to end the crowdfund.
    constructor(address owner_, uint256 timeLimit_, uint256 amountLimit_) Ownable(owner_) {
        timeLimit = block.timestamp + timeLimit_;
        amountLimit = amountLimit_;
    }

    /// @dev Used to make functions only executable when the crowdfund is still active.
    modifier whenStillActive() {
        if (!active()) revert Ended();
        _;
    }

    /// @dev Used to make functions only executable when the crowdfund has ended.
    modifier whenNotActive() {
        if (active()) revert StillActive();
        _;
    }

    /// @dev Needed to receive native tokens.
    receive() external payable {
        contribute();
    }

    /// @dev This allows the owner to withdraw the contract funds.
    function withdraw() external onlyOwner whenNotActive {
        uint256 amount = address(this).balance;
        // slither-disable-next-line low-level-calls
        (bool success,) = msg.sender.call{value: amount}("");
        if (!success) revert WithdrawFailed();
    }

    /// @dev Contribute to the crowdfund using native tokens.
    function contribute() public payable whenStillActive {
        if (msg.value == 0) revert InvalidAmount();
        if (msg.value > remaining()) revert InvalidAmount();
        received += msg.value;
        contributions[msg.sender] += msg.value;
        emit Contribution(msg.sender, msg.value);
    }

    /// @dev Checks if the crowdfund is still active.
    /// @return If the crowdfund is still active or no.
    function active() public view returns (bool) {
        // slither-disable-next-line timestamp
        if (block.timestamp >= timeLimit) return false;
        if (received >= amountLimit) return false;
        return true;
    }

    function remaining() public view returns (uint256) {
        return amountLimit - received;
    }
}
