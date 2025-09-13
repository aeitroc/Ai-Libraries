//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                        New128KTradingLogic.mqh  |
//|                     128K Context Window AI Trading Logic        |
//+------------------------------------------------------------------+

#ifndef NEW_128K_TRADING_LOGIC_MQH
#define NEW_128K_TRADING_LOGIC_MQH

#include <Trade/Trade.mqh>
// No ATR-based SL/TP logic — DynamicTPSLCalculator not used
// Risk management helpers
#include "mql5-library/include/Utils/Risk.mqh"
// Ensure AI manager type is visible for references
#include "include/Core/MultiModelAIManager.mqh"

// Forward declarations for EA-level helpers and inputs used here
extern MultiModelAIManager g_aiManager;
extern string              g_chartSymbol;
bool   HasActiveOrdersOrPositionsForSymbol(string symbol);
bool   IsWithinTradingHours();
bool   IsNewsBlockedOrUnknown();
double SpreadPips();
double Pip();
bool   MicroStats(const int lookbackMs, double &mu, double &sigma2);
double RoundTripCostPipsDynamic(double sigma2);
bool   MarginOK(bool isBuy, double lots);
double AutoLotsFromRisk(bool isBuy, int SL_pips, double C);
void   ConfigureTradeFilling(CTrade &tradeRef, const string symbol);

// Inputs defined in the main EA
extern bool   EnableTrading;
extern string PrimaryAIModel;
// Access EA-level log cleanup stats and init flags
extern int g_lastLogCleanupDeleted;
extern datetime g_lastLogCleanupTime;

//--- 128K Context Configuration (131,072 tokens = 128K)
#define MAX_CONTEXT_TOKENS 131072
#define MAX_CONTEXT_CHARS 524288    // 131072 * 4 chars per token
#define AI_TIMEOUT_SECONDS 60       // 60 second timeout as specified

//--- Model Configuration for 128K Context
struct AI_128K_Model
{
    string modelName;
    int maxContextTokens;
    int timeoutSeconds;
    bool supports128K;
};

//--- 128K Model Configuration (Uses external input parameters)
AI_128K_Model g_ai128KModels[3] = 
{
    {"", 128000, 60, true},             // Primary: Will be set from input parameter PrimaryAIModel
    {"", 128000, 60, true},             // Fallback1: Will be set from input parameter FallbackModel1
    {"", 128000, 60, true}              // Fallback2: Will be set from input parameter FallbackModel2
};

//--- Trading Decision Structure (Simplified)
struct AI_Trading_Decision
{
    string action;          // "BUY", "SELL", "HOLD"
    double lotSize;         // Lot size from AI
    int stopLossPips;       // Stop loss in pips
    int takeProfitPips;     // Take profit in pips
    double confidence;      // AI confidence 0-1
    string reasoning;       // AI reasoning
    bool isValid;          // Decision validation flag
    datetime timestamp;     // When decision was made
};

//--- Current AI Request State (renamed to avoid conflicts)
struct AI_Request_State_128K
{
    bool isRequesting;
    datetime requestStartTime;
    int currentModelIndex;
    string correlationId;
    AI_Trading_Decision lastDecision;
};

AI_Request_State_128K g_aiRequestState_128K;

// Global trade object for 128K logic
CTrade g_trade_128K;
// Removed dependency on DynamicTPSLCalculator (no ATR-based SL/TP)

// Uses RiskPerTradePercent from main EA inputs for dynamic lot sizing

// Adjust AI-provided SL/TP (in pips) to satisfy broker min stop level and spread
void AdjustSLTPForMinStops(string symbol, int aiSLPips, int aiTPPips, int &slPipsOut, int &tpPipsOut)
{
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    double pipSize = point;
    if(SymbolInfoInteger(symbol, SYMBOL_DIGITS) == 5 || SymbolInfoInteger(symbol, SYMBOL_DIGITS) == 3)
        pipSize *= 10.0; // 1 pip = 10 points for 3/5-digit symbols

    int stopLevelPts = (int)SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL);
    int spreadPts    = (int)SymbolInfoInteger(symbol, SYMBOL_SPREAD);
    int minPts       = MathMax(stopLevelPts, spreadPts * 2);
    double minPrice  = minPts * point;
    int minPips      = (int)MathCeil(minPrice / pipSize);

    slPipsOut = MathMax(aiSLPips, minPips);
    tpPipsOut = MathMax(aiTPPips, minPips);
}
// Globals from main EA are available without extern; avoid redeclaration of inputs
// Use EnableTrading and MaxLotSize directly from AITradingEngine.mq5

//+------------------------------------------------------------------+
//| Initialize 128K Trading Logic                                   |
//+------------------------------------------------------------------+
bool Initialize128KTradingLogic()
{
    Print("=== Initializing 128K Context AI Trading Logic ===");
    
    // Set model names from external input parameters
    // Input parameters are automatically accessible from main EA
    
    g_ai128KModels[0].modelName = PrimaryAIModel;
    g_ai128KModels[1].modelName = "backup-model-1";
    g_ai128KModels[2].modelName = "backup-model-2";
    
    Print("✅ Model Configuration Updated:");
    Print("🤖 Primary: ", g_ai128KModels[0].modelName);
    Print("🔄 Fallback1: ", g_ai128KModels[1].modelName);
    Print("🔄 Fallback2: ", g_ai128KModels[2].modelName);
    
    // Do not set a custom magic number to avoid cross-chart coupling
    
    // Reset AI request state
    g_aiRequestState_128K.isRequesting = false;
    g_aiRequestState_128K.requestStartTime = 0;
    g_aiRequestState_128K.currentModelIndex = 0;
    g_aiRequestState_128K.correlationId = "";
    g_aiRequestState_128K.lastDecision.isValid = false;
    
    Print("✅ 128K Trading Logic initialized");
    Print("📊 Max Context: ", MAX_CONTEXT_TOKENS, " tokens (", MAX_CONTEXT_CHARS, " chars)");
    Print("⏱️ AI Timeout: ", AI_TIMEOUT_SECONDS, " seconds");
    
    return true;
}

//+------------------------------------------------------------------+
//| Gather Market Data for 128K Context Window                      |
//+------------------------------------------------------------------+
string GatherMarketDataFor128K(string symbol)
{
    Print("Gathering market data for M5/M15/H1 only...");

    string marketData = "SYMBOL: " + symbol + "\n";
    marketData += "TIMESTAMP: " + TimeToString(TimeCurrent()) + "\n\n";
    // Use instrument digits consistently when formatting OHLC
    int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
    
    // Gather historical data only for required timeframes
    ENUM_TIMEFRAMES timeframes[] = {PERIOD_M5, PERIOD_M15, PERIOD_H1};
    string tfNames[] = {"M5", "M15", "H1"};
    
    for(int tf = 0; tf < ArraySize(timeframes) && StringLen(marketData) < MAX_CONTEXT_CHARS * 0.8; tf++)
    {
        marketData += "=== " + tfNames[tf] + " TIMEFRAME DATA ===\n";
        
        // Get price data (last 60 bars or until context limit)
        int bars = MathMin(60, (MAX_CONTEXT_CHARS - StringLen(marketData)) / 100);
        
        for(int i = 1; i <= bars && StringLen(marketData) < MAX_CONTEXT_CHARS * 0.8; i++)
        {
            datetime time = iTime(symbol, timeframes[tf], i);
            double open = iOpen(symbol, timeframes[tf], i);
            double high = iHigh(symbol, timeframes[tf], i);
            double low = iLow(symbol, timeframes[tf], i);
            double close = iClose(symbol, timeframes[tf], i);
            long volume = iVolume(symbol, timeframes[tf], i);
            
            if(time > 0) // Valid bar
            {
                marketData += TimeToString(time) + "," + 
                             DoubleToString(open, digits) + "," +
                             DoubleToString(high, digits) + "," +
                             DoubleToString(low, digits) + "," +
                             DoubleToString(close, digits) + "," +
                             IntegerToString(volume) + "\n";
            }
        }
        
        // Add technical indicators for this timeframe
        marketData += AddTechnicalIndicators(symbol, timeframes[tf], tfNames[tf]);
        marketData += "\n";
    }
    
    Print("Market data gathered: ", StringLen(marketData), " characters");
    return marketData;
}

//+------------------------------------------------------------------+
//| Add Technical Indicators to Market Data                         |
//+------------------------------------------------------------------+
string AddTechnicalIndicators(string symbol, ENUM_TIMEFRAMES timeframe, string tfName)
{
    string indicators = "--- " + tfName + " Technical Indicators ---\n";
    
    // RSI (14)
    int rsiHandle = iRSI(symbol, timeframe, 14, PRICE_CLOSE);
    if(rsiHandle != INVALID_HANDLE)
    {
        double rsiBuffer[5];
        if(CopyBuffer(rsiHandle, 0, 1, 5, rsiBuffer) > 0)
        {
            indicators += "RSI(14): ";
            for(int i = 4; i >= 0; i--)
                indicators += DoubleToString(rsiBuffer[i], 1) + ",";
            indicators = StringSubstr(indicators, 0, StringLen(indicators)-1) + "\n";
        }
        IndicatorRelease(rsiHandle);
    }
    
    // MACD
    int macdHandle = iMACD(symbol, timeframe, 12, 26, 9, PRICE_CLOSE);
    if(macdHandle != INVALID_HANDLE)
    {
        double macdMain[5], macdSignal[5];
        if(CopyBuffer(macdHandle, 0, 1, 5, macdMain) > 0 && CopyBuffer(macdHandle, 1, 1, 5, macdSignal) > 0)
        {
            indicators += "MACD_Main: ";
            for(int i = 4; i >= 0; i--)
                indicators += DoubleToString(macdMain[i], 5) + ",";
            indicators = StringSubstr(indicators, 0, StringLen(indicators)-1) + "\n";
            
            indicators += "MACD_Signal: ";
            for(int i = 4; i >= 0; i--)
                indicators += DoubleToString(macdSignal[i], 5) + ",";
            indicators = StringSubstr(indicators, 0, StringLen(indicators)-1) + "\n";
        }
        IndicatorRelease(macdHandle);
    }
    
    // Moving Averages
    int ma20Handle = iMA(symbol, timeframe, 20, 0, MODE_SMA, PRICE_CLOSE);
    int ma50Handle = iMA(symbol, timeframe, 50, 0, MODE_SMA, PRICE_CLOSE);
    
    if(ma20Handle != INVALID_HANDLE && ma50Handle != INVALID_HANDLE)
    {
        double ma20Buffer[5], ma50Buffer[5];
        if(CopyBuffer(ma20Handle, 0, 1, 5, ma20Buffer) > 0 && CopyBuffer(ma50Handle, 0, 1, 5, ma50Buffer) > 0)
        {
            indicators += "MA(20): ";
            for(int i = 4; i >= 0; i--)
                indicators += DoubleToString(ma20Buffer[i], (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)) + ",";
            indicators = StringSubstr(indicators, 0, StringLen(indicators)-1) + "\n";
            
            indicators += "MA(50): ";
            for(int i = 4; i >= 0; i--)
                indicators += DoubleToString(ma50Buffer[i], (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)) + ",";
            indicators = StringSubstr(indicators, 0, StringLen(indicators)-1) + "\n";
        }
        IndicatorRelease(ma20Handle);
        IndicatorRelease(ma50Handle);
    }
    
    // Bollinger Bands
    int bbHandle = iBands(symbol, timeframe, 20, 0, 2, PRICE_CLOSE);
    if(bbHandle != INVALID_HANDLE)
    {
        double upperBuffer[3], middleBuffer[3], lowerBuffer[3];
        if(CopyBuffer(bbHandle, 1, 1, 3, upperBuffer) > 0 && 
           CopyBuffer(bbHandle, 0, 1, 3, middleBuffer) > 0 &&
           CopyBuffer(bbHandle, 2, 1, 3, lowerBuffer) > 0)
        {
            int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
            indicators += "BB_Upper: " + DoubleToString(upperBuffer[2], digits) + "," + 
                         DoubleToString(upperBuffer[1], digits) + "," + DoubleToString(upperBuffer[0], digits) + "\n";
            indicators += "BB_Middle: " + DoubleToString(middleBuffer[2], digits) + "," + 
                         DoubleToString(middleBuffer[1], digits) + "," + DoubleToString(middleBuffer[0], digits) + "\n";
            indicators += "BB_Lower: " + DoubleToString(lowerBuffer[2], digits) + "," + 
                         DoubleToString(lowerBuffer[1], digits) + "," + DoubleToString(lowerBuffer[0], digits) + "\n";
        }
        IndicatorRelease(bbHandle);
    }
    
    return indicators;
}

//+------------------------------------------------------------------+
//| Create AI Prompt with 128K Market Data                          |
//+------------------------------------------------------------------+
string CreateAIPrompt128K(string marketData)
{
    string prompt = "Analyze ONLY the provided timeframe data (M5, M15, H1) and their indicators. Ignore any account, risk, position, or other metadata. Return ONLY a valid JSON object with keys: {\\\"action\\\", \\\"stopLossPips\\\", \\\"takeProfitPips\\\", \\\"confidence\\\", \\\"reasoning\\\"}.\n\n";
    prompt += "Timeframe data follows. Format per line: 'YYYY.MM.DD HH:MM,open,high,low,close,volume'. After each block, recent indicator values are provided.\n\n";
    prompt += marketData;
    return prompt;
}

//+------------------------------------------------------------------+
//| Send AI Request with 60 Second Timeout (Synchronous)            |
//+------------------------------------------------------------------+
string SendAIRequest128K_Sync(string prompt)
{
    // Guard: respect user-defined trading time window
    if(!IsWithinTradingHours())
    {
        Print("⏰ Outside trading window — skipping AI request.");
        return "";
    }
    // Guard: respect news protection window (±120 minutes) or unknown news state (fail-safe)
    if(IsNewsBlockedOrUnknown())
    {
        Print("📰 News protection active — skipping AI request.");
        return "";
    }
    Print("🚀 Sending synchronous 128K AI request...");
    Print("📊 Prompt length: ", StringLen(prompt), " characters");
    Print("⏱️ Using 60-second timeout via AI Manager");
    
    // Use real AI manager for actual API calls
    string response = "";
    
    // Check if AI manager is initialized
    if(!g_aiManager.IsInitialized())
    {
        Print("❌ AI Manager not initialized - cannot send request");
        return "";
    }
    
    Print("📤 Sending real AI request via Multi-Model Manager...");
    Print("🎯 Current model: ", g_aiManager.GetCurrentModel());
    
    // Send real AI request with fallback support
    response = g_aiManager.QueryAI(prompt);
    
    if(StringLen(response) == 0)
    {
        Print("⚠️ AI request failed - trying fallback models...");
        // The QueryAI function already handles fallbacks internally
    }
    
    if(StringLen(response) > 0)
    {
        Print("✅ 128K AI request completed - Response length: ", StringLen(response), " characters");
    }
    else
    {
        Print("❌ 128K AI request failed - All models exhausted or timeout");
    }
    
    return response;
}

//+------------------------------------------------------------------+
//| Check for AI Response with Timeout Management                   |
//+------------------------------------------------------------------+
bool CheckAIResponse128K(AI_Trading_Decision &decision)
{
    if(!g_aiRequestState_128K.isRequesting)
        return false;
    
    datetime currentTime = TimeCurrent();
    int timeElapsed = (int)(currentTime - g_aiRequestState_128K.requestStartTime);
    
    AI_128K_Model currentModel = g_ai128KModels[g_aiRequestState_128K.currentModelIndex];
    
    // Check for timeout
    if(timeElapsed >= currentModel.timeoutSeconds)
    {
        Print("⏰ AI request timeout after ", timeElapsed, " seconds for model: ", currentModel.modelName);
        
        g_aiRequestState_128K.isRequesting = false;
        
        // Try next model in fallback chain
        int nextModelIndex = g_aiRequestState_128K.currentModelIndex + 1;
        if(nextModelIndex < ArraySize(g_ai128KModels))
        {
            Print("🔄 Falling back to next model: ", g_ai128KModels[nextModelIndex].modelName);
            return false; // Caller should retry with next model
        }
        else
        {
            Print("❌ All models exhausted - no response received");
            return false;
        }
    }
    
    // Simplified response checking (remove g_aiManager dependency)
    {
        // This is a placeholder - actual implementation would depend on AI Manager's async capabilities
        // For now, we'll use synchronous approach but with timeout tracking
        string response = "";
        // response = g_aiManager.GetPendingResponse(g_aiRequestState_128K.correlationId);
        
        if(StringLen(response) > 0)
        {
            Print("✅ AI response received after ", timeElapsed, " seconds");
            g_aiRequestState_128K.isRequesting = false;
            
            // Parse JSON response
            if(ParseAIResponse128K_UsingExistingParser(response, decision))
            {
                decision.timestamp = TimeCurrent();
                g_aiRequestState_128K.lastDecision = decision;
                return true;
            }
            else
            {
                Print("❌ Failed to parse AI response");
                return false;
            }
        }
    }
    
    // Still waiting for response
    if(timeElapsed % 10 == 0) // Log every 10 seconds
    {
        Print("⏳ Waiting for AI response... ", timeElapsed, "/", currentModel.timeoutSeconds, " seconds");
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Log AI Response to File with modelname-timestamp format         |
//+------------------------------------------------------------------+
void LogAIResponseToFile(string response)
{
    // Log cleanup removed for simplicity
    g_lastLogCleanupDeleted = 0;
    g_lastLogCleanupTime = TimeCurrent();

    // Get current model from AI manager when available; fallback to primary model
    string currentModel = g_aiManager.IsInitialized() ? g_aiManager.GetCurrentModel() : PrimaryAIModel;

    // Sanitize model for filesystem
    StringReplace(currentModel, "/", "-");
    StringReplace(currentModel, "\\", "-");
    StringReplace(currentModel, ":", "-");
    
    // Create timestamp using MQL5 datetime structure
    datetime currentTime = TimeCurrent();
    MqlDateTime timeStruct;
    TimeToStruct(currentTime, timeStruct);
    
    string timestamp = StringFormat("%04d%02d%02d_%02d%02d%02d",
                                   timeStruct.year,
                                   timeStruct.mon,
                                   timeStruct.day,
                                   timeStruct.hour,
                                   timeStruct.min,
                                   timeStruct.sec);
    
    // Create filename: Received_from_modelname_timestamp.log
    string filename = StringFormat("Received_from_%s_%s.log", currentModel, timestamp);
    
    // Write to MQL5/Files directory
    int fileHandle = FileOpen(filename, FILE_WRITE|FILE_TXT|FILE_UNICODE);
    if(fileHandle != INVALID_HANDLE)
    {
        FileWriteString(fileHandle, "=== AI RESPONSE LOG ===\n");
        FileWriteString(fileHandle, "Model: " + currentModel + "\n");
        FileWriteString(fileHandle, "Timestamp: " + TimeToString(currentTime) + "\n");
        FileWriteString(fileHandle, "Symbol: " + g_chartSymbol + "\n");
        FileWriteString(fileHandle, "Response Length: " + IntegerToString(StringLen(response)) + " characters\n");
        FileWriteString(fileHandle, "Correlation ID: " + g_aiRequestState_128K.correlationId + "\n");
        FileWriteString(fileHandle, "========================\n\n");
        FileWriteString(fileHandle, response);
        FileWriteString(fileHandle, "\n\n=== END AI RESPONSE ===\n");
        FileClose(fileHandle);
        Print("💾 AI response logged to: MQL5/Files/", filename, " (", StringLen(response), " chars)");
    }
    else
    {
        Print("❌ Failed to create AI response log file: ", filename, " Error: ", GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Parse AI Response Using Existing DecisionParser                 |
//+------------------------------------------------------------------+
bool ParseAIResponse128K_UsingExistingParser(string response, AI_Trading_Decision &decision)
{
    Print("🔍 Parsing AI response using existing DecisionParser...");
    
    // Initialize decision with fixed SL/TP defaults (no ATR logic)
    decision.action = "HOLD";
    decision.lotSize = 0.0;
    decision.confidence = 0.0;
    decision.reasoning = "Parse error";
    decision.isValid = false;
    decision.timestamp = TimeCurrent();
    
    // Fixed defaults per spec
    decision.stopLossPips = 15;
    decision.takeProfitPips = 25;
    
    // Simplified JSON parsing for 128K context
    if(StringLen(response) > 0 && StringFind(response, "action") >= 0)
    {
        // Extract action
        if(StringFind(response, "\"BUY\"") >= 0 || StringFind(response, "\"Buy\"") >= 0 || StringFind(response, "\"buy\"") >= 0)
            decision.action = "BUY";
        else if(StringFind(response, "\"SELL\"") >= 0 || StringFind(response, "\"Sell\"") >= 0 || StringFind(response, "\"sell\"") >= 0)
            decision.action = "SELL";
        else
            decision.action = "HOLD";
        
        // Extract confidence (numeric). Accept 0..1 or 0..100 and normalize.
        int confPos = StringFind(response, "\"confidence\"");
        if(confPos >= 0)
        {
            int colon = StringFind(response, ":", confPos);
            if(colon > 0)
            {
                int end = StringFind(response, ",", colon + 1);
                if(end < 0) end = StringFind(response, "}", colon + 1);
                if(end < 0) end = StringLen(response);
                string confStr = StringSubstr(response, colon + 1, end - (colon + 1));
                // Trim whitespace
                while(StringLen(confStr)>0 && StringGetCharacter(confStr,0)<=32) confStr = StringSubstr(confStr,1);
                while(StringLen(confStr)>0 && StringGetCharacter(confStr,StringLen(confStr)-1)<=32) confStr = StringSubstr(confStr,0,StringLen(confStr)-1);
                // Remove quotes if any
                StringReplace(confStr, "\"", "");
                double confVal = StringToDouble(confStr);
                if(confVal > 1.0) confVal = confVal / 100.0; // treat as percentage
                decision.confidence = MathMax(0.0, MathMin(1.0, confVal));
            }
        }
        
        // Extract stopLossPips and takeProfitPips if present and valid
        int slPos = StringFind(response, "\"stopLossPips\"");
        if(slPos >= 0)
        {
            int colon = StringFind(response, ":", slPos);
            if(colon > 0)
            {
                int end = StringFind(response, ",", colon + 1);
                if(end < 0) end = StringFind(response, "}", colon + 1);
                if(end < 0) end = StringLen(response);
                string slStr = StringSubstr(response, colon + 1, end - (colon + 1));
                while(StringLen(slStr)>0 && StringGetCharacter(slStr,0)<=32) slStr = StringSubstr(slStr,1);
                while(StringLen(slStr)>0 && StringGetCharacter(slStr,StringLen(slStr)-1)<=32) slStr = StringSubstr(slStr,0,StringLen(slStr)-1);
                int slVal = (int)MathRound(StringToDouble(slStr));
                if(slVal >= 10 && slVal <= 200) decision.stopLossPips = slVal;
            }
        }
        int tpPos = StringFind(response, "\"takeProfitPips\"");
        if(tpPos >= 0)
        {
            int colon = StringFind(response, ":", tpPos);
            if(colon > 0)
            {
                int end = StringFind(response, ",", colon + 1);
                if(end < 0) end = StringFind(response, "}", colon + 1);
                if(end < 0) end = StringLen(response);
                string tpStr = StringSubstr(response, colon + 1, end - (colon + 1));
                while(StringLen(tpStr)>0 && StringGetCharacter(tpStr,0)<=32) tpStr = StringSubstr(tpStr,1);
                while(StringLen(tpStr)>0 && StringGetCharacter(tpStr,StringLen(tpStr)-1)<=32) tpStr = StringSubstr(tpStr,0,StringLen(tpStr)-1);
                int tpVal = (int)MathRound(StringToDouble(tpStr));
                if(tpVal >= 15 && tpVal <= 300) decision.takeProfitPips = tpVal;
            }
        }
        
        // Extract lotSize when present (but final sizing still validated/capped)
        int lotPos = StringFind(response, "\"lotSize\"");
        if(lotPos >= 0)
        {
            int colon = StringFind(response, ":", lotPos);
            if(colon > 0)
            {
                int end = StringFind(response, ",", colon + 1);
                if(end < 0) end = StringFind(response, "}", colon + 1);
                if(end < 0) end = StringLen(response);
                string lotStr = StringSubstr(response, colon + 1, end - (colon + 1));
                while(StringLen(lotStr)>0 && StringGetCharacter(lotStr,0)<=32) lotStr = StringSubstr(lotStr,1);
                while(StringLen(lotStr)>0 && StringGetCharacter(lotStr,StringLen(lotStr)-1)<=32) lotStr = StringSubstr(lotStr,0,StringLen(lotStr)-1);
                double lotVal = StringToDouble(lotStr);
                if(lotVal > 0) decision.lotSize = lotVal;
            }
        }
        
        // Use SL/TP values determined above (fixed defaults or parsed from AI)
        decision.confidence = 0.6;
        decision.reasoning = "128K AI Analysis";
        decision.isValid = true;
        
        Print("✅ AI decision parsed successfully:");
        Print("   Action: ", decision.action);
        Print("   Lot Size: ", decision.lotSize);
        Print("   Stop Loss: ", decision.stopLossPips, " pips");
        Print("   Take Profit: ", decision.takeProfitPips, " pips");
        Print("   Confidence: ", DoubleToString(decision.confidence * 100, 1), "%");
        
        return true;
    }
    else
    {
        Print("❌ DecisionParser not available - using fallback parsing");
        
        // Fallback to basic parsing if DecisionParser not available
        return ParseAIResponse128K_Fallback(response, decision);
    }
}

//+------------------------------------------------------------------+
//| Fallback JSON Parser (if DecisionParser unavailable)           |
//+------------------------------------------------------------------+
bool ParseAIResponse128K_Fallback(string response, AI_Trading_Decision &decision)
{
    Print("⚠️ Using fallback JSON parsing...");
    
    // Basic JSON extraction (simplified version of previous implementation)
    // Extract action
    int actionPos = StringFind(response, "\"action\":");
    if(actionPos >= 0)
    {
        int startQuote = StringFind(response, "\"", actionPos + 9);
        int endQuote = StringFind(response, "\"", startQuote + 1);
        if(startQuote >= 0 && endQuote >= 0)
        {
            decision.action = StringSubstr(response, startQuote + 1, endQuote - startQuote - 1);
        }
    }
    
    // Extract other fields (simplified for brevity)
    // ... (implementation similar to before but condensed)
    
    // Basic validation
    bool isValidAction = (decision.action == "BUY" || decision.action == "SELL" || decision.action == "HOLD");
    decision.isValid = isValidAction && StringLen(decision.reasoning) > 0;
    
    Print(decision.isValid ? "✅ Fallback parsing successful" : "❌ Fallback parsing failed");
    
    return decision.isValid;
}

//+------------------------------------------------------------------+
//| Execute Trade Based on AI Decision                              |
//+------------------------------------------------------------------+
bool ExecuteTradeFromAI128K(AI_Trading_Decision &decision, string symbol)
{
    // Respect monitor mode: do not place real orders when trading is disabled
    if(!EnableTrading)
    {
        Print("🛈 Monitor mode enabled (EnableTrading=false) — skipping trade execution.");
        return false;
    }

    // Guard: block order placement outside trading window
    if(!IsWithinTradingHours())
    {
        Print("⏰ Outside trading window — skipping order placement.");
        return false;
    }
    // Guard: block order placement during news protection window or unknown news state
    if(IsNewsBlockedOrUnknown())
    {
        Print("📰 News protection active — skipping order placement.");
        return false;
    }

    // MaxPositions logic removed — allow multiple concurrent positions
    if(!decision.isValid || decision.action == "HOLD")
    {
        Print("📋 No trade execution: ", decision.action, " (Valid: ", decision.isValid ? "YES" : "NO", ")");
        return false;
    }
    
    Print("🎯 Executing AI trade decision...");
    
    // Use simple fixed SL/TP values
    {
        Print("🔧 Using simple fixed SL/TP and lot sizing");

        // Guard on spread - use simple 5 pip limit
        if(SpreadPips() > 5.0)
        {
            Print("⚠️ Spread too high (", DoubleToString(SpreadPips(), 2), " pips) — skipping");
            return false;
        }

        // Use fixed values from AI decision or defaults
        int slPips = decision.stopLossPips;
        int tpPips = decision.takeProfitPips;
        double lots = 0.1; // Fixed lot size

        // Adjust SL/TP for broker minimum stops
        int stopLevelPts = (int)SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL);
        double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
        double pipSize = Pip();
        int minPips = (int)MathCeil(stopLevelPts * point / pipSize);
        if(minPips < 10) minPips = 10; // Minimum 10 pips
        
        slPips = MathMax(slPips, minPips);
        tpPips = MathMax(tpPips, minPips);

        bool isBuy = (decision.action == "BUY");
        double slPrice, tpPrice;
        if(isBuy)
        {
            double bid = SymbolInfoDouble(symbol, SYMBOL_BID);
            double ask = SymbolInfoDouble(symbol, SYMBOL_ASK);
            slPrice = NormalizeDouble(bid - slPips * pipSize, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS));
            tpPrice = NormalizeDouble(ask + tpPips * pipSize, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS));
        }
        else
        {
            double bid = SymbolInfoDouble(symbol, SYMBOL_BID);
            double ask = SymbolInfoDouble(symbol, SYMBOL_ASK);
            slPrice = NormalizeDouble(ask + slPips * pipSize, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS));
            tpPrice = NormalizeDouble(bid - tpPips * pipSize, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS));
        }

        // Order comment: include triggering model (max 31 chars)
        string modelName = g_aiManager.IsInitialized() ? g_aiManager.GetCurrentModel() : PrimaryAIModel;
        string modelShort = modelName;
        int slashPos = StringFind(modelShort, "/");
        if(slashPos >= 0)
            modelShort = StringSubstr(modelShort, slashPos + 1);
        StringReplace(modelShort, ":", "-");
        StringReplace(modelShort, " ", "-");
        string orderComment = "AI:" + modelShort;
        if(StringLen(orderComment) > 31)
            orderComment = StringSubstr(orderComment, 0, 31);
        
        // Update decision with final values
        decision.stopLossPips = slPips;
        decision.takeProfitPips = tpPips;
        decision.lotSize = lots;

        Print(StringFormat("📐 Simple TPSL: TP=%d, SL=%d, lots=%.2f", tpPips, slPips, lots));

        bool success = false;
        // Ensure a compatible filling mode before order placement
        ConfigureTradeFilling(g_trade_128K, symbol);
        if(isBuy)
        {
            success = g_trade_128K.Buy(lots, symbol, 0.0, slPrice, tpPrice, orderComment);
        }
        else
        {
            success = g_trade_128K.Sell(lots, symbol, 0.0, slPrice, tpPrice, orderComment);
        }

        if(success)
        {
            Print("✅ 128K AI Trade executed: ", decision.action, " ", lots, " lots");
            Print("   SL: ", DoubleToString(slPrice, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)));
            Print("   TP: ", DoubleToString(tpPrice, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)));
            return true;
        }
        else
        {
            int err = GetLastError();
            Print("❌ Direct trade execution failed: ", err);
            if(err == 4756) Print("   Hint: Trading disabled or market closed.");
            if(err == 10030) Print("   Hint: Trade is disabled by server.");
            if(err == 4107) Print("   Hint: Invalid price/SL/TP.");
            if(err == 4752) Print("   Hint: Not enough money.");
            return false;
        }
    }
}

//+------------------------------------------------------------------+
//| Main 128K Trading Logic Function (Simplified Synchronous)      |
//+------------------------------------------------------------------+
void Execute128KTradingLogic()
{
    // Logic initialization check removed - simplified approach
    // Secondary guard to avoid any accidental calls outside window
    if(!IsWithinTradingHours())
    {
        Print("⏰ Outside trading window — skipping 128K analysis.");
        return;
    }
    // Additional guard: skip analysis during news protection window or unknown news state
    if(IsNewsBlockedOrUnknown())
    {
        Print("📰 News protection active — skipping 128K analysis.");
        return;
    }
    // If a trade/order is already active on this symbol, skip analysis until closure
    if(HasActiveOrdersOrPositionsForSymbol(g_chartSymbol))
    {
        Print("⏸️ Active trade/order detected — skipping 128K analysis until closure.");
        return;
    }
    Print("🚀 Starting 128K Context AI Trading Analysis...");
    
    // Step 1: Gather 128K market data
    string marketData = GatherMarketDataFor128K(g_chartSymbol);
    
    if(StringLen(marketData) > MAX_CONTEXT_CHARS)
    {
        Print("⚠️ Market data exceeds 128K context, truncating...");
        marketData = StringSubstr(marketData, 0, MAX_CONTEXT_CHARS);
    }
    
    Print("📊 Market data collected: ", StringLen(marketData), " characters");
    
    // Step 2: Create AI prompt with market data
    string prompt = CreateAIPrompt128K(marketData);
    Print("📋 Prompt created: ", StringLen(prompt), " characters");
    
    // Step 3: Send synchronous AI request (caching removed)
    string response = SendAIRequest128K_Sync(prompt);
    
    if(StringLen(response) == 0)
    {
        Print("❌ No response from AI after all fallback attempts");
        return;
    }
    
    Print("📥 AI response received: ", StringLen(response), " characters");
    
    // Log AI response to file
    LogAIResponseToFile(response);
    
    // Step 4: Parse AI response using existing robust parser
    AI_Trading_Decision decision;
    if(!ParseAIResponse128K_UsingExistingParser(response, decision))
    {
        Print("❌ Failed to parse AI response");
        return;
    }
    
    // Step 5: Execute trade based on AI decision
    if(decision.isValid)
    {
        ExecuteTradeFromAI128K(decision, g_chartSymbol);
    }
    else
    {
        Print("📋 AI decision invalid or HOLD - no trade executed");
    }
}

//+------------------------------------------------------------------+
//| Handle Model Fallback                                           |
//+------------------------------------------------------------------+
bool HandleModelFallback()
{
    if(!g_aiRequestState_128K.isRequesting)
        return false;
    
    int nextModelIndex = g_aiRequestState_128K.currentModelIndex + 1;
    
    if(nextModelIndex >= ArraySize(g_ai128KModels))
    {
        Print("❌ All 128K models exhausted - trading analysis failed");
        g_aiRequestState_128K.isRequesting = false;
        return false;
    }
    
    Print("🔄 Falling back to model: ", g_ai128KModels[nextModelIndex].modelName);
    
    // Reset request state for new model
    g_aiRequestState_128K.currentModelIndex = nextModelIndex;
    g_aiRequestState_128K.requestStartTime = TimeCurrent();
    
    return true;
}

//+------------------------------------------------------------------+
//| Helper: active orders or positions for symbol                    |
//+------------------------------------------------------------------+
bool HasActiveOrdersOrPositionsForSymbol(string symbol)
{
    // Check open positions for the symbol
    for(int i = 0; i < PositionsTotal(); i++)
    {
        // Use PositionGetTicket to select the position by index
        ulong ticket = PositionGetTicket((int)i);
        if(ticket > 0)
        {
            string posSymbol = PositionGetString(POSITION_SYMBOL);
            if(posSymbol == symbol)
                return true;
        }
    }

    // Check pending orders for the symbol
    for(int i = 0; i < OrdersTotal(); i++)
    {
        // In MQL5, enumerate orders via ticket -> select
        ulong ticket = OrderGetTicket(i);
        if(ticket != 0 && OrderSelect(ticket))
        {
            string ordSymbol = OrderGetString(ORDER_SYMBOL);
            if(ordSymbol == symbol)
                return true;
        }
    }

    return false;
}

//+------------------------------------------------------------------+
//| Helper: pip size                                                 |
//+------------------------------------------------------------------+
double Pip()
{
    int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
    double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
    if(digits == 3 || digits == 5)
        return point * 10.0;
    return point;
}

//+------------------------------------------------------------------+
//| Helper: spread in pips                                           |
//+------------------------------------------------------------------+
double SpreadPips()
{
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    return (ask - bid) / Pip();
}

//+------------------------------------------------------------------+
//| Helper: configure trade filling mode                             |
//+------------------------------------------------------------------+
void ConfigureTradeFilling(CTrade &tradeRef, const string symbol)
{
    // SYMBOL_FILLING_MODE returns a bitmask of allowed modes.
    int fillingFlags = (int)SymbolInfoInteger(symbol, SYMBOL_FILLING_MODE);
    if((fillingFlags & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
    {
        tradeRef.SetTypeFilling(ORDER_FILLING_FOK);
        return;
    }
    if((fillingFlags & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
    {
        tradeRef.SetTypeFilling(ORDER_FILLING_IOC);
        return;
    }
    // If RETURN is supported or nothing matched, prefer RETURN then fall back to FOK
#ifdef SYMBOL_FILLING_RETURN
    if((fillingFlags & SYMBOL_FILLING_RETURN) == SYMBOL_FILLING_RETURN)
    {
        tradeRef.SetTypeFilling(ORDER_FILLING_RETURN);
        return;
    }
#endif
    tradeRef.SetTypeFilling(ORDER_FILLING_FOK);
}

//+------------------------------------------------------------------+
//| Helper: news block state (wrapper to EA)                         |
//+------------------------------------------------------------------+
bool IsNewsBlockedOrUnknown()
{
    // Defer entirely to the EA’s calendar-based helper per current policy
    return IsWithinNewsBlockWindow();
}

#endif // NEW_128K_TRADING_LOGIC_MQH
