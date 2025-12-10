// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {NftTicketMaster} from "../src/NftTicketMaster.sol";

contract DeployNftTicketMaster is Script {
    function run() external {
        string memory name = "NftTicket";
        string memory symbol = "NTT";
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);
        NftTicketMaster nftTicketMaster = new NftTicketMaster(name, symbol);
        vm.stopBroadcast();

        console.log("Contract address: ", address(nftTicketMaster));
    }
}