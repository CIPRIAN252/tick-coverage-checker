# Tick Coverage Checker (MT5, free)

A read-only MQL5 script that reports M1 history gaps for a symbol and date
range, grouped by session (Asia / London / US / Late, server time).

Why: a Strategy Tester report can say "100% real ticks" while the journal
quietly discards minute bars. Before trusting a backtest, check what history
actually exists — in absolute minutes, not only percentages, and see whether
gaps cluster in a session or around news.

Full story: [Your MT5 report says "100% real ticks". The journal disagrees.](https://dev.to/ciprian_ghebanoaei/your-mt5-report-says-100-real-ticks-the-journal-disagrees-33i3)

## Use
1. Copy `TickCoverageChecker.mq5` to `MQL5/Scripts/`, compile in MetaEditor.
2. Drag it onto any chart, set symbol (empty = chart symbol) and range.
3. Read the summary in the Experts tab; full gap list is written to
   `MQL5/Files/tick_coverage_<symbol>_<date>.csv`.

Weekend breaks are excluded, and by default so are gaps crossing server
midnight (the normal daily session break on indices), so daily halts are not
counted as missing history. Set `InpSkipDailyBreak = false` to include them.
No trading, no orders, nothing sent anywhere.

## Notes
- Session buckets use server time as-is; note your broker's GMT offset when
  comparing servers.
- Pair this with the tester journal: discarded minutes there vs missing
  minutes here tells you whether the fallback is history or tester behaviour.
- A percentage alone hides where the damage is: report the absolute missing
  minutes, the session clustering, your tester settings, and the date the
  history was downloaded.

By Ciprian Ghebanoaei — MQL5 developer (session breakouts, opening ranges,
index pullbacks). Articles: https://dev.to/ciprian_ghebanoaei
