//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                 SimpleAI_Demo.mq5 |
//|            Minimal EA demonstrating both AI facade patterns      |
//+------------------------------------------------------------------+
#property copyright "AI Libraries"
#property version   "1.00"
#property strict

#include <Trade/Trade.mqh>

// Optional: provide trading-hours/news stubs for the 128K flow
#define AI_FACADE_HAS_TRADING_HOURS
#define AI_FACADE_HAS_NEWS_BLOCK

#include "include/AI128K.mqh"
#include "include/AICompact.mqh"

// Global AI manager and shared context
MultiModelAIManager g_aiManager;
string              g_chartSymbol;

// Exposed for logging stats in managers
int      g_lastLogCleanupDeleted = 0;
datetime g_lastLogCleanupTime = 0;

// Inputs
input string OpenRouterApiKey   = "";
input string BackupOpenRouterKey = "";
input string PrimaryAIModel     = "z-ai/glm-4.5-air:free";
input string FallbackModel1     = "qwen/qwen3-coder:free";
input string FallbackModel2     = "moonshotai/kimi-k2:free";
input bool   UseCompactFlow     = false;     // false = 128K flow, true = Compact flow
input bool   EnableTrading      = false;     // For downstream logic that checks this flag

// Implement the stubs promised by the macros above
bool IsWithinTradingHours() { return true; }
bool IsWithinNewsBlockWindow() { return false; }

int OnInit()
{
  g_chartSymbol = Symbol();

  if(StringLen(OpenRouterApiKey) == 0)
  {
    Print("❌ OpenRouter API key missing (set in EA inputs)");
    return INIT_PARAMETERS_INCORRECT;
  }

  // Initialize AI manager with model list and timeouts
  if(!g_aiManager.Initialize(OpenRouterApiKey, 60, 3, NULL,
                             PrimaryAIModel, FallbackModel1, FallbackModel2, "", false))
  {
    Print("❌ Failed to initialize MultiModelAIManager");
    return INIT_FAILED;
  }
  g_aiManager.SetOpenRouterApiKey(OpenRouterApiKey);
  if(StringLen(BackupOpenRouterKey) > 0)
    g_aiManager.SetBackupOpenRouterApiKey(BackupOpenRouterKey);

  // Initialize selected facade
  bool ok = false;
  if(UseCompactFlow)
    ok = AICompact_Init();
  else
    ok = AI128K_Init();
  
  if(!ok)
  {
    Print("❌ Facade initialization failed");
    return INIT_FAILED;
  }

  Print("✅ SimpleAI_Demo initialized (Mode: ", (UseCompactFlow ? "COMPACT" : "128K"), ")");
  return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
  // Clean up manager
  if(g_aiManager.IsInitialized())
    g_aiManager.Shutdown();
}

void OnTick()
{
  if(UseCompactFlow)
    AICompact_OnNewBarM5();
  else
    AI128K_OnNewBarM5();
}
