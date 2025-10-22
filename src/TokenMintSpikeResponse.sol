// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title TokenMintSpikeResponse
/// @notice Receives the trap alert and emits a descriptive event.
contract TokenMintSpikeResponse {
    event TokenMintSpike(
        address indexed token,
        uint256 prevSupply,
        uint256 newSupply,
        uint256 delta,
        uint256 bps,          // basis points increase (delta / prev * 10000)
        uint256 blockNumber,
        uint64 timestamp
    );

    // MUST match drosera.toml response_function below
    function respondToMintSpike(
        address token,
        uint256 prevSupply,
        uint256 newSupply,
        uint256 delta,
        uint256 bps,
        uint256 blockNumber,
        uint64 timestamp
    ) external {
        emit TokenMintSpike(token, prevSupply, newSupply, delta, bps, blockNumber, timestamp);
    }
}
