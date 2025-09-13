//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                 AICompact.mqh   |
//|          Simple facade for compact (token‑efficient) AI flow    |
//+------------------------------------------------------------------+

#ifndef AI_COMPACT_FACADE_MQH
#define AI_COMPACT_FACADE_MQH

#include <Trade/Trade.mqh>
#include "include/Core/MultiModelAIManager.mqh"
#include "include/Core/DecisionParser.mqh"
#include "include/Core/TradeExecutor.mqh"
#include "RefinedAIImplementation.mqh"
#include "RefinedAIFunctions.mqh"

// Provided by the EA
extern MultiModelAIManager g_aiManager;
extern string              g_chartSymbol;

// Lightweight configuration used by the refined flow
struct ModelConfig
{
  string modelName; // for logs / future switching
  int    maxChars;  // prompt truncation limit
  double temperature;
};

// Minimal request state for the refined flow
enum REQ_STATE
{
  REQ_STATE_IDLE = 0,
  REQ_STATE_REQUESTING = 1
};

struct DecisionState
{
  int      state;
  bool     awaitingResponse;
  datetime lastDecisionBar;
  int      activeModelIndex;
  string   correlationId;
};

// Globals consumed by RefinedAIFunctions.mqh
DecisionParser   g_decisionParser;
TradeExecutor*   g_tradeExecutor = NULL;
ModelConfig      g_modelConfigs[3];
DecisionState    g_decisionState;

// Internal singletons used to initialize TradeExecutor
static RiskManager     s_riskManager;

// Initialize the compact flow components
bool AICompact_Init()
{
  // Basic parser init
  if(!g_decisionParser.Initialize())
  {
    Print("❌ DecisionParser initialization failed");
    return false;
  }

  // Risk manager with sensible defaults (risk per trade 2%, daily 6%, weekly 15%, monthly 30%, DD 20%, max 3 positions)
  if(!s_riskManager.Initialize(2.0, 6.0, 15.0, 30.0, 20.0, 3))
  {
    Print("❌ RiskManager initialization failed");
    return false;
  }

  // Trade executor (no external news filter by default)
  if(g_tradeExecutor == NULL)
    g_tradeExecutor = new TradeExecutor();
  if(g_tradeExecutor == NULL)
  {
    Print("❌ TradeExecutor allocation failed");
    return false;
  }
  if(!g_tradeExecutor.Initialize(0, &s_riskManager, NULL, NULL))
  {
    Print("❌ TradeExecutor initialization failed");
    return false;
  }

  // Default model configs (used for prompt length and logging)
  g_modelConfigs[0].modelName = "primary";   g_modelConfigs[0].maxChars = 1800; g_modelConfigs[0].temperature = 0.0;
  g_modelConfigs[1].modelName = "fallback1"; g_modelConfigs[1].maxChars = 1800; g_modelConfigs[1].temperature = 0.0;
  g_modelConfigs[2].modelName = "fallback2"; g_modelConfigs[2].maxChars = 1800; g_modelConfigs[2].temperature = 0.0;

  // Reset decision state
  g_decisionState.state = REQ_STATE_IDLE;
  g_decisionState.awaitingResponse = false;
  g_decisionState.lastDecisionBar = 0;
  g_decisionState.activeModelIndex = 0;
  g_decisionState.correlationId = "";

  Print("✅ AICompact initialized");
  return true;
}

// Call on new M5 bar to run compact analysis
void AICompact_OnNewBarM5()
{
  static datetime lastBar = 0;
  datetime curBar = iTime(_Symbol, PERIOD_M5, 0);
  if(curBar <= 0 || curBar == lastBar)
    return;
  lastBar = curBar;
  TriggerRefinedAIAnalysis();
}

#endif // AI_COMPACT_FACADE_MQH

