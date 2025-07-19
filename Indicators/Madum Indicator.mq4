#property indicator_chart_window
#property strict

extern int    DotSize         = 3;
extern color  UpColor         = clrLime;
extern color  DownColor       = clrRed;
extern int    MaxBarsToDraw   = 500;

// RSI settings
extern int    RSI_Period      = 14;
extern double RSI_Overbought  = 70;
extern double RSI_Oversold    = 30;

// MA settings
extern int    MA_Period       = 10;
extern int    ConfirmBars     = 2;

int OnInit()
{
   return INIT_SUCCEEDED;
}

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   // Pastikan cukup data
   if (rates_total <= MA_Period + ConfirmBars + 2)
      return rates_total;

   int limit = MathMin(rates_total - MA_Period - ConfirmBars - 2, MaxBarsToDraw);

   for (int i = limit; i >= 1; i--)  // mulai dari 1, hindari candle aktif (i=0)
   {
      // Cegah akses out of range
      if (i + 1 >= rates_total) continue;

      string objName = "EndDot_" + IntegerToString(i);
      ObjectDelete(0, objName);

      // --- RSI
      double rsi = iRSI(NULL, 0, RSI_Period, PRICE_CLOSE, i);
      if (rsi == EMPTY_VALUE) continue;

      // --- MA Slope
      double ma_now  = iMA(NULL, 0, MA_Period, 0, MODE_EMA, PRICE_CLOSE, i);
      double ma_prev = iMA(NULL, 0, MA_Period, 0, MODE_EMA, PRICE_CLOSE, i+1);

      // --- Volume konfirmasi
      bool highVolume = volume[i] > volume[i+1] * 1.5;

      // --- Pola Candlestick
      bool bearishEngulfing = close[i] < open[i] && open[i] > close[i+1] && close[i] < open[i+1];
      bool shootingStar = (high[i] - MathMax(open[i], close[i])) > (MathAbs(open[i]-close[i]) * 2) &&
                          (MathMin(open[i], close[i]) - low[i]) < (MathAbs(open[i]-close[i]) * 0.5);

      // --- Sinyal
      bool bullishReversal = rsi < RSI_Oversold && ma_now > ma_prev && close[i] > open[i];
      bool bearishReversal = rsi > RSI_Overbought && ma_now < ma_prev && (bearishEngulfing || shootingStar);

      // --- Dot Penanda
      if (bearishReversal && highVolume)
      {
         ObjectCreate(0, objName, OBJ_ARROW, 0, time[i], high[i] + 10 * Point);
         ObjectSetInteger(0, objName, OBJPROP_ARROWCODE, 159);
         ObjectSetInteger(0, objName, OBJPROP_COLOR, DownColor);
         ObjectSetInteger(0, objName, OBJPROP_WIDTH, DotSize);
      }
      else if (bullishReversal && highVolume)
      {
         ObjectCreate(0, objName, OBJ_ARROW, 0, time[i], low[i] - 10 * Point);
         ObjectSetInteger(0, objName, OBJPROP_ARROWCODE, 159);
         ObjectSetInteger(0, objName, OBJPROP_COLOR, UpColor);
         ObjectSetInteger(0, objName, OBJPROP_WIDTH, DotSize);
      }
   }

   return rates_total;
}
