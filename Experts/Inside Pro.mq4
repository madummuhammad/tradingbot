//+------------------------------------------------------------------+
//| Scalper Inside PRO EA v1.5 - TP1/2/3 Partial Close + Manual TP20 |
//+------------------------------------------------------------------+
#property strict

extern string IndicatorName = "Best Scalping Indicator_V7.9";
extern double LotSize       = 0.3;     // Harus kelipatan 0.1
extern int    Slippage      = 3;
extern int    MagicNumber   = 789456;

extern int    EntryStrategy     = 1;
extern int    Sensitivity       = 1;
extern int    EntryRules        = 1;
extern int    delta_for_entry   = 5;
extern bool   OnlyOncePerCandle = true;

extern bool   UseManualTPFromIndex20 = true;

datetime lastTradeTime = 0;
double lastEntryPrice = 0;
double indikatorPriceLast = 0;
bool isFirstRun = true;

bool tp1Hit = false;
bool tp2Hit = false;

// Fungsi untuk tutup posisi jika sinyal berubah
void CloseOrderIfSignalChanged(double entryPriceNow)
{
   for (int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber)
         {
            if (entryPriceNow != lastEntryPrice)
            {
               double closePrice = (OrderType() == OP_BUY) ? Bid : Ask;
               bool result = OrderClose(OrderTicket(), OrderLots(), closePrice, Slippage, clrYellow);
               if (result)
                  Print("⛔️ Posisi ditutup karena sinyal berubah. Entry lama: ", lastEntryPrice, " → Entry baru: ", entryPriceNow);
               else
                  Print("⚠️ Gagal menutup order saat sinyal berubah. Error: ", GetLastError());
               tp1Hit = false;
               tp2Hit = false;
            }
         }
      }
   }
}

void OnTick()
{
   int shift = 1;

   static datetime lastCandleTime = 0;
   if (OnlyOncePerCandle && Time[shift] == lastCandleTime)
      return;
   lastCandleTime = Time[shift];

   double buySignal  = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 0, shift);
   double sellSignal = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 1, shift);
   double entryPrice = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 2, shift);
   double tp1        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 3, shift);
   double tp2        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 4, shift);
   double tp3        = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 5, shift);
   double manualTP   = iCustom(Symbol(), 0, IndicatorName, "", EntryStrategy, Sensitivity, EntryRules, "", delta_for_entry, 20, shift);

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

   CloseOrderIfSignalChanged(entryPrice);

   if (entryPrice != indikatorPriceLast)
   {
      Print("🔄 Sinyal berubah. EntryPrice indikator berubah dari ", indikatorPriceLast, " → ", entryPrice);
      indikatorPriceLast = entryPrice;
      lastEntryPrice = 0;
   }

   // Cek dan lakukan partial close (BUY)
   for (int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber && OrderType() == OP_BUY)
         {
            double price = MarketInfo(Symbol(), MODE_BID);
            if (!tp1Hit && price >= tp1)
            {
               if (OrderClose(OrderTicket(), 0.1, price, Slippage, clrGreen))
               {
                  tp1Hit = true;
                  Print("🎯 TP1 tercapai! Partial close 0.1 lot di ", price);
               }
            }
            else if (!tp2Hit && price >= tp2)
            {
               if (OrderClose(OrderTicket(), 0.1, price, Slippage, clrOrange))
               {
                  tp2Hit = true;
                  Print("🎯 TP2 tercapai! Partial close 0.1 lot di ", price);
               }
            }
            else if (tp1Hit && tp2Hit && price >= tp3)
            {
               if (OrderClose(OrderTicket(), OrderLots(), price, Slippage, clrRed))
               {
                  Print("🏁 TP3 tercapai! Sisa lot ditutup di ", price);
               }
            }
         }

         // SELL mirror logic
         if (OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber && OrderType() == OP_SELL)
         {
            double price = MarketInfo(Symbol(), MODE_ASK);
            if (!tp1Hit && price <= tp1)
            {
               if (OrderClose(OrderTicket(), 0.1, price, Slippage, clrGreen))
               {
                  tp1Hit = true;
                  Print("🎯 TP1 SELL tercapai! Partial close 0.1 lot di ", price);
               }
            }
            else if (!tp2Hit && price <= tp2)
            {
               if (OrderClose(OrderTicket(), 0.1, price, Slippage, clrOrange))
               {
                  tp2Hit = true;
                  Print("🎯 TP2 SELL tercapai! Partial close 0.1 lot di ", price);
               }
            }
            else if (tp1Hit && tp2Hit && price <= tp3)
            {
               if (OrderClose(OrderTicket(), OrderLots(), price, Slippage, clrRed))
               {
                  Print("🏁 TP3 SELL tercapai! Sisa lot ditutup di ", price);
               }
            }
         }
      }
   }

   // Entry baru hanya jika belum ada posisi
   if (OrdersTotal() > 0)
      return;

   Print("📊 BUY: ", buySignal, " | SELL: ", sellSignal, " | TP1: ", tp1, " | TP2: ", tp2, " | TP3: ", tp3, " | EntryPrice: ", entryPrice, " | Time: ", Time[shift]);

   // BUY
   if (buySignal > 0 && entryPrice < tp1 && entryPrice != lastEntryPrice)
   {
      double price = NormalizeDouble(Ask, Digits);
      int ticket = OrderSend(Symbol(), OP_BUY, LotSize, price, Slippage, 0, 0, "Buy by Scalper EA", MagicNumber, 0, clrBlue);
      if (ticket > 0)
      {
         lastEntryPrice = entryPrice;
         tp1Hit = false;
         tp2Hit = false;
         Print("✅ BUY order placed at ", price);
      }
      else
         Print("❌ BUY Order Failed: ", GetLastError());
   }

   // SELL
   if (sellSignal > 0 && entryPrice > tp1 && entryPrice != lastEntryPrice)
   {
      double price = NormalizeDouble(Bid, Digits);
      int ticket = OrderSend(Symbol(), OP_SELL, LotSize, price, Slippage, 0, 0, "Sell by Scalper EA", MagicNumber, 0, clrRed);
      if (ticket > 0)
      {
         lastEntryPrice = entryPrice;
         tp1Hit = false;
         tp2Hit = false;
         Print("✅ SELL order placed at ", price);
      }
      else
         Print("❌ SELL Order Failed: ", GetLastError());
   }
}
