//+------------------------------------------------------------------+
//| Scalper Inside PRO EA v1.5 - TP1/2/3 Partial Close + Manual TP20 |
//+------------------------------------------------------------------+
#property strict

extern string IndicatorName = "Best Scalping Indicator_V7.9";
extern double LotSize       = 0.3;     // Harus kelipatan 0.1
extern int    Slippage      = 3;
extern int    MagicNumber   = 789456;

extern int    EntryStrategy     = 2;
extern int    Sensitivity       = 1;
extern int    EntryRules        = 2;
extern int    delta_for_entry   = 5;
extern bool   OnlyOncePerCandle = true;

extern bool   UseManualTPFromIndex20 = true;

datetime lastTradeTime = 0;
double lastEntryPrice = 0;
double indikatorPriceLast = 0;
bool isFirstRun = true;

bool tp1Hit = false;
bool tp2Hit = false;

void OnTick()
{
   int shift = 1;

   static datetime lastCandleTime = 0;
   if (OnlyOncePerCandle && Time[shift] == lastCandleTime)
      return;
   lastCandleTime = Time[shift];

   double buySignal  = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,0, shift);
   double sellSignal = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,1, shift);
   double entryPrice = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,2, shift);
   double tp1        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,3, shift);
   double tp2        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,4, shift);
   double tp3        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,5, shift);
   double manualTP   = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,20, shift);
   double StopLoss   = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry,"","","","","","","","","","","",3,"",true,320,350,450,300,6, shift);

   if (tp1 == 0 || tp2 == 0 || tp3 == 0 || entryPrice == 0)
      return;

   // Manual TP override
   if (UseManualTPFromIndex20 && manualTP != 0)
   {
      tp1 = manualTP;
      tp2 = manualTP;
      tp3 = manualTP;
   }

   if (isFirstRun)
   {
      lastEntryPrice = entryPrice;
      indikatorPriceLast = entryPrice;
      isFirstRun = false;
      return;
   }

   if (entryPrice != indikatorPriceLast)
   {
      indikatorPriceLast = entryPrice;
      lastEntryPrice = 0;
   }

   // Entry baru hanya jika belum ada posisi
   if (OrdersTotal() > 0)
      return;

   // BUY
   if (buySignal > 0 && entryPrice < tp1 && entryPrice != lastEntryPrice)
   {
      double price = NormalizeDouble(Ask, Digits);
      int ticket = OrderSend(Symbol(), OP_BUY, LotSize, price, Slippage, StopLoss, tp1, "Buy by Scalper EA", MagicNumber, 0, clrBlue);
      if (ticket > 0)
      {
         lastEntryPrice = entryPrice;
         tp1Hit = false;
         tp2Hit = false;
      }
   }

   // SELL
   if (sellSignal > 0 && entryPrice > tp1 && entryPrice != lastEntryPrice)
   {
      double price = NormalizeDouble(Bid, Digits);
      int ticket = OrderSend(Symbol(), OP_SELL, LotSize, price, Slippage, StopLoss, tp1, "Sell by Scalper EA", MagicNumber, 0, clrRed);
      if (ticket > 0)
      {
         lastEntryPrice = entryPrice;
         tp1Hit = false;
         tp2Hit = false;
      }
   }
}
