// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IVerifier {
    function verifyProof(
        uint[2] calldata a,
        uint[2][2] calldata b,
        uint[2] calldata c,
        uint[4] calldata input
    ) external view returns (bool);
}

contract Bridge {
    address public verifier;
    mapping(bytes32 => bool) public nullifierUsed;

    event Claimed(
        address indexed recipient,
        uint256 amount,
        bytes32 indexed txHash,
        bytes32 nullifierHash
    );

    constructor(address _verifier) {
        verifier = _verifier;
    }

    function claim(
        bytes32 txHash,
        address recipient,
        uint256 amount,
        uint[2] calldata a,
        uint[2][2] calldata b,
        uint[2] calldata c,
        uint[4] calldata input
    ) external {
        // Derive values on-chain
        bytes32 nullifierHash = bytes32(input[0]);
        uint256 txHashFromProof = input[1];
        uint256 recipientFromProof = input[2];
        uint256 amountFromProof = input[3];

        require(uint256(txHash) == txHashFromProof, "txHash mismatch");
        require(uint256(uint160(recipient)) == recipientFromProof, "recipient mismatch");
        require(amount == amountFromProof, "amount mismatch");
        require(!nullifierUsed[nullifierHash], "Already claimed");

        bool ok = IVerifier(verifier).verifyProof(a, b, c, input);
        require(ok, "Invalid proof");

        nullifierUsed[nullifierHash] = true;

        emit Claimed(recipient, amount, txHash, nullifierHash);
    }
}
