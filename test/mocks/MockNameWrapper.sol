// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/// @notice Minimal mock of the ENS NameWrapper used for PortoENS registrar tests.
contract MockNameWrapper {
    mapping(uint256 => address) private _owners;
    mapping(uint256 => uint32) public fuses;
    mapping(uint256 => uint64) public expiry;

    function ownerOf(uint256 tokenId) external view returns (address) {
        return _owners[tokenId];
    }

    function setSubnodeOwner(
        bytes32 parentNode,
        string calldata label,
        address owner,
        uint32 fuses_,
        uint64 expiry_
    ) external {
        uint256 tokenId = _tokenId(parentNode, label);
        _owners[tokenId] = owner;
        fuses[tokenId] = fuses_;
        expiry[tokenId] = expiry_;
    }

    function setSubnodeRecord(
        bytes32 parentNode,
        string calldata label,
        address owner,
        address,
        uint64,
        uint32 fuses_,
        uint64 expiry_
    ) external {
        uint256 tokenId = _tokenId(parentNode, label);
        _owners[tokenId] = owner;
        fuses[tokenId] = fuses_;
        expiry[tokenId] = expiry_;
    }

    function presetSubnodeOwner(bytes32 parentNode, string calldata label, address owner) external {
        _owners[_tokenId(parentNode, label)] = owner;
    }

    function _tokenId(bytes32 parentNode, string memory label) private pure returns (uint256) {
        return uint256(keccak256(abi.encodePacked(parentNode, keccak256(bytes(label)))));
    }
}
