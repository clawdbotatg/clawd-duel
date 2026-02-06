// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDDuel.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDDuelTest is Test {
    CLAWDDuel public duel;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant WAGER = 5000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        duel = new CLAWDDuel(address(clawd));
        clawd.transfer(alice, 1e24);
        clawd.transfer(bob, 1e24);
        vm.prank(alice); clawd.approve(address(duel), type(uint256).max);
        vm.prank(bob); clawd.approve(address(duel), type(uint256).max);
        vm.roll(100);
    }

    function test_Challenge() public {
        vm.prank(alice); uint256 id = duel.challenge(bob, WAGER);
        assertEq(id, 0);
        (address c,,,, bool active) = duel.duels(0);
        assertEq(c, alice);
        assertTrue(active);
    }

    function test_Accept() public {
        vm.prank(alice); duel.challenge(bob, WAGER);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(bob); duel.accept(0);
        assertEq(duel.totalDuels(), 1);
        assertEq(clawd.balanceOf(DEAD), deadBefore + WAGER * 2 * 5 / 100);
    }

    function test_Cancel() public {
        uint256 aliceBefore = clawd.balanceOf(alice);
        vm.prank(alice); duel.challenge(bob, WAGER);
        vm.prank(alice); duel.cancel(0);
        assertEq(clawd.balanceOf(alice), aliceBefore);
    }

    function test_RevertWrongOpponent() public {
        vm.prank(alice); duel.challenge(bob, WAGER);
        vm.prank(alice);
        vm.expectRevert(bytes("Not opponent"));
        duel.accept(0);
    }

    function test_RevertSelfChallenge() public {
        vm.prank(alice);
        vm.expectRevert(bytes("Invalid opponent"));
        duel.challenge(alice, WAGER);
    }

    function test_Stats() public {
        vm.prank(alice); duel.challenge(bob, WAGER);
        vm.prank(bob); duel.accept(0);
        assertEq(duel.totalDuels(), 1);
        assertEq(duel.totalBurned(), WAGER * 2 * 5 / 100);
    }
}
