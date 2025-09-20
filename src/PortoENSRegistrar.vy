# pragma version ^0.4.3

from . import eip7702_utils

interface INameWrapper:
    def setSubnodeOwner(parentNode: bytes32, label: String[32], owner: address, fuses: uint32, expiry: uint64): nonpayable
    def setSubnodeRecord(parentNode: bytes32, label: String[32], owner: address, resolver: address, ttl: uint64, fuses: uint32, expiry: uint64): nonpayable
    def ownerOf(tokenId: uint256) -> address: view

interface IPublicResolver:
    def setAddr(node: bytes32, addr: address): nonpayable

interface IOrchestrator:
    def accountImplementationOf(eoa: address) -> address: view


# Mainnet Namewrapper: 0xD4416b13d2b3a9aBae7AcD5D6C2BbDBE25686401
NameWrapper: immutable(INameWrapper)
PublicResolver: immutable(IPublicResolver) # Mainnet 0xF29100983E058B709F3D539b0c765937B804AC15
Orchestrator: constant(IOrchestrator) = IOrchestrator(0xB447BA5a2Fb841406cdac4585Fdc28027d7Ae503) # Mainnet
ITHACA_ACCOUNT_CODEHASH: constant(bytes32) = 0x17ba2f39f19a3928101a07252251d0a18889ce16033d33349df3b87a432242dd
ZERO_ADDR: constant(address) = empty(address)
CODE_ZERO_OFFSET_ONE: constant(uint256) = 6
CODE_ZERO_OFFSET_TWO: constant(uint256) = 39
CODE_ZERO_LENGTH: constant(uint256) = 32
CODE_PREFIX_LENGTH: constant(uint256) = 442

registered_node_by_address: public(HashMap[address, bytes32])
node_owner: HashMap[bytes32, address]
node_parent: HashMap[bytes32, bytes32]
node_label: HashMap[bytes32, String[32]]

@deploy
def __init__(namewrapper: INameWrapper, resolver: IPublicResolver):
    NameWrapper = namewrapper
    PublicResolver = resolver


@external
def register(parent_node: bytes32, label: String[32]):
    assert self._checkIsPorto(msg.sender), "Account is not a valid Porto account"
    node: bytes32 = keccak256(concat(parent_node, keccak256(label)))

    token_id: uint256 = convert(node, uint256)
    owner: address = staticcall NameWrapper.ownerOf(token_id)
    assert owner == ZERO_ADDR or owner == self, "Subdomain already registered"

    existing_node: bytes32 = self.registered_node_by_address[msg.sender]
    if existing_node != empty(bytes32) and existing_node != node:
        existing_parent: bytes32 = self.node_parent[existing_node]
        existing_label: String[32] = self.node_label[existing_node]
        if existing_parent != empty(bytes32) and len(existing_label) > 0:
            extcall NameWrapper.setSubnodeOwner(
                existing_parent,
                existing_label,
                self,
                0,
                max_value(uint64)
            )
            extcall PublicResolver.setAddr(existing_node, ZERO_ADDR)
        self.node_owner[existing_node] = ZERO_ADDR
        self.node_parent[existing_node] = empty(bytes32)
        self.node_label[existing_node] = ""

    extcall NameWrapper.setSubnodeOwner(
        parent_node,
        label,
        self,
        0,
        max_value(uint64)
    )
    extcall PublicResolver.setAddr(node, msg.sender)
    extcall NameWrapper.setSubnodeRecord(
        parent_node,
        label,
        msg.sender,
        PublicResolver.address,
        0,
        0,
        max_value(uint64)
    )

    self.registered_node_by_address[msg.sender] = node
    self.node_owner[node] = msg.sender
    self.node_parent[node] = parent_node
    self.node_label[node] = label

@internal
@view
def _checkIsPorto(account: address) -> bool:
    success: bool = False
    implementation: address = ZERO_ADDR
    success, implementation = eip7702_utils._fetch_implementation(account)

    if not success:
        return False

    implementation_code: Bytes[CODE_PREFIX_LENGTH] = slice(implementation.code, 0, CODE_PREFIX_LENGTH)
    if len(implementation_code) != CODE_PREFIX_LENGTH:
        return False
    prefix_head: Bytes[CODE_ZERO_OFFSET_ONE] = slice(implementation_code, 0, CODE_ZERO_OFFSET_ONE)
    interstitial: Bytes[CODE_ZERO_OFFSET_TWO - (CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH)] = slice(
        implementation_code,
        CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH,
        CODE_ZERO_OFFSET_TWO - (CODE_ZERO_OFFSET_ONE + CODE_ZERO_LENGTH)
    )
    suffix: Bytes[CODE_PREFIX_LENGTH - (CODE_ZERO_OFFSET_TWO + CODE_ZERO_LENGTH)] = slice(
        implementation_code,
        CODE_ZERO_OFFSET_TWO + CODE_ZERO_LENGTH,
        CODE_PREFIX_LENGTH - (CODE_ZERO_OFFSET_TWO + CODE_ZERO_LENGTH)
    )
    zeroed_code: Bytes[CODE_PREFIX_LENGTH] = concat(
        prefix_head,
        empty(bytes32),
        interstitial,
        empty(bytes32),
        suffix
    )
    if keccak256(zeroed_code) != ITHACA_ACCOUNT_CODEHASH:
        return False
    return True

# ERC1155 Receiver functions
@external
def onERC1155Received(operator: address, from_: address, id: uint256,
        _value: uint256, data: Bytes[1024]) -> bytes4:
    return method_id("onERC1155Received(address,address,uint256,uint256,bytes)", output_type=bytes4)

@external
def onERC1155BatchReceived(operator: address, from_: address, ids: uint256,
        values: uint256, data: Bytes[1024]) -> bytes4:
    return method_id("onERC1155BatchReceived(address,address,uint256[],uint256[],bytes)", output_type=bytes4)

@external
def supportsInterface(interfaceID: bytes4) -> bool:
    return interfaceID == 0x4e2312e0 or interfaceID == 0x01ffc9a7
