//+------------------------------------------------------------------+
//|         Agresive Scalper with Market Order + SL/TP Dinamis     |
//+------------------------------------------------------------------+
#property strict

// Input parameters
extern double LotSize        = 0.1;
extern int    Slippage       = 3;
extern int    TakeProfitPips = 150;   // TP dalam pip
extern int    MagicNumber    = 12345;

// Jam aktif dalam WIB
extern int JamMulaiWIB   = 14;  
extern int JamSelesaiWIB = 18;  
extern int GMTOffset     = 7;   // GMT Offset server

// Global
datetime lastBarTime = 0;

//+------------------------------------------------------------------+
//| Cek waktu aktif WIB                                             |
//+------------------------------------------------------------------+
bool IsActiveWIBTime()
{
   datetime now       = TimeCurrent();
   int hourServer     = TimeHour(now);
   int hourWIB        = hourServer + GMTOffset;

   if (hourWIB >= 24) hourWIB -= 24;
   if (hourWIB < 0)   hourWIB += 24;

   if (JamMulaiWIB <= JamSelesaiWIB)
      return (hourWIB >= JamMulaiWIB && hourWIB < JamSelesaiWIB);
   else
      return (hourWIB >= JamMulaiWIB || hourWIB < JamSelesaiWIB);
}

//+------------------------------------------------------------------+
//| OnTick                                                           |
//+------------------------------------------------------------------+
void OnTick()
{
   if (!IsActiveWIBTime())
   {
      Print("⏱️ Di luar jam aktif WIB (", JamMulaiWIB, ":00 - ", JamSelesaiWIB, ":00).");
      return;
   }

   // Jalankan hanya saat ada candle baru
   if (Time[1] == lastBarTime)
      return;

   lastBarTime = Time[1];

   // Cek apakah candle sebelumnya bullish (hijau)
   if (Close[1] <= Open[1])
   {
      Print("🔴 Candle sebelumnya tidak bullish. Tidak entry.");
      return;
   }

   double entryPrice = Ask;
   double sl         = NormalizeDouble(Low[1] - (10 * Point), Digits); // buffer kecil di bawah Low
   double tp         = NormalizeDouble(High[1] + (TakeProfitPips * Point * 10), Digits); // TP 150 pip

   int ticket = OrderSend(Symbol(), OP_BUY, LotSize, entryPrice, Slippage, sl, tp,
                          "Buy Market dari candle hijau", MagicNumber, 0, clrGreen);

   if (ticket < 0)
      Print("❌ Gagal entry BUY. Error: ", GetLastError());
   else
      Print("✅ BUY dieksekusi @", entryPrice, " | SL: ", sl, " | TP: ", tp);
}
