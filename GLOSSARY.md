# GoScope Glossary

Terms GoScope uses to talk about OpenCode Go usage.

**Allowance**
The usage budget of an OpenCode Go plan. GoScope shows it as a percent per usage window, never as dollars.

**Usage window**
One of the three periods the meter reports: rolling (5-hour), weekly, or monthly. Each has a percent used and a reset time.

**Reset time**
When a usage window starts over. Weekly resets Monday 00:00 UTC. Monthly resets on a subscription-anchored date, not the calendar month.

**Meter reading**
A timestamped snapshot of all three usage windows (percent and reset time) from the live meter. GoScope stores its own readings, because the meter keeps no history.

**Remaining allowance**
100% minus the used percent for a usage window. Derived on screen from the latest meter reading, never stored as its own value.

**Usage record**
One row of the usage export: a UTC day, a user, a provider, and a model, with requests, input/output/cache tokens, and cost. A record is identified by its day, user, provider, and model. A later fetch replaces the earlier record for the same key.

**List-price value**
The dollar figure in a usage record, calculated from published model prices. It is not allowance. GoScope shows it only in history, labelled as list-price value.

**Free model**
A model served at no cost (provider `opencode`, for example `deepseek-v4.1-flash-free`). Its requests and tokens appear in history, marked "free", and it adds $0 to dollar totals.

**History**
The usage records and meter readings GoScope keeps for 30 days.

**Local day**
A day in your local time zone, midnight to midnight. GoScope groups history by local day and notes that the source data is in UTC. OpenCode's export groups by UTC day, so a local day can split one UTC day's usage across two days.

**Model usage**
Requests, tokens, and list-price value for one model. Never an allowance share, because the conversion from dollars to allowance is unknown.

**Usage history**
The dashboard destination that presents History as 30 days of usage records, grouped by local day. The sidebar label is "Usage history".

**Models**
The dashboard destination that presents Model usage ranked by tokens. The sidebar label is "Models"; the ranked table is the model ledger.

**Forecasts**
The dashboard destination that explains the Forecast, its Average and Last 24 h, and the method behind it.

**Forecast**
A projection of how much of the monthly allowance will be used by the end of the current monthly window, using the Average of GoScope's own meter readings.

**Average**
The percent per day since the current monthly window's reset, or since GoScope's first reading when the reset was not observed. It is the projection basis.

**Last 24 h**
The percent per day over the most recent 24 hours. It is shown beside the Average and is not the projection basis.

**Pace**
The Average and Last 24 h shown together on the Forecasts page: the projection basis first, then the recent rate as context.

**Projected usage**
The percent of the monthly allowance the current monthly window is expected to reach at its reset time, computed from the Average. It may exceed 100%; the Forecasts page charts it and the glance surfaces show 100%+.

**Forecast range**
The slower and faster projected usage from the completed daily rates, the Last 24 h, and the Average. Completed idle days are excluded.

**Forecast confidence**
How much weight a forecast deserves — Low, Medium, or High — based on how many days of the monthly window GoScope has observed and how steady the observed rates have been. A stale reading forces Low.

**Authoritative source**
The meter for allowance (percent and reset times). The usage export is best-effort history only.

**API key**
The OpenCode Go key GoScope uses to read the meter and usage export. It stays on this Mac and is sent only to OpenCode Go.

**Rejected key**
An API key OpenCode Go refuses (it answers 401). GoScope keeps the key and history and asks for a new key. Nothing is deleted automatically.

**No usage access**
The key is valid but its plan cannot read Go usage (the API answers 403). GoScope keeps the key and shows where to check the plan in the OpenCode Console.

**Near limit**
The monthly window is 85–99% used and not already at a limit. It turns the monthly row and the status item amber.

**At limit**
A usage window is marked rate-limited by the meter or has reached 100% used. The at-limit state names the blocking window or windows, turns the status item red, and suppresses the monthly forecast.

**Login item**
The macOS registration that opens GoScope when you log in. It is off by default, and GoScope only offers it when the app runs from an Applications folder.

**Sign-out**
The Settings action shown when a key is stored. It removes the API key, all meter readings, usage records, and stored refresh timestamps. Appearance, launch at login, window frames, and the selected dashboard destination stay.

**Delete all local data**
The same deletion as sign-out, shown when no key is stored. The confirmation says no key is stored, and the action still clears any readings, usage records, and refresh timestamps left on this Mac. There is no export in the first release.
