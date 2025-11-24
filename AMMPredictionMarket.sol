// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract AMMPredictionMarket {
    struct Market {
        string question;
        uint256 yesPool;
        uint256 noPool;
        bool resolved;
        bool outcome;
        uint256 deadline;
    }

    Market[] public markets;
    mapping(uint256 => mapping(address => uint256)) public yesBalance;
    mapping(uint256 => mapping(address => uint256)) public noBalance;

    event MarketCreated(uint256 indexed marketId, string question, uint256 deadline, uint256 initialLiquidity);
    event SharesPurchased(uint256 indexed marketId, address buyer, bool isYes, uint256 amountPaid, uint256 sharesBought);
    event MarketResolved(uint256 indexed marketId, bool outcome);
    event WinningsRedeemed(uint256 indexed marketId, address user, uint256 amount);

    // Create a new market with initial liquidity (in ETH)
    function createMarket(string memory question, uint256 deadline, uint256 initialLiquidity) external payable {
        require(msg.value == initialLiquidity * 1e18, "Incorrect payment");
        require(initialLiquidity > 0, "Liquidity must be greater than 0");
    
        uint256 liquidityWei = initialLiquidity * 1e18;
        markets.push(Market({
            question: question,
            yesPool: liquidityWei,
            noPool: liquidityWei,
            resolved: false,
            outcome: false,
            deadline: deadline
        }));
        emit MarketCreated(markets.length - 1, question, deadline, initialLiquidity);
    }

    // AMM pricing formula: shares_out = (input * output_pool) / (input_pool + input)
    // This maintains constant product: YES_pool * NO_pool = k
    function getPrice(uint256 marketId, bool isYes, uint256 amountIn) public view returns (uint256) {
        Market memory market = markets[marketId];
        require(amountIn > 0, "Amount must be greater than 0");

        if (isYes) {
            // Buying YES: using NO pool as input, YES pool as output
            return (amountIn * market.yesPool) / (market.noPool + amountIn);
        } else {
            // Buying NO: using YES pool as input, NO pool as output
            return (amountIn * market.noPool) / (market.yesPool + amountIn);
        }
    }

    // Buy shares using AMM pricing with slippage protection (in ETH)
    function buyShares(uint256 marketId, bool isYes, uint256 amountIn, uint256 minSharesOut) external payable {
        require(!markets[marketId].resolved, "Market already resolved");
        require(msg.value == amountIn * 1e18, "Incorrect payment");
        require(amountIn > 0, "Amount must be greater than 0");

        uint256 amountInWei = amountIn * 1e18;
        uint256 sharesOut = getPrice(marketId, isYes, amountInWei);
        require(sharesOut >= minSharesOut, "Slippage too high");
        require(sharesOut > 0, "Insufficient liquidity");

        if (isYes) {
            yesBalance[marketId][msg.sender] += sharesOut;
            markets[marketId].yesPool -= sharesOut;
            markets[marketId].noPool += amountIn;
        } else {
            noBalance[marketId][msg.sender] += sharesOut;
            markets[marketId].noPool -= sharesOut;
            markets[marketId].yesPool += amountIn;
        }

        emit SharesPurchased(marketId, msg.sender, isYes, amountIn, sharesOut);
    }

    // Get current market price (what 1 ETH buys)
    function getCurrentPrice(uint256 marketId, bool isYes) external view returns (uint256) {
        return getPrice(marketId, isYes, 1e18); // 1 ETH in wei
    }   

    // Resolve the market
    function resolveMarket(uint256 marketId, bool outcome) external {
        require(!markets[marketId].resolved, "Already resolved");
        require(block.timestamp >= markets[marketId].deadline, "Market not closed yet");

        markets[marketId].resolved = true;
        markets[marketId].outcome = outcome;

        emit MarketResolved(marketId, outcome);
    }

    // Redeem winnings after market resolves
    function redeemWinnings(uint256 marketId) external {
        require(markets[marketId].resolved, "Market not resolved");

        uint256 winnings = 0;
        if (markets[marketId].outcome) {
            winnings = yesBalance[marketId][msg.sender];
            yesBalance[marketId][msg.sender] = 0;
        } else {
            winnings = noBalance[marketId][msg.sender];
            noBalance[marketId][msg.sender] = 0;
        }

        require(winnings > 0, "No winnings");
        payable(msg.sender).transfer(winnings);

        emit WinningsRedeemed(marketId, msg.sender, winnings);
    }

    // View functions
    function getMarket(uint256 marketId) external view returns (Market memory) {
        return markets[marketId];
    }

    function getPosition(uint256 marketId) external view returns (uint256 yes, uint256 no) {
        return (yesBalance[marketId][msg.sender], noBalance[marketId][msg.sender]);
    }

    function getPoolRatio(uint256 marketId) external view returns (uint256) {
        Market memory market = markets[marketId];
        return (market.yesPool * 1e18) / market.noPool; // YES price relative to NO
    }
}
