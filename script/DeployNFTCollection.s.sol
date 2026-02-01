// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {NFTCollection} from "../src/NFTCollection.sol";

contract DeployNFTCollection is Script {
    function run() public returns (NFTCollection) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        string memory name = "First Santi Collection";
        string memory symbol = "ABCD";
        uint256 totalSupply = 2;
        string memory initialBaseURI = "ipfs://bafybeiguoayvm6ruw6fg443be4aceuxrhk7obxmqzjbodycaqjn6g7hnpy/";
        NFTCollection nftCollection = new NFTCollection(name, symbol, totalSupply, initialBaseURI);

        vm.stopBroadcast();
        return nftCollection;
    }
}