//SPDX-License-Identifier: MIT

pragma solidity <=0.8.21;

import {Test} from "forge-std/Test.sol";
import {DeployLottery} from "script/DeployLottery.s.sol";
import {Lottery} from "src/Lottery.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {Vm} from "forge-std/Vm.sol";
import {VRFCoordinatorV2_5Mock} from "lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {CodeConstants} from "script/HelperConfig.s.sol";

contract LotteryTest is CodeConstants, Test {
    Lottery public lottery;
    HelperConfig public helperConfig;

    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint256 subscriptionId; 
    uint32 callBackGasLimit;        

    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_PLAYER_BALACE = 10 ether;

    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed winner);

    function setUp() external {
        DeployLottery deployer = new DeployLottery();
        (lottery, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
        entranceFee = config.entranceFee;
        interval = config.interval;
        vrfCoordinator = config.vrfCoordinator;
        gasLane = config.gasLane;
        callBackGasLimit = config.callBackGasLimit;
        subscriptionId = config.subscriptionId;

        vm.deal(PLAYER, STARTING_PLAYER_BALACE);
    }

    function testLotteryInitializesInOpenState() public view {
        assert(lottery.getLotteryState() == Lottery.LotteryState.OPEN);
    }

    function testLotteryRevertsWhenYouDontPayEnough() public {
        //Arrange
        vm.prank(PLAYER);
        //Account
        vm.expectRevert(Lottery.Raffle_SendMoreToEnterRaffle.selector);
        lottery.enterRaffle();
        //Assert
    }

    function testFuzz_LotteryRevertsWhenYouDontPayEnough(uint256 randomAmount) public {
        // Arrange
        vm.assume(randomAmount < entranceFee);

        vm.deal(PLAYER, randomAmount);

        // Act / Assert
        vm.expectRevert(Lottery.Raffle_SendMoreToEnterRaffle.selector);
        vm.prank(PLAYER);
        lottery.enterRaffle{value: randomAmount}();
    }

    

    function testLotteryRecordsPlayersWhenTheyEnter() public {
        //Arrange
        vm.prank(PLAYER);
        //Act
        lottery.enterRaffle{value: entranceFee}();
        //Assert
        address playerRecorded = lottery.getPlayer(0);
        assert(playerRecorded == PLAYER);
    }

    function testEnteringRaffleEmitsEvent() public {
        //Arrange
        vm.prank(PLAYER);
        //Act
        vm.expectEmit(true, false, false, false, address(lottery));
        emit RaffleEntered(PLAYER); 
        //Assert
        lottery.enterRaffle{value: entranceFee}();
    }

    function testDontAllowPlayersToEnterWhileRaffleIsCalculating() public {
        //Arrange
        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number +1);
        lottery.performUpkeep(""); ///<- anything wrong
        //Act / Assert
        vm.expectRevert(Lottery.Raffle__NotOpen.selector);
        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();
    }

    function testFuzz_DontAllowPlayersToEnterWhileRaffleIsCalculating (address randomPlayer) public {
        // Arrange
        vm.assume(randomPlayer != address(0));

        vm.deal(randomPlayer, 10 ether);

        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();

        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        lottery.performUpkeep("");

        // Act / Assert
        vm.expectRevert(Lottery.Raffle__NotOpen.selector);
        vm.prank(randomPlayer);
        lottery.enterRaffle{value: entranceFee}();
    }

    function testCheckUpkeepReturnsFalseIfItHasNoBalance() public {
        //Arrange
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number +1);

        //Act
        (bool upkeepNeeded, ) = lottery.checkUpkeep("");

        //Assert
        assert(!upkeepNeeded);
    }

    function testCheckUpkeepReturnsFalseIfRaffleIsntOpen() public {
        //Arrange
        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number +1);
        lottery.performUpkeep(""); ///<- anything wrong
        //Act 
        (bool upkeepNeeded,) = lottery.checkUpkeep("");

        //assert
        assert(!upkeepNeeded);
    }

    //// PERFORM UPKEEP ////

    function testPerformUpkeepCanOnlyRunIfCheckUpkeepIsTrue() public {
        // Arrange
        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number +1);

        // Act / Assert
        lottery.performUpkeep("");
    }

    function testPerformUpkeepRevertsItCheckUpkeepIsFalse() public {
        // Arrange
        uint256 currentBalance = 0;
        uint256 numPlayers = 0;
        Lottery.LotteryState rState = lottery.getLotteryState();

        vm.prank(PLAYER);
        lottery.enterRaffle{value: entranceFee}();
        currentBalance = address(lottery).balance;
        numPlayers = 1;


        // Act / Assert
        vm.expectRevert(
            abi.encodeWithSelector(Lottery.Raffle__UpkeepNotNeeded.selector, currentBalance,
            numPlayers, rState)
        );
        lottery.performUpkeep("");

    }

    modifier lotteryEntered() {
        vm.prank(PLAYER);
        lottery.enterRaffle{value:entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        _;
    }

    // I sould get data from emitted in our tests (events)
    function testPerformUpkeepUpdatesRaffleStateAndEmitsRequestId() public lotteryEntered {
        //Arrange
        

        //Act
        vm.recordLogs();
        lottery.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[0].topics[1];

        //Assert
        Lottery.LotteryState lotteryState = lottery.getLotteryState();
        assert(uint256(requestId) > 0);
        assert(uint256(lotteryState) ==1);
    }

    //// FULFILLRANDOMWORDS ////

    modifier skipFork() {
        if(block.chainid != LOCAL_CHAIN_ID) {
            return;
        }
        _;
    }

    function testFulfillrandomWordsCanOnlyBeCalledAfterPerformUpkeep(uint256 randomRequestId) public lotteryEntered skipFork {
        // Arrange / Act / Asset
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(randomRequestId, address(lottery));
    }

    function testFulfillrandomWordsPicksAWinnerResetsAndSendsMoney() public lotteryEntered skipFork {
        // Arrange
        uint256 additionalEnterants = 3; // 4 total
        uint256 startingIndex = 1;
        address expectedWinner = address(1);

        for (uint256 i = startingIndex; i < startingIndex + additionalEnterants; i++) {
            address newPlayer = address(uint160(i));
            hoax(newPlayer, 1 ether);
            lottery.enterRaffle{value: entranceFee}();
        }

        uint256 startingTimeStamp = lottery.getLastTimeStamp();
        uint256 winnerStartingBalance = expectedWinner.balance;

        // Act
        vm.recordLogs();
        lottery.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(lottery));

        //assert
        address recentWinner = lottery.getRecentWinner();
        Lottery.LotteryState lotteryState = lottery.getLotteryState();
        uint256 winnerBalance = recentWinner.balance;
        uint256 endingTimeStamp = lottery.getLastTimeStamp();
        uint256 prize = entranceFee * (additionalEnterants + 1);

        assert(recentWinner == expectedWinner);
        assert(uint256(lotteryState) == 0);
        assert (winnerBalance == winnerStartingBalance + prize);
        assert(endingTimeStamp > startingTimeStamp);
    }

}