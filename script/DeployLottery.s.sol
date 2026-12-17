//SPDX-License-Identifier: MIT

pragma solidity <=0.8.21;

import {Script} from "forge-std/Script.sol";
import {Lottery} from "src/Lottery.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {CreateSubscription, FundSubscription, AddConsumer} from "script/Interactions.s.sol"; 

contract DeployLottery is Script {
    function run() external returns (Lottery) {
        (Lottery lottery, ) = deployContract();
        return lottery;
    }

    function deployContract() public returns (Lottery, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        // local -> deploy mocks, get local config;
        // sepolia -> get sepolia config
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();

        if (config.subscriptionId == 0){
            //create subscription
            CreateSubscription createSubscription = new CreateSubscription();
            (config.subscriptionId, config.vrfCoordinator) =
             createSubscription.createSubscription(config.vrfCoordinator, config.account);

            //fund it!
            FundSubscription fundSubscription = new FundSubscription();
            fundSubscription.fundSubscription(config.vrfCoordinator, config.subscriptionId, config.link, config.account);

            helperConfig.setConfig(config);
        }

        vm.startBroadcast(config.account);
        Lottery lottery = new Lottery(
            config.entranceFee,
            config.interval,
            config.vrfCoordinator,
            config.gasLane,
            config.subscriptionId,
            config.callBackGasLimit
        );
        vm.stopBroadcast();

        AddConsumer addConsumer = new AddConsumer();
        // don't need to broadcast...
        addConsumer.addConsumer(address(lottery), config.vrfCoordinator, config.subscriptionId, config.account);


        return (lottery, helperConfig);
    }

    // function deployContract() public return (Lottery, HelperConfig) {

    }

