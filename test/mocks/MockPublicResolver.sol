// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/// @notice Simple resolver mock capturing setAddr writes for assertions.
contract MockPublicResolver {
    mapping(bytes32 => address) public addr;

    function setAddr(bytes32 node, address target) external {
        addr[node] = target;
    }
}
