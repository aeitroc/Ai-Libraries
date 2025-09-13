//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                    AI128K.mqh   |
//|                Simple facade for 128K-context AI flow           |
//+------------------------------------------------------------------+

#ifndef AI_128K_FACADE_MQH
#define AI_128K_FACADE_MQH

#include <Trade/Trade.mqh>
#include "include/Core/MultiModelAIManager.mqh"
#include "New128KTradingLogic.mqh"

// These globals must be provided by the EA
extern MultiModelAIManager g_aiManager;
extern string              g_chartSymbol;

// Optional stubs (define these macros in your EA to provide your own)
#ifndef AI_FACADE_HAS_TRADING_HOURS
bool IsWithinTradingHours() { return true; }
#endif

#ifndef AI_FACADE_HAS_NEWS_BLOCK
bool IsWithinNewsBlockWindow() { return false; }
#endif

// Initialize the 128K logic module
bool AI128K_Init()
{
  return Initialize128KTradingLogic();
}

// Call on new M5 bar to run analysis and trading
void AI128K_OnNewBarM5()
{
  static datetime lastBar = 0;
  datetime curBar = iTime(_Symbol, PERIOD_M5, 0);
  if(curBar <= 0 || curBar == lastBar)
    return;
  lastBar = curBar;
  Execute128KTradingLogic();
}

#endif // AI_128K_FACADE_MQH

