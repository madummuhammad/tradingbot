//+------------------------------------------------------------------+
//|                   Agresive Scalper with Stop Loss               |
//+------------------------------------------------------------------+
#property strict

// Input parameters
extern double LotSize        = 0.1;
extern double Multiplier     = 2.0;    // Faktor martingale
extern int    Slippage       = 3;
extern int    TakeProfitPips = 30;     // TP per order (pips)
extern int    StopLossPips   = 90;     // SL per order (pips)
extern int    MagicNumber    = 12345;

// Ichimoku settings
extern int Tenkan    = 9;
extern int Kijun     = 26;
extern int SenkouB   = 52;

// Global
datetime lastBarTime = 0;

//+------------------------------------------------------------------+
//| Hitung rata-rata range candle                                   |
//+------------------------------------------------------------------+
double HitungJarakEntry()
{
   double totalRange = 0;
   int jumlahBar = 50;

   for (int i = 0; i < jumlahBar; i++)
      totalRange += High[i] - Low[i];

   return (totalRange / jumlahBar) / 4;
}

//+------------------------------------------------------------------+
//| Cek apakah pending order sudah ada di harga itu                 |
//+------------------------------------------------------------------+
bool IsOrderExist(double price)
{
   for (int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderType() == OP_BUYSTOP &&
             MathAbs(OrderOpenPrice() - price) < Point * 10)
            return true;
      }
   }
   return false;
}

//+------------------------------------------------------------------+
//| Hitung total profit dari order BUY                              |
//+------------------------------------------------------------------+
double TotalProfitBuy()
{
   double total = 0;
   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderType() == OP_BUY && OrderMagicNumber() == MagicNumber)
         {
            total += OrderProfit() + OrderSwap() + OrderCommission();
         }
      }
   }
   return total;
}

//+------------------------------------------------------------------+
//| Hitung jumlah order BUY                                         |
//+------------------------------------------------------------------+
int TotalBuyOrders()
{
   int total = 0;
   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderType() == OP_BUY && OrderMagicNumber() == MagicNumber)
         {
            total++;
         }
      }
   }
   return total;
}

//+------------------------------------------------------------------+
//| Ambil lot order BUY terakhir                                    |
//+------------------------------------------------------------------+
double GetLastBuyLot()
{
   double lastLot = LotSize;
   datetime lastTime = 0;

   for (int i = 0; i < OrdersTotal(); i++)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderType() == OP_BUY && OrderMagicNumber() == MagicNumber)
         {
            if (OrderOpenTime() > lastTime)
            {
               lastTime = OrderOpenTime();
               lastLot = OrderLots();
            }
         }
      }
   }
   return lastLot;
}

//+------------------------------------------------------------------+
//| Cek dan lakukan averaging jika floating loss                    |
//+------------------------------------------------------------------+
void CekDanAveraging()
{
   double totalProfit = TotalProfitBuy();
   int totalBuy       = TotalBuyOrders();

   if (totalProfit < 0 && totalBuy > 0)
   {
      double lastLot = GetLastBuyLot();
      double newLot = NormalizeDouble(lastLot * Multiplier, 2);

      double tpPrice = NormalizeDouble(Ask + TakeProfitPips * Point * 10, Digits);
      double slPrice = NormalizeDouble(Ask - StopLossPips * Point * 10, Digits);

      Print("📉 Floating Loss terdeteksi. Averaging BUY dengan lot: ", newLot);
      int ticket = OrderSend(Symbol(), OP_BUY, newLot, Ask, Slippage, slPrice, tpPrice,
                             "Averaging BUY", MagicNumber, 0, clrGreen);
      if (ticket < 0)
         Print("❌ Gagal averaging BUY. Error: ", GetLastError());
      else
         Print("✅ Averaging BUY @ ", Ask, " Lot: ", newLot, " SL: ", slPrice, " TP: ", tpPrice);
   }
}

//+------------------------------------------------------------------+
//| Filter Ichimoku: harga harus di atas Kumo                       |
//+------------------------------------------------------------------+
bool IsAboveKumo()
{
   double senkouA = iIchimoku(Symbol(), 0, Tenkan, Kijun, SenkouB, MODE_SENKOUSPANA, 0);
   double senkouB = iIchimoku(Symbol(), 0, Tenkan, Kijun, SenkouB, MODE_SENKOUSPANB, 0);

   double topCloud = MathMax(senkouA, senkouB);
   double bottomCloud = MathMin(senkouA, senkouB);

   return (Close[1] > topCloud);
}

//+------------------------------------------------------------------+
//| Main: OnTick                                                    |
//+------------------------------------------------------------------+
void OnTick()
{
   if (Time[0] == lastBarTime)
      return;

   lastBarTime = Time[0];

   // Syarat candle bullish
   if (Close[1] <= Open[1])
   {
      Print("⛔ Candle sebelumnya bukan bullish. Tidak entry.");
      return;
   }

   // Filter Ichimoku
   if (!IsAboveKumo())
   {
      Print("⚠️ Harga tidak di atas Kumo. Skip entry.");
      return;
   }

   double jarak     = HitungJarakEntry();
   double basePrice = Open[1];

   for (int i = 1; i <= 4; i++)
   {
      double entryPrice = NormalizeDouble(basePrice + i * jarak, Digits);

      if (!IsOrderExist(entryPrice))
      {
         double tpPrice = NormalizeDouble(entryPrice + TakeProfitPips * Point * 10, Digits);
         double slPrice = NormalizeDouble(entryPrice - StopLossPips * Point * 10, Digits);

         int ticket = OrderSend(Symbol(), OP_BUYSTOP, LotSize, entryPrice, Slippage,
                                slPrice, tpPrice, "Buy Stop ke-" + IntegerToString(i),
                                MagicNumber, 0, clrBlue);

         if (ticket < 0)
            Print("❌ Gagal pasang BUYSTOP ke-", i, " Error: ", GetLastError());
         else
            Print("✅ BUYSTOP ke-", i, " di ", entryPrice, " SL: ", slPrice, " TP: ", tpPrice);
      }
   }

   CekDanAveraging();
}
