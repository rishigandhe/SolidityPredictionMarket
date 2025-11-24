# SolidityPredictionMarket
AMM Prediction Market
A Solidity smart contract that implements a simple prediction market. Users can create yes/no outcome markets, buy shares, and claim winnings after the market resolves.

How It Works

Creating a Market
Someone creates a market with a question (like "Will it rain tomorrow?") and sets a deadline. They provide initial liquidity (ETH) that gets split between YES and NO pools.

Buying Shares
Users buy YES or NO shares by sending ETH. The price adjusts based on how much liquidity is in each pool—if everyone buys YES, the YES pool shrinks and YES shares become more expensive. This is called an Automated Market Maker (AMM).

The pricing formula is:
shares_you_get = (your_ETH × available_shares_pool) / (shares_pool + your_ETH)

Resolving the Market
Once the deadline passes, someone resolves the market by saying which outcome won (YES or NO). This locks the market so no one can trade anymore.

Claiming Winnings
If you bet on the winning outcome, you can redeem your shares for ETH. Losing shares are worth nothing.
Key Functions


createMarket(question, deadline, initialLiquidity) - Create a new market
buyShares(marketId, isYes, amountIn, minSharesOut) - Buy YES or NO shares
resolveMarket(marketId, outcome) - Resolve the market after deadline
redeemWinnings(marketId) - Claim your winnings if you won

Deployment
Go to Remix IDE, paste the contract code, compile it, and deploy to a test network.
License
MIT
