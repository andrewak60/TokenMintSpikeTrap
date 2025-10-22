// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITrap} from "./interfaces/ITrap.sol";

interface IERC20Supply {
    function totalSupply() external view returns (uint256);
}

/// @title TokenMintSpikeTrap
/// @notice Detects large token supply increases (mints) measured in basis points (bps) between samples.
/// - It samples totalSupply() and encodes token + supply + block context.
/// - The trap triggers if (newSupply - prevSupply) * 10000 / prevSupply >= THRESHOLD_BPS
contract TokenMintSpikeTrap is ITrap {
    // === CONFIGURATION ===
    // Replace with the token you want to monitor (checksummed address)
    address public constant TOKEN = 0x0000000000000000000000000000000000000000;

    // Threshold expressed in basis points: 100 bps = 1%
    // Example: 500 = 5% increase triggers
    uint256 public constant THRESHOLD_BPS = 500;

    // Minimum previous supply to consider (ignore tiny-supply tokens)
    uint256 public constant MIN_PREV_SUPPLY = 1_000 * 1e18; // change as required

    // === COLLECT ===
    // returns: abi.encode(token, totalSupply, blockNumber, blockTimestamp)
    function collect() external view override returns (bytes memory) {
        uint256 supply = 0;
        address token = TOKEN;

        // only call if token has code
        uint256 size;
        assembly { size := extcodesize(token) }
        if (size > 0) {
            // safe call
            try IERC20Supply(token).totalSupply() returns (uint256 s) {
                supply = s;
            } catch {
                // leave supply = 0
            }
        }

        return abi.encode(token, supply, uint256(block.number), uint64(block.timestamp));
    }

    // === SHOULD RESPOND ===
    // data[0] = newest, data[1] = previous
    // returns (true, abi.encode(token, prevSupply, newSupply, delta, bps, blk_new, ts_new))
    function shouldRespond(bytes[] calldata data)
        external
        pure
        override
        returns (bool, bytes memory)
    {
        if (data.length < 2) return (false, bytes(""));

        (address tokenNew, uint256 supplyNew, uint256 blkNew, uint64 tsNew) =
            abi.decode(data[0], (address, uint256, uint256, uint64));

        (address tokenPrev, uint256 supplyPrev, , ) =
            abi.decode(data[1], (address, uint256, uint256, uint64));

        // sanity checks
        if (tokenNew == address(0) || tokenPrev == address(0)) return (false, bytes(""));
        if (tokenNew != tokenPrev) return (false, bytes(""));

        // require some baseline previous supply to avoid small-supply noise
        if (supplyPrev < MIN_PREV_SUPPLY) return (false, bytes(""));

        // no mint if supply did not increase
        if (supplyNew <= supplyPrev) return (false, bytes(""));

        uint256 delta = supplyNew - supplyPrev;

        // compute basis points: bps = delta * 10000 / supplyPrev
        // safe from overflow because supplies are <= uint256
        uint256 bps = (delta * 10000) / supplyPrev;

        if (bps >= THRESHOLD_BPS) {
            // encode payload for responder:
            return (true, abi.encode(tokenNew, supplyPrev, supplyNew, delta, bps, blkNew, tsNew));
        }

        return (false, bytes(""));
    }
}
