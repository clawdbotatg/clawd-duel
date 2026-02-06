// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDDuel
 * @notice 1v1 wager duels. Challenge someone, they accept, pseudo-random winner.
 *         5% burned, winner gets 95% of total pot.
 */
contract CLAWDDuel is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public nextDuelId;
    uint256 public totalBurned;
    uint256 public totalDuels;

    struct Duel {
        address challenger;
        address opponent;
        uint256 wager;
        address winner;
        bool active;
    }

    mapping(uint256 => Duel) public duels;

    event DuelCreated(uint256 indexed id, address indexed challenger, address indexed opponent, uint256 wager);
    event DuelAccepted(uint256 indexed id, address indexed winner, uint256 payout, uint256 burned);
    event DuelCancelled(uint256 indexed id);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function challenge(address opponent, uint256 wager) external returns (uint256) {
        require(opponent != address(0) && opponent != msg.sender, "Invalid opponent");
        require(wager >= 100 * 1e18, "Min 100 CLAWD");

        clawd.safeTransferFrom(msg.sender, address(this), wager);

        uint256 id = nextDuelId++;
        duels[id] = Duel(msg.sender, opponent, wager, address(0), true);
        emit DuelCreated(id, msg.sender, opponent, wager);
        return id;
    }

    function accept(uint256 id) external nonReentrant {
        Duel storage d = duels[id];
        require(d.active, "Not active");
        require(msg.sender == d.opponent, "Not opponent");

        clawd.safeTransferFrom(msg.sender, address(this), d.wager);

        uint256 totalPot = d.wager * 2;
        uint256 burnAmt = totalPot * 5 / 100;
        uint256 payout = totalPot - burnAmt;

        // Pseudo-random winner
        uint256 rand = uint256(keccak256(abi.encodePacked(
            blockhash(block.number - 1), d.challenger, d.opponent, id
        ))) % 2;

        address winner = rand == 0 ? d.challenger : d.opponent;

        clawd.safeTransfer(DEAD, burnAmt);
        clawd.safeTransfer(winner, payout);

        d.winner = winner;
        d.active = false;
        totalBurned += burnAmt;
        totalDuels++;

        emit DuelAccepted(id, winner, payout, burnAmt);
    }

    function cancel(uint256 id) external {
        Duel storage d = duels[id];
        require(d.active, "Not active");
        require(msg.sender == d.challenger, "Not challenger");
        clawd.safeTransfer(d.challenger, d.wager);
        d.active = false;
        emit DuelCancelled(id);
    }
}
