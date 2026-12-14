# Rashboard - Rails Dashboard
I'm 98% certain this name probably already exists, if not in the Rails ecosystem then certainly in Rust, but it's groovy so I'm keeping it despite the probable collision.

This is a Rails-based dashboard to display certain performance stats from my autonomous algorithmic trading application which is called ZALGO.  ZALGO implements an intra-day trend-following strategy on broad sector ETFs and market indices, using vanilla put & call options to benefit from these instruments' inherent convexity.

## Design Goals
1. Read-only architecture: Trade execution are separate functions, and as such Rashboard is intended to function as a standalone application rather than be integrated into an existing trading application.
2. FIFO trade matching:  FIFO provides an understandable, intuitive way to associate repeated entries with exits.  In theory, equivalent market positions (e.g. two SPY calls purchased at different entry prices) are fungible but the accounting affects P&L.  For example, given two long contracts entered at $1.00 and then later at $1.50, closing one at $1.25 realizes a $25 gain under FIFO, a $25 loss under LIFO and no gain or loss under an average cost scheme.
3. Make it easy to determine Realized P&L:  Ultimately, money in the bank account is what matters to the author.  Massive unrealized gains (or losses) look great (or horrid) on a chart but don't say anything about whether we're beating our benchmark on a risk-adjusted basis.
4. Greeks decomposition.  American-style options are valued based on an optimal stopping problem, but the market price is the ultimate source of truth for retail traders.  The price is the price, and brokers quote values from partial differential equations called the Greeks that help traders intuit how the price of the option will evolve over time:  ZALGO implements its own options pricing engine, but Rashboard uses market-observed Greeks to inform the user why a particular contract gained or lost value over time, and to what that change in value was attributable (volatility crush, movement of the underlying, time decay, etc.).  This helps refine trading strategies.
5. Calculation architecture:  Calculations live in distinct, testable Ruby objects, while Rails itself handles the fetching and presentation layer.
6. On-demand computation:  Rashboard stores Prices, volatility, and market-observed Greeks both at trade entry and exist.  P&L computations are computed on-demand, rather than stored, so that the trade matching algorithm can be changed without having to re-compute the entire database's P&L.

## Known limitations/non-goals
1. Matching requires equal quantities. ZALGO does not hold overnight and closes all positions before end of regular trading hours.  Partial fills and scaled exits are currently unsupported.
2. Short positions are unsupported (i.e. "owing shares"/negative quantities), as ZALGO only trades long puts & calls.
3. Only buys to open and sells to close with positive, equal quantities can match. The dashboard flags unsupported executions and unmatched closes by transaction ID.
4. Commissions and exchange fees are excluded so that the codebase is not tightly coupled to a particular broker's fee schedule.
5. The entire execution history is loaded and processed in memory on each request.  The current iteration of ZALGO only trades 20-30 twimes a day so it is unlikely to ever become a performance bottleneck, thus I have not engaged in premature optimization.

## A word on P&L
The realized gain/loss calculation comes directly from logged execution prices, whereas the attribution is an approximation of why that gain/loss occurred.  For a matched long trade, realized P&L is the change in premium per share multiplied by 100 shares per contract and the number of contracts. The opening Greeks estimate how much of that gain or loss each factor explains. The residual is realized P&L less the four explicit Greek contributions, and this column represents the sum contribution of rho and the higher-order Greeks not computed. Missing inputs make the affected contributions and residual **Unavailable**.  Rashboard uses Ruby `BigDecimal` values throughout, so as to avoid precision loss due to floating-point shenanigans.

## Getting started
```bash
$ git clone
$ docker compose build
$ RAILS_MASTER_KEY=$(cat config/credentials/production.key) docker compose up -d
```
