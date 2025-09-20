// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";

contract CounterScript is Script {
    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        address registrar = deployCode(
            "src/PortoENSRegistrar.vy",
            abi.encode(0xD4416b13d2b3a9aBae7AcD5D6C2BbDBE25686401, 0xF29100983E058B709F3D539b0c765937B804AC15)
        );

        vm.stopBroadcast();
    }
}
