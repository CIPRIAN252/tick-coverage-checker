//+------------------------------------------------------------------+
//| TickCoverageChecker.mq5                                          |
//| Free utility: M1 bar coverage and gap report for a symbol/range. |
//| Writes a CSV to MQL5/Files with gaps grouped by session.         |
//| No trading. No orders. Read-only history check.                  |
//+------------------------------------------------------------------+
#property copyright "Ciprian Ghebanoaei"
#property link      "https://dev.to/ciprian_ghebanoaei"
#property version   "1.00"
#property script_show_inputs

input string   InpSymbol   = "";              // Symbol (empty = chart symbol)
input datetime InpFrom     = D'2025.03.01';   // From
input datetime InpTo       = D'2025.04.01';   // To
input int      InpMinGapMin= 2;               // Minimum gap to report (minutes)
input bool     InpSkipDailyBreak = true;      // Skip gaps crossing server midnight (daily session break)

string SessionName(const int hour)
  {
   if(hour >= 0  && hour < 7)  return "Asia";
   if(hour >= 7  && hour < 13) return "London";
   if(hour >= 13 && hour < 22) return "US";
   return "Late";
  }

void OnStart()
  {
   string symbol = (InpSymbol == "" ? _Symbol : InpSymbol);
   MqlRates rates[];
   int copied = CopyRates(symbol, PERIOD_M1, InpFrom, InpTo, rates);
   if(copied <= 0)
     {
      PrintFormat("TickCoverageChecker: no M1 history for %s (%d)", symbol, GetLastError());
      return;
     }

   string safe_symbol = symbol;
   StringReplace(safe_symbol, "/", "_");
   StringReplace(safe_symbol, "\\", "_");
   StringReplace(safe_symbol, ":", "_");
   StringReplace(safe_symbol, "#", "_");
   string fname = StringFormat("tick_coverage_%s_%s.csv", safe_symbol,
                               TimeToString(InpFrom, TIME_DATE));
   int fh = FileOpen(fname, FILE_WRITE | FILE_CSV | FILE_ANSI, ',');
   if(fh == INVALID_HANDLE)
     {
      PrintFormat("TickCoverageChecker: cannot open %s (%d)", fname, GetLastError());
      return;
     }

   FileWrite(fh, "gap_start_server_time", "gap_end_server_time",
             "gap_minutes", "session_at_gap_start");

   long gaps = 0;
   long gap_minutes_total = 0;
   long by_session[4] = {0, 0, 0, 0}; // Asia, London, US, Late (minutes)

   for(int i = 1; i < copied; i++)
     {
      long diff_min = (long)((rates[i].time - rates[i - 1].time) / 60);
      if(diff_min > InpMinGapMin)
        {
         // Skip the normal weekend break (Fri evening -> Sun/Mon open):
         MqlDateTime a, b;
         TimeToStruct(rates[i - 1].time, a);
         TimeToStruct(rates[i].time, b);
         if(a.day_of_week == 5 && (b.day_of_week == 0 || b.day_of_week == 1))
            continue;
         // Skip the normal daily session break (gap crossing server
         // midnight), so index daily halts are not counted as missing
         // history. Intraday gaps are what this checker is for.
         if(InpSkipDailyBreak && a.day != b.day)
            continue;

         gaps++;
         gap_minutes_total += diff_min - 1;
         int idx = (a.hour < 7 ? 0 : a.hour < 13 ? 1 : a.hour < 22 ? 2 : 3);
         by_session[idx] += diff_min - 1;
         FileWrite(fh,
                   TimeToString(rates[i - 1].time, TIME_DATE | TIME_MINUTES),
                   TimeToString(rates[i].time, TIME_DATE | TIME_MINUTES),
                   IntegerToString(diff_min - 1),
                   SessionName(a.hour));
        }
     }

   FileWrite(fh, "SUMMARY", "bars", IntegerToString(copied), "");
   FileWrite(fh, "SUMMARY", "gaps_over_threshold", IntegerToString(gaps), "");
   FileWrite(fh, "SUMMARY", "missing_minutes_total", IntegerToString(gap_minutes_total), "");
   FileWrite(fh, "SUMMARY", "missing_minutes_asia", IntegerToString(by_session[0]), "");
   FileWrite(fh, "SUMMARY", "missing_minutes_london", IntegerToString(by_session[1]), "");
   FileWrite(fh, "SUMMARY", "missing_minutes_us", IntegerToString(by_session[2]), "");
   FileWrite(fh, "SUMMARY", "missing_minutes_late", IntegerToString(by_session[3]), "");
   FileClose(fh);

   PrintFormat("TickCoverageChecker %s: %d M1 bars, %I64d gaps, %I64d missing minutes. CSV: MQL5/Files/%s",
               symbol, copied, gaps, gap_minutes_total, fname);
  }
//+------------------------------------------------------------------+
