//+------------------------------------------------------------------+
//| EA: Entry via Pending Order + Candle Arah Konfirmasi + Proteksi |
//| Versi SL ditambahkan - SL = 100 pip (1000 poin) jika TP = 1500  |
//+------------------------------------------------------------------+
#property strict

extern string IndicatorName       = "Big Profit Scalper";
extern double LotSize             = 0.1;
extern int    Slippage            = 3;
extern int    TakeProfitPips      = 1500;
extern bool   OnlyOncePerCandle   = true;
extern int    OrdersPerSignal     = 1;
extern bool   MultiOrder          = false;
extern int    BreakEvenPips       = 300;
extern int    TrailingStartPips   = 400;
extern int    TrailingStepPips    = 50;
extern int    MagicNumber         = 111111;
extern int    StopLossPips        = 1000;   // SL default = 100 pip
// Blok waktu #1 (utama)
extern int Block1StartHourWIB   = 18;
extern int Block1StartMinuteWIB = 0;
extern int Block1EndHourWIB     = 20;
extern int Block1EndMinuteWIB   = 30;

// Blok waktu #2 (awal sesi Eropa)
extern int Block2StartHourWIB   = 13;
extern int Block2StartMinuteWIB = 45;
extern int Block2EndHourWIB     = 14;
extern int Block2EndMinuteWIB   = 15;

// Blok waktu #3 (tutup/buka Asia)
extern int Block3StartHourWIB   = 5;
extern int Block3StartMinuteWIB = 0;
extern int Block3EndHourWIB     = 6;
extern int Block3EndMinuteWIB   = 0;

datetime lastCandleTime = 0;
int lastSignal = 0;
datetime lastDeleteTime = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   Print("✅ EA aktif. Membaca sinyal dari: ", IndicatorName);
   Print("📏 StopsLevel broker: ", MarketInfo(Symbol(), MODE_STOPLEVEL), " point(s)");

   double buySignal  = iCustom(Symbol(), 0, IndicatorName, 0, 2);
   double sellSignal = iCustom(Symbol(), 0, IndicatorName, 1, 2);

   if (buySignal != EMPTY_VALUE && buySignal != 0) lastSignal = 1;
   else if (sellSignal != EMPTY_VALUE && sellSignal != 0) lastSignal = -1;
   else lastSignal = 0;

   lastCandleTime = Time[1];
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnTick()
{
   ManageProtection();
// Blok waktu 18:00–20:30 WIB → hapus semua pending order BUY/SELL STOP
if (IsInBlockedTimeWIB()) {
   for (int i = OrdersTotal() - 1; i >= 0; i--) {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) {
         if (OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber &&
            (OrderType() == OP_BUYSTOP || OrderType() == OP_SELLSTOP)) {
            bool deleted = OrderDelete(OrderTicket());
            if (deleted)
               Print("🛑 Pending order dihapus karena waktu terblokir: ", OrderTicket());
            else
               Print("❌ Gagal hapus pending order: ", OrderTicket(), " Error: ", GetLastError());
         }
      }
   }
   return; // ❌ STOP: Jangan lanjut proses sinyal apa pun
}

   if (OnlyOncePerCandle && Time[1] == lastCandleTime) return;
   lastCandleTime = Time[1];

   double buySignal  = iCustom(Symbol(), 0, IndicatorName, 0, 2);
   double sellSignal = iCustom(Symbol(), 0, IndicatorName, 1, 2);

   int currentSignal = 0;
   if (buySignal != EMPTY_VALUE && buySignal != 0) currentSignal = 1;
   else if (sellSignal != EMPTY_VALUE && sellSignal != 0) currentSignal = -1;

   if (currentSignal == 0 || currentSignal == lastSignal) return;

   bool hasActivePosition = false;
   if (MultiOrder == false)
   {
      for (int i = 0; i < OrdersTotal(); i++)
      {
         if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES) &&
             OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber)
         {
            if (OrderType() == OP_BUY || OrderType() == OP_SELL)
            {
               hasActivePosition = true;
               break;
            }
         }
      }
   }
   if (hasActivePosition)
   {
      Print("🔒 Ada posisi aktif. Tidak entry pending baru.");
      return;
   }

   bool valid = false;
   double entryPrice = 0, tpPrice = 0, slPrice = 0;
   double open = Open[1];
   double stopLossPips = StopLossPips;


   if (currentSignal == 1 && Close[1] > Open[1])
   {
      entryPrice = open + TakeProfitPips * Point;
      tpPrice    = entryPrice + TakeProfitPips * Point;
      slPrice    = entryPrice - stopLossPips * Point;
      valid = true;
   }
   else if (currentSignal == -1 && Close[1] < Open[1])
   {
      entryPrice = open - TakeProfitPips * Point;
      tpPrice    = entryPrice - TakeProfitPips * Point;
      slPrice    = entryPrice + stopLossPips * Point;
      valid = true;
   }

   if (!valid)
   {
      Print("⚠️ Arah candle tidak sesuai sinyal. Entry dibatalkan.");
      return;
   }

   double stopsLevel = MarketInfo(Symbol(), MODE_STOPLEVEL) * Point;
   int ticket, err;

   for (int i = 0; i < OrdersPerSignal; i++)
   {
      if (MathAbs(entryPrice - Bid) < stopsLevel || MathAbs(entryPrice - Ask) < stopsLevel)
      {
         Print("⚠️ Entry terlalu dekat. Gagal kirim order ke-", i + 1);
         continue;
      }

      if (currentSignal == 1)
      {
         ticket = OrderSend(Symbol(), OP_BUYSTOP, LotSize, entryPrice, Slippage, slPrice, tpPrice, "BUY STOP Entry", MagicNumber, 0, clrBlue);
         if (ticket > 0) Print("✅ BUY STOP order placed at ", entryPrice);
         else Print("❌ Gagal BUY STOP: Error ", GetLastError());
      }
      else if (currentSignal == -1)
      {
         ticket = OrderSend(Symbol(), OP_SELLSTOP, LotSize, entryPrice, Slippage, slPrice, tpPrice, "SELL STOP Entry", MagicNumber, 0, clrRed);
         if (ticket > 0) Print("✅ SELL STOP order placed at ", entryPrice);
         else Print("❌ Gagal SELL STOP: Error ", GetLastError());
      }
   }

   lastSignal = currentSignal;

   for (int j = OrdersHistoryTotal() - 1; j >= 0; j--)
   {
      if (OrderSelect(j, SELECT_BY_POS, MODE_HISTORY))
      {
         if (OrderSymbol() == Symbol() &&
             OrderMagicNumber() == MagicNumber &&
             (OrderType() == OP_BUY || OrderType() == OP_SELL) &&
             OrderProfit() > 0 &&
             OrderCloseTime() > lastDeleteTime &&
             MathAbs(OrderClosePrice() - OrderTakeProfit()) < (10 * Point))
         {
            Print("✅ TP tercapai. Pending orders akan dihapus.");
            DeletePendingOrders();
            lastDeleteTime = OrderCloseTime();
            break;
         }
      }
   }
}

//+------------------------------------------------------------------+
void DeletePendingOrders()
{
   //for (int i = OrdersTotal() - 1; i >= 0; i--)
   //{
   //   if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
   //   {
   //      if (OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber &&
   //          (OrderType() == OP_BUYSTOP || OrderType() == OP_SELLSTOP))
   //      {
   //         OrderDelete(OrderTicket());
   //      }
   //   }
   //}
}

//+------------------------------------------------------------------+
void ManageProtection()
{
   int err;
   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if (OrderSymbol() != Symbol() || OrderMagicNumber() != MagicNumber) continue;

      double profitPips;
      if (OrderType() == OP_BUY)
      {
         profitPips = (Bid - OrderOpenPrice()) / Point;
         if (BreakEvenPips > 0 && profitPips >= BreakEvenPips && OrderStopLoss() < OrderOpenPrice())
         {
            OrderModify(OrderTicket(), OrderOpenPrice(), OrderOpenPrice(), OrderTakeProfit(), 0, clrGreen);
         }

         if (TrailingStartPips > 0 && profitPips >= TrailingStartPips)
         {
            double trailSL = Bid - TrailingStepPips * Point;
            if (OrderStopLoss() < trailSL)
               OrderModify(OrderTicket(), OrderOpenPrice(), trailSL, OrderTakeProfit(), 0, clrYellow);
         }
      }
      else if (OrderType() == OP_SELL)
      {
         profitPips = (OrderOpenPrice() - Ask) / Point;
         if (BreakEvenPips > 0 && profitPips >= BreakEvenPips && (OrderStopLoss() > OrderOpenPrice() || OrderStopLoss() == 0))
         {
            OrderModify(OrderTicket(), OrderOpenPrice(), OrderOpenPrice(), OrderTakeProfit(), 0, clrGreen);
         }

         if (TrailingStartPips > 0 && profitPips >= TrailingStartPips)
         {
            double trailSL = Ask + TrailingStepPips * Point;
            if (OrderStopLoss() > trailSL || OrderStopLoss() == 0)
               OrderModify(OrderTicket(), OrderOpenPrice(), trailSL, OrderTakeProfit(), 0, clrYellow);
         }
      }
   }
}

bool IsInBlockedTimeWIB()
{
   datetime wibTime = TimeCurrent() + 7 * 3600;
   int hour   = TimeHour(wibTime);
   int minute = TimeMinute(wibTime);
   int currentMinute = hour * 60 + minute;

   // Blok waktu 1
   int block1Start = Block1StartHourWIB * 60 + Block1StartMinuteWIB;
   int block1End   = Block1EndHourWIB * 60 + Block1EndMinuteWIB;

   // Blok waktu 2
   int block2Start = Block2StartHourWIB * 60 + Block2StartMinuteWIB;
   int block2End   = Block2EndHourWIB * 60 + Block2EndMinuteWIB;

   // Blok waktu 3
   int block3Start = Block3StartHourWIB * 60 + Block3StartMinuteWIB;
   int block3End   = Block3EndHourWIB * 60 + Block3EndMinuteWIB;

   return (currentMinute >= block1Start && currentMinute <= block1End) ||
          (currentMinute >= block2Start && currentMinute <= block2End) ||
          (currentMinute >= block3Start && currentMinute <= block3End);
}

