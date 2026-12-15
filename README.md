# Rashboard - Rails Dashboard
I'm 98% certain this name probably already exists, if not in the Rails ecosystem then certainly in Rust, but it's groovy so I'm keeping it despite the probable collision.

This is a Rails-based dashboard to display certain performance stats from my autonomous algorithmic trading application which is called ZALGO.  ZALGO implements an intra-day trend-following strategy on broad sector ETFs and market indices, using vanilla put & call options to benefit from these instruments' inherent convexity.

## Design Goals
1. Read-only architecture: Trade execution are separate functions, and as such Rashboard is intended to function as a standalone application rather than be integrated into an existing trading application.
2. Deterministic trade matching. Previous iterations used a FIFO-based match algorithm, but subsequent versions of ZALGO now maintain an internal trade/position ID to make trade matching simpler.
3. Make it easy to determine Realized P&L:  Ultimately, money in the bank account is what matters to the author.  Massive unrealized gains (or losses) look great (or horrid) on a chart but don't say anything about whether we're beating our benchmark on a risk-adjusted basis.
4. Greeks decomposition.  American-style options are valued based on an optimal stopping problem, but the market price is the ultimate source of truth for retail traders.  The price is the price, and brokers quote values from partial differential equations called the Greeks that help traders intuit how the price of the option will evolve over time:  ZALGO implements its own options pricing engine, but Rashboard uses market-observed Greeks to inform the user why a particular contract gained or lost value over time, and to what that change in value was attributable (volatility crush, movement of the underlying, time decay, etc.).  This helps refine trading strategies.
5. Calculation architecture:  Calculations live in distinct, testable Ruby objects, while Rails itself handles the fetching and presentation layer.
6. Rashboard reads prices, volatility and market-observed Greeks at trade entry and exit. It computes P&L on demand, so changing the matching algorithm requires no database updates.

## Known limitations/non-goals
1. A completed position has one buy to open and one sell to close on the same Eastern date, with the same `posid`, symbol, strike, expiry date and quantity. A tied timestamp puts the entry first. Reusing an ID on a later day is fine. Reusing it within a day, partial fills and scaled exits are unsupported.
2. Short positions are unsupported (i.e. "owing shares"/negative quantities), as ZALGO only trades long puts & calls.
3. Open positions contribute no realized P&L. The dashboard flags missing position IDs, missing sides, unmatched closes and inconsistent positions by execution ID. Repair incomplete records at the source. Rashboard never guesses which entry to close.
4. Commissions and exchange fees are excluded so that the codebase is not tightly coupled to a particular broker's fee schedule.
5. The entire execution history is loaded and processed in memory on each request.  The current iteration of ZALGO only trades 20-30 twimes a day so it is unlikely to ever become a performance bottleneck, thus I have not engaged in premature optimization.

## A word on P&L
The realized gain/loss calculation comes directly from logged execution prices, whereas the attribution is an approximation of why that gain/loss occurred.  For a matched long trade, realized P&L is the change in premium per share multiplied by 100 shares per contract and the number of contracts. The opening Greeks estimate how much of that gain or loss each factor explains. The residual is realized P&L less the four explicit Greek contributions, and this column represents the sum contribution of rho and the higher-order Greeks not computed. Missing inputs make the affected contributions and residual **Unavailable**.  Rashboard uses Ruby `BigDecimal` values throughout, so as to avoid precision loss due to floating-point shenanigans.

## Getting started
Rashboard reads an existing PostgreSQL database.  This particular aspect is not very "rails-y", and is an artifact of how the ZALGO application evolved.

### Database requirements
| Columns                                 | PostgreSQL types and conventions                                                                                                                                  |
|-----------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `id`, `posid`, `qty`                    | Integers. Use a unique execution ID, ZALGO's nonnegative position ID shared by both legs, and a positive contract count.                                          |
| `dtg`                                   | Timestamp. The importer uses `TIMESTAMPTZ` with UTC microseconds. Rashboard displays executions and groups closes by Eastern date.                                |
| `expiry`                                | Calendar `DATE`. Rails also accepts existing timestamp columns.                                                                                                   |
| `symbol`, `side`, `effect`              | Text or varchar. Long trades use Buy to open and Sell to close.                                                                                                   |
| `strike`, `price`, `spot`               | Numeric. Option premiums are dollars per share.                                                                                                                   |
| `delta`, `theta`, `gamma`, `vega`, `iv` | Numeric. Theta uses elapsed seconds divided by 86,400. Store IV as a fraction. Vega uses the change in IV in percentage points. Missing observations may be null. |

The importer maps CSV `position_id` to `trades.posid` on both legs. PostgreSQL generates a separate `id` for each execution. Backfill missing position IDs and sides before relying on historical dashboard totals. For simultaneous closes, the matcher orders by the optional `"Ref"` or `ref` and then the execution ID.

