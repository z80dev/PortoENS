// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Test.sol";

import {MockNameWrapper} from "./mocks/MockNameWrapper.sol";
import {MockPublicResolver} from "./mocks/MockPublicResolver.sol";

interface IPortoENSRegistrar {
    function register(bytes32 parentNode, string calldata label) external;
    function registered_node_by_address(address owner) external view returns (bytes32);
}

interface IOrchestrator {
    function accountImplementationOf(address eoa) external view returns (address);
}

contract PortoENSRegistrarTest is Test {
    address internal constant PORTO_ACCOUNT = 0xb9ca0b44aab31D1Af99172a06cb13Da8b514Bd0A;
    address internal constant ITHACA_IMPLEMENTATION = 0x96925ECC9c2132C36b959c0de532576169d37296;
    address internal constant ORCHESTRATOR = 0xB447BA5a2Fb841406cdac4585Fdc28027d7Ae503;
    uint256 internal constant CODE_ZERO_OFFSET_ONE = 6;
    uint256 internal constant CODE_ZERO_OFFSET_TWO = 0x27;
    uint256 internal constant CODE_ZERO_LENGTH = 32;
    uint256 internal constant CODE_PREFIX_LENGTH = 442;

    bytes32 internal constant PARENT_NODE = bytes32(uint256(0x1234));

    MockNameWrapper internal wrapper;
    MockPublicResolver internal resolver;
    IPortoENSRegistrar internal registrar;
    address internal registrarAddress;

    function setUp() public {
        string memory rpcUrl = vm.envString("BASE_RPC_URL");
        emit log_named_string("BASE_RPC_URL", rpcUrl);
        vm.createSelectFork(rpcUrl);

        // Ensure the real orchestrator recognises the provided Porto account.
        address implementation = IOrchestrator(ORCHESTRATOR).accountImplementationOf(PORTO_ACCOUNT);
        require(implementation == ITHACA_IMPLEMENTATION, "Porto account mismatch");
        emit log_named_address("Porto Account", PORTO_ACCOUNT);
        emit log_named_address("Ithaca Implementation (expected)", ITHACA_IMPLEMENTATION);
        emit log_named_address("Ithaca Implementation (actual)", implementation);

        bytes memory implementationCode = implementation.code;
        emit log_named_uint("Implementation Code Length", implementationCode.length);
        emit log_named_bytes32("Implementation Code Hash", keccak256(implementationCode));

        uint256 prefixLength = implementationCode.length < CODE_PREFIX_LENGTH
            ? implementationCode.length
            : CODE_PREFIX_LENGTH;
        bytes memory prefix = new bytes(CODE_PREFIX_LENGTH);
        for (uint256 i; i < prefixLength; ++i) {
            prefix[i] = implementationCode[i];
        }
        emit log_named_uint("Implementation Prefix Length", prefixLength);
        emit log_named_bytes32("Implementation Prefix Hash (raw)", keccak256(prefix));

        bytes memory zeroedPrefix = new bytes(CODE_PREFIX_LENGTH);
        for (uint256 i; i < CODE_PREFIX_LENGTH; ++i) {
            zeroedPrefix[i] = prefix[i];
        }
        for (uint256 i; i < 32 && CODE_ZERO_OFFSET_ONE + i < prefixLength; ++i) {
            zeroedPrefix[CODE_ZERO_OFFSET_ONE + i] = bytes1(0);
        }
        for (uint256 i; i < 32 && CODE_ZERO_OFFSET_TWO + i < prefixLength; ++i) {
            zeroedPrefix[CODE_ZERO_OFFSET_TWO + i] = bytes1(0);
        }
        emit log_named_bytes32("Implementation Prefix Hash (zeroed)", keccak256(zeroedPrefix));

        bytes memory head = new bytes(CODE_ZERO_OFFSET_ONE);
        for (uint256 i; i < CODE_ZERO_OFFSET_ONE && i < prefixLength; ++i) {
            head[i] = prefix[i];
        }
        uint256 midLength = CODE_ZERO_OFFSET_TWO - (CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH);
        bytes memory mid = new bytes(midLength);
        for (uint256 i; i < midLength && CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH + i < prefixLength; ++i) {
            mid[i] = prefix[CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH + i];
        }
        uint256 tailStart = CODE_ZERO_OFFSET_TWO + CODE_ZERO_LENGTH;
        uint256 tailLength = CODE_PREFIX_LENGTH - tailStart;
        bytes memory tail = new bytes(tailLength);
        for (uint256 i; i < tailLength && tailStart + i < prefixLength; ++i) {
            tail[i] = prefix[tailStart + i];
        }
        bytes memory packed = abi.encodePacked(head, bytes32(0), mid, bytes32(0), tail);
        emit log_named_bytes32("Implementation Prefix Hash (contract layout)", keccak256(packed));

        wrapper = new MockNameWrapper();
        resolver = new MockPublicResolver();

        registrarAddress = vm.deployCode(
            "out/PortoENSRegistrar.vy/PortoENSRegistrar.json",
            abi.encode(address(wrapper), address(resolver))
        );
        registrar = IPortoENSRegistrar(registrarAddress);
        emit log_named_address("Wrapper", address(wrapper));
        emit log_named_address("Resolver", address(resolver));
        emit log_named_address("Registrar", registrarAddress);
    }

    function testRegisterReclaimsPreviousSubdomain() public {
        string memory firstLabel = "first";
        string memory secondLabel = "second";
        bytes32 firstNode = _computeNode(PARENT_NODE, firstLabel);
        bytes32 secondNode = _computeNode(PARENT_NODE, secondLabel);
        emit log_named_bytes32("Parent Node", PARENT_NODE);
        emit log_named_bytes32("First Node", firstNode);
        emit log_named_bytes32("Second Node", secondNode);
        emit log_named_string("First Label", firstLabel);
        emit log_named_string("Second Label", secondLabel);

        vm.prank(PORTO_ACCOUNT);
        registrar.register(PARENT_NODE, firstLabel);

        emit log_named_address("Owner First Node After First Register", wrapper.ownerOf(uint256(firstNode)));
        emit log_named_address("Resolver First Node After First Register", resolver.addr(firstNode));
        emit log_named_bytes32(
            "Registered Node By Address After First",
            registrar.registered_node_by_address(PORTO_ACCOUNT)
        );

        assertEq(wrapper.ownerOf(uint256(firstNode)), PORTO_ACCOUNT, "first owner");
        assertEq(resolver.addr(firstNode), PORTO_ACCOUNT, "first resolver");

        vm.prank(PORTO_ACCOUNT);
        registrar.register(PARENT_NODE, secondLabel);

        emit log_named_address("Owner First Node After Second Register", wrapper.ownerOf(uint256(firstNode)));
        emit log_named_address("Resolver First Node After Second Register", resolver.addr(firstNode));
        emit log_named_address("Owner Second Node After Second Register", wrapper.ownerOf(uint256(secondNode)));
        emit log_named_address("Resolver Second Node After Second Register", resolver.addr(secondNode));
        emit log_named_bytes32(
            "Registered Node By Address After Second",
            registrar.registered_node_by_address(PORTO_ACCOUNT)
        );

        assertEq(wrapper.ownerOf(uint256(firstNode)), registrarAddress, "old node reclaimed");
        assertEq(resolver.addr(firstNode), address(0), "old resolver cleared");
        assertEq(wrapper.ownerOf(uint256(secondNode)), PORTO_ACCOUNT, "new owner");
        assertEq(resolver.addr(secondNode), PORTO_ACCOUNT, "new resolver");
        assertEq(registrar.registered_node_by_address(PORTO_ACCOUNT), secondNode, "registered node pointer");
    }

    function testRevertsWhenSubdomainAlreadyOwned() public {
        string memory label = "conflict";

        wrapper.presetSubnodeOwner(PARENT_NODE, label, address(0xcafe));
        emit log_named_string("Conflict Label", label);
        emit log_named_address("Preset Owner", wrapper.ownerOf(uint256(_computeNode(PARENT_NODE, label))));

        vm.prank(PORTO_ACCOUNT);
        vm.expectRevert(bytes("Subdomain already registered"));
        registrar.register(PARENT_NODE, label);
    }

    function _computeNode(bytes32 parentNode, string memory label) private pure returns (bytes32) {
        return keccak256(abi.encodePacked(parentNode, keccak256(bytes(label))));
    }
}
