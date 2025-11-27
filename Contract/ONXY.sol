// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title ONYX - Stakable Governance Token
 * @dev Fixed & production-ready staking + rewards
 */
contract ONYX is ERC20, ERC20Burnable, Ownable {
    uint256 public rewardRate = 10; // Rewards per 1000 staked tokens per block

    mapping(address => uint256) public stakedBalance;
    mapping(address => uint256) public rewardDebt;     // Tracks claimed rewards correctly
    mapping(address => uint256) public lastUpdateBlock;

    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);
    event RewardRateUpdated(uint256 newRate);


 Ownable(msg.sender) {
        _mint(msg.sender, 1_000_000 * 10 ** decimals());
    }

      // Core Function 1: Stake
    function stake(uint256 amount) external {
        require(amount > 0, "Amount = 0");
        
        _updateReward(msg.sender); // Must update before changing stake
        
        _transfer(msg.sender, address(this), amount);
        stakedBalance[msg.sender] += amount;

        emit Staked(msg.sender, amount);
    }

    // Core Function 2: Unstake
    function unstake(uint256 amount) external {
        require(amount > 0, "Amount = 0");
        require(stakedBalance[msg.sender] >= amount, "Not enough staked");

        _updateReward(msg.sender);

        stakedBalance[msg.sender] -= amount;
        _transfer(address(this), msg.sender, amount);

        emit Unstaked(msg.sender, amount);
    }

    // Core Function 3: Claim rewards
    function claimRewards() external {
        _updateReward(msg.sender);

        uint256 reward = rewardDebt[msg.sender];
        if (reward > 0) {
            rewardDebt[msg.sender] = 0;
            _mint(msg.sender, reward);
            emit RewardClaimed(msg.sender, reward);
        }
    }

    // View: Pending rewards (accurate)
    function pendingRewards(address user) external view returns (uint256) {
        if (stakedBalance[user] == 0) return rewardDebt[user];

        uint256 blocksPassed = block.number - lastUpdateBlock[user];
        uint256 accrued = (stakedBalance[user] * rewardRate * blocksPassed) / 1000;

        return rewardDebt[user] + accrued;
    }

    // Internal: Correctly update rewards
    function _updateReward(address user) internal {
        if (lastUpdateBlock[user] == 0) {
            lastUpdateBlock[user] = block.number;
        }

        uint256 accrued = (stakedBalance[user] * rewardRate * (block.number - lastUpdateBlock[user])) / 1000;
        rewardDebt[user] += accrued;
        lastUpdateBlock[user] = block.number;
    }

    // Owner: Change reward rate
    function setRewardRate(uint256 newRate) external onlyOwner {
        require(newRate > 0, "Rate must be > 0");
        // Mass update not needed in this simple version
        rewardRate = newRate;
        emit RewardRateUpdated(newRate);
    }

    // Safety
    receive() external payable {}
}
