//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                TradeExecutor.mqh |
//|                     AI Trading Engine Trade Execution System    |
//+------------------------------------------------------------------+

#ifndef TRADE_EXECUTOR_MQH
#define TRADE_EXECUTOR_MQH

#include <Trade/Trade.mqh>
#include <Trade/SymbolInfo.mqh>
#include <Trade/AccountInfo.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/OrderInfo.mqh>
#include "../Utils/RiskManager.mqh"
#include "../Utils/NewsFilterSystem.mqh"
#include "ErrorHandler.mqh"

//--- Trade execution result
enum TradeExecutionResult
{
    TRADE_RESULT_SUCCESS,
    TRADE_RESULT_RISK_REJECTED,
    TRADE_RESULT_SESSION_BLOCKED,
    TRADE_RESULT_NEWS_BLOCKED,
    TRADE_RESULT_PARAMETER_ERROR,
    TRADE_RESULT_BROKER_ERROR,
    TRADE_RESULT_SYSTEM_ERROR
};

//--- Trading session information
struct TradingSession
{
    string name;
    int startHour;
    int startMinute;
    int endHour;
    int endMinute;
    bool isActive;
    bool allowTrading;
    
    void Reset()
    {
        name = "";
        startHour = 0;
        startMinute = 0;
        endHour = 0;
        endMinute = 0;
        isActive = false;
        allowTrading = false;
    }
};

//--- Trade execution parameters
struct TradeExecutionParams
{
    string symbol;
    string action;          // BUY, SELL, HOLD
    double lotSize;
    int stopLossPips;
    int takeProfitPips;
    string reasoning;
    string sourceTimeframe;
    double confidence;
    string aiModel;         // Name of AI model that made the decision
    
    // Execution details
    double entryPrice;
    double stopLossPrice;
    double takeProfitPrice;
    ulong ticket;
    TradeExecutionResult result;
    string resultMessage;
    datetime executionTime;
    
    void Reset()
    {
        symbol = "";
        action = "HOLD";
        lotSize = 0.0;
        stopLossPips = 0;
        takeProfitPips = 0;
        reasoning = "";
        sourceTimeframe = "";
        confidence = 0.0;
        aiModel = "";
        entryPrice = 0.0;
        stopLossPrice = 0.0;
        takeProfitPrice = 0.0;
        ticket = 0;
        result = TRADE_RESULT_SYSTEM_ERROR;
        resultMessage = "";
        executionTime = 0;
    }
};

//--- Trade logging structure
struct TradeLogEntry
{
    datetime timestamp;
    string symbol;
    string action;
    double lotSize;
    double entryPrice;
    int stopLossPips;
    int takeProfitPips;
    string reasoning;
    string sourceTimeframe;
    double confidence;
    TradeExecutionResult result;
    string resultMessage;
    ulong ticket;
    int magicNumber;
};

//+------------------------------------------------------------------+
//| Trade Executor Class                                             |
//+------------------------------------------------------------------+
class TradeExecutor
{
private:
    bool m_initialized;
    int m_magicNumber;
    
    // Core components
    CTrade m_trade;
    RiskManager* m_riskManager;
    NewsFilterSystem* m_newsFilter;
    ErrorHandler* m_errorHandler;
    
    // Trading sessions
    TradingSession m_sessions[3];
    bool m_enableSessionFilter;
    
    // Trade logging
    TradeLogEntry m_tradeLog[];
    int m_maxLogEntries;
    
    // Statistics
    int m_totalTrades;
    int m_successfulTrades;
    int m_rejectedTrades;
    double m_totalProfit;
    datetime m_lastTradeTime;
    
    // Session management
    bool m_weekendCloseEnabled;
    int m_weekendCloseHour;
    
public:
    TradeExecutor();
    ~TradeExecutor();
    
    // Initialization
    bool Initialize(int magicNumber, RiskManager* riskManager, NewsFilterSystem* newsFilter = NULL, ErrorHandler* errorHandler = NULL);
    void Shutdown();
    
    // Main execution methods
    TradeExecutionResult ExecuteTrade(TradeExecutionParams &params);
    bool ValidateTradeParameters(TradeExecutionParams &params, string &reason);
    bool CorrectTradeParameters(TradeExecutionParams &params);
    
    // Session management
    void ConfigureTradingSessions(bool enableFilter, bool weekendClose = true, int weekendHour = 21);
    bool IsWithinTradingSession();
    string GetCurrentSession();
    bool ShouldCloseForWeekend();
    
    // Position management using TradeManager
    void ManageOpenPositions();
    bool HasOpenPosition(string symbol);
    int GetOpenPositionCount();
    double GetTotalProfit();
    bool CloseAllPositions(string reason = "Manual close");
    bool ClosePositionsBySymbol(string symbol, string reason = "Symbol close");
    
    // Trade logging and tracking
    void LogTrade(const TradeExecutionParams &params);
    string GetTradeReport();
    void ClearTradeLog();
    
    // Statistics
    double GetSuccessRate();
    int GetTotalTrades();
    int GetRejectedTrades();
    datetime GetLastTradeTime();
    void ResetStatistics();
    
    // Configuration
    void SetMaxLogEntries(int maxEntries);
    bool IsInitialized();
    
private:
    // Internal execution methods
    TradeExecutionResult ExecuteBuyOrder(TradeExecutionParams &params);
    TradeExecutionResult ExecuteSellOrder(TradeExecutionParams &params);
    bool CalculateTradePrices(TradeExecutionParams &params);
    
    // Session helpers
    void InitializeTradingSessions();
    void UpdateSessionStatus();
    bool IsTimeInSession(const TradingSession &session, datetime time);
    
    // Validation helpers
    bool ValidateSymbol(string symbol);
    bool ValidateMarketConditions(string symbol);
    bool ValidateLotSize(string symbol, double lotSize);
    bool ValidateStopLevels(string symbol, double entryPrice, double stopLoss, double takeProfit);
    bool ValidateMarginRequirement(string symbol, double lotSize, string &reason);
    
    // Logging helpers
    void AddToTradeLog(const TradeLogEntry &entry);
    string TradeResultToString(TradeExecutionResult result);
    
    // Utility methods
    double GetCurrentPrice(string symbol, bool isBuy);
    double CalculateStopLossPrice(string symbol, double entryPrice, int stopLossPips, bool isBuy);
    double CalculateTakeProfitPrice(string symbol, double entryPrice, int takeProfitPips, bool isBuy);
    int GetSymbolDigits(string symbol);
    double GetSymbolPoint(string symbol);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
TradeExecutor::TradeExecutor()
{
    m_initialized = false;
    m_magicNumber = 0;
    
    m_riskManager = NULL;
    m_newsFilter = NULL;
    m_errorHandler = NULL;
    
    m_enableSessionFilter = true;
    m_weekendCloseEnabled = true;
    m_weekendCloseHour = 21;
    
    m_maxLogEntries = 1000;
    ArrayResize(m_tradeLog, 0);
    
    // Initialize statistics
    m_totalTrades = 0;
    m_successfulTrades = 0;
    m_rejectedTrades = 0;
    m_totalProfit = 0.0;
    m_lastTradeTime = 0;
    
    // Initialize sessions
    InitializeTradingSessions();
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
TradeExecutor::~TradeExecutor()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize trade executor                                        |
//+------------------------------------------------------------------+
bool TradeExecutor::Initialize(int magicNumber, RiskManager* riskManager, NewsFilterSystem* newsFilter = NULL, ErrorHandler* errorHandler = NULL)
{
    m_magicNumber = magicNumber;
    m_riskManager = riskManager;
    m_newsFilter = newsFilter;
    m_errorHandler = errorHandler;
    
    // Initialize CTrade with our magic number
    m_trade.SetExpertMagicNumber(m_magicNumber);
    m_trade.SetDeviationInPoints(10);
    m_trade.SetMarginMode();
    
    // Initialize trading sessions
    InitializeTradingSessions();
    
    m_initialized = true;
    
    Print("✓ TradeExecutor initialized");
    Print("  - Magic Number: ", m_magicNumber);
    Print("  - Session Filter: ", m_enableSessionFilter ? "ENABLED" : "DISABLED");
    Print("  - News Filter: ", m_newsFilter != NULL ? "ENABLED" : "DISABLED");
    Print("  - Weekend Close: ", m_weekendCloseEnabled ? "ENABLED" : "DISABLED");
    Print("  - Trade Management: BASIC (will be enhanced in future tasks)");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown trade executor                                          |
//+------------------------------------------------------------------+
void TradeExecutor::Shutdown()
{
    if(!m_initialized) return;
    
    Print("TradeExecutor shutting down...");
    Print("Final Trade Statistics:");
    Print("  - Total Trades: ", m_totalTrades);
    Print("  - Successful Trades: ", m_successfulTrades);
    Print("  - Rejected Trades: ", m_rejectedTrades);
    Print("  - Success Rate: ", DoubleToString(GetSuccessRate(), 1), "%");
    Print("  - Total Profit: $", DoubleToString(m_totalProfit, 2));
    
    // CTrade cleanup is automatic
    
    // Clear trade log
    ArrayFree(m_tradeLog);
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Execute trade based on AI decision                              |
//+------------------------------------------------------------------+
TradeExecutionResult TradeExecutor::ExecuteTrade(TradeExecutionParams &params)
{
    if(!m_initialized)
    {
        params.result = TRADE_RESULT_SYSTEM_ERROR;
        params.resultMessage = "TradeExecutor not initialized";
        return params.result;
    }
    
    params.executionTime = TimeCurrent();
    
    // Validate trade parameters
    string validationReason;
    if(!ValidateTradeParameters(params, validationReason))
    {
        // Check if it's specifically a news filter rejection
        if(StringFind(validationReason, "News filter active") >= 0)
        {
            params.result = TRADE_RESULT_NEWS_BLOCKED;
        }
        else
        {
            params.result = TRADE_RESULT_PARAMETER_ERROR;
        }
        params.resultMessage = validationReason;
        LogTrade(params);
        m_rejectedTrades++;
        return params.result;
    }
    
    // Check trading sessions
    if(m_enableSessionFilter && !IsWithinTradingSession())
    {
        params.result = TRADE_RESULT_SESSION_BLOCKED;
        params.resultMessage = "Outside trading session: " + GetCurrentSession();
        LogTrade(params);
        m_rejectedTrades++;
        return params.result;
    }
    
    // Handle HOLD action
    if(params.action == "HOLD")
    {
        params.result = TRADE_RESULT_SUCCESS;
        params.resultMessage = "HOLD decision - no trade executed";
        LogTrade(params);
        return params.result;
    }
    
    // Check if we already have a position on this symbol
    if(HasOpenPosition(params.symbol))
    {
        params.result = TRADE_RESULT_SYSTEM_ERROR;
        params.resultMessage = "Position already exists on " + params.symbol;
        LogTrade(params);
        m_rejectedTrades++;
        return params.result;
    }
    
    // Calculate trade prices
    if(!CalculateTradePrices(params))
    {
        params.result = TRADE_RESULT_PARAMETER_ERROR;
        params.resultMessage = "Failed to calculate trade prices";
        LogTrade(params);
        m_rejectedTrades++;
        return params.result;
    }
    
    // Execute the trade
    TradeExecutionResult result;
    if(params.action == "BUY")
    {
        result = ExecuteBuyOrder(params);
    }
    else if(params.action == "SELL")
    {
        result = ExecuteSellOrder(params);
    }
    else
    {
        params.result = TRADE_RESULT_PARAMETER_ERROR;
        params.resultMessage = "Invalid action: " + params.action;
        result = params.result;
    }
    
    // Update statistics
    m_totalTrades++;
    if(result == TRADE_RESULT_SUCCESS)
    {
        m_successfulTrades++;
        m_lastTradeTime = params.executionTime;
    }
    else
    {
        m_rejectedTrades++;
    }
    
    // Log the trade
    LogTrade(params);
    
    return result;
}

//+------------------------------------------------------------------+
//| Validate trade parameters                                        |
//+------------------------------------------------------------------+
bool TradeExecutor::ValidateTradeParameters(TradeExecutionParams &params, string &reason)
{
    // Validate symbol
    if(!ValidateSymbol(params.symbol))
    {
        reason = "Invalid symbol: " + params.symbol;
        return false;
    }
    
    // Validate action
    if(params.action != "BUY" && params.action != "SELL" && params.action != "HOLD")
    {
        reason = "Invalid action: " + params.action;
        return false;
    }
    
    // For HOLD actions, no further validation needed
    if(params.action == "HOLD") return true;
    
    // Validate lot size
    if(!ValidateLotSize(params.symbol, params.lotSize))
    {
        reason = "Invalid lot size: " + DoubleToString(params.lotSize, 2);
        return false;
    }
    
    // Validate stop loss
    if(params.stopLossPips <= 0 || params.stopLossPips > 1000)
    {
        reason = "Invalid stop loss: " + IntegerToString(params.stopLossPips) + " pips";
        return false;
    }
    
    // Validate take profit
    if(params.takeProfitPips <= 0 || params.takeProfitPips > 2000)
    {
        reason = "Invalid take profit: " + IntegerToString(params.takeProfitPips) + " pips";
        return false;
    }
    
    // Validate minimum risk-reward ratio (reduced from 1.2 to 1.0 to be less restrictive)
    if(params.takeProfitPips < params.stopLossPips * 1.0) // Minimum 1:1 ratio
    {
        reason = "Poor risk-reward ratio: " + IntegerToString(params.takeProfitPips) + 
                ":" + IntegerToString(params.stopLossPips);
        return false;
    }
    
    // Validate market conditions
    if(!ValidateMarketConditions(params.symbol))
    {
        reason = "Poor market conditions for " + params.symbol;
        return false;
    }
    
    // News filter validation
    if(m_newsFilter != NULL && m_newsFilter.ShouldAvoidTrading())
    {
        reason = "News filter active: " + m_newsFilter.GetNewsStatus();
        return false;
    }
    
    // Margin requirement validation
    if(!ValidateMarginRequirement(params.symbol, params.lotSize, reason))
    {
        reason = "Margin validation failed: " + reason;
        return false;
    }
    
    // Risk manager validation
    if(m_riskManager != NULL)
    {
        string riskReason;
        if(!m_riskManager.ValidateTradeRisk(params.symbol, params.lotSize, params.stopLossPips, riskReason))
        {
            reason = "Risk validation failed: " + riskReason;
            return false;
        }
    }
    
    reason = "Validation passed";
    return true;
}

//+------------------------------------------------------------------+
//| Execute buy order                                                |
//+------------------------------------------------------------------+
TradeExecutionResult TradeExecutor::ExecuteBuyOrder(TradeExecutionParams &params)
{
    string comment = "AI-BUY[" + params.sourceTimeframe + "] " + 
                    DoubleToString(params.confidence, 2) + " - " +
                    params.aiModel + " - " +
                    StringSubstr(params.reasoning, 0, 15);
    
    bool success = m_trade.Buy(
        params.lotSize,
        params.symbol,
        0, // Use current market price
        params.stopLossPrice,
        params.takeProfitPrice,
        comment
    );
    
    if(success)
    {
        // Get the ticket number from the trade result
        params.ticket = m_trade.ResultOrder();
        params.result = TRADE_RESULT_SUCCESS;
        params.resultMessage = "BUY order executed successfully";
        
        Print("✅ BUY order executed: ", params.symbol, " ", params.lotSize, " lots");
        Print("   Ticket: ", params.ticket);
        Print("   Entry: ", DoubleToString(params.entryPrice, GetSymbolDigits(params.symbol)));
        Print("   SL: ", DoubleToString(params.stopLossPrice, GetSymbolDigits(params.symbol)), 
              " (", params.stopLossPips, " pips)");
        Print("   TP: ", DoubleToString(params.takeProfitPrice, GetSymbolDigits(params.symbol)), 
              " (", params.takeProfitPips, " pips)");
        Print("   Reasoning: ", params.reasoning);
        
        // Notify risk manager
        if(m_riskManager != NULL)
        {
            m_riskManager.OnTradeOpened(params.symbol, params.lotSize, params.stopLossPips);
        }
    }
    else
    {
        params.result = TRADE_RESULT_BROKER_ERROR;
        params.resultMessage = "BUY order failed - Error: " + IntegerToString(GetLastError());
        
        if(m_errorHandler != NULL)
            m_errorHandler.HandleTradeError(GetLastError(), "BUY order execution failed");
    }
    
    return params.result;
}

//+------------------------------------------------------------------+
//| Execute sell order                                               |
//+------------------------------------------------------------------+
TradeExecutionResult TradeExecutor::ExecuteSellOrder(TradeExecutionParams &params)
{
    string comment = "AI-SELL[" + params.sourceTimeframe + "] " + 
                    DoubleToString(params.confidence, 2) + " - " +
                    params.aiModel + " - " +
                    StringSubstr(params.reasoning, 0, 15);
    
    bool success = m_trade.Sell(
        params.lotSize,
        params.symbol,
        0, // Use current market price
        params.stopLossPrice,
        params.takeProfitPrice,
        comment
    );
    
    if(success)
    {
        // Get the ticket number from the trade result
        params.ticket = m_trade.ResultOrder();
        params.result = TRADE_RESULT_SUCCESS;
        params.resultMessage = "SELL order executed successfully";
        
        Print("✅ SELL order executed: ", params.symbol, " ", params.lotSize, " lots");
        Print("   Ticket: ", params.ticket);
        Print("   Entry: ", DoubleToString(params.entryPrice, GetSymbolDigits(params.symbol)));
        Print("   SL: ", DoubleToString(params.stopLossPrice, GetSymbolDigits(params.symbol)), 
              " (", params.stopLossPips, " pips)");
        Print("   TP: ", DoubleToString(params.takeProfitPrice, GetSymbolDigits(params.symbol)), 
              " (", params.takeProfitPips, " pips)");
        Print("   Reasoning: ", params.reasoning);
        
        // Notify risk manager
        if(m_riskManager != NULL)
        {
            m_riskManager.OnTradeOpened(params.symbol, params.lotSize, params.stopLossPips);
        }
    }
    else
    {
        params.result = TRADE_RESULT_BROKER_ERROR;
        params.resultMessage = "SELL order failed - Error: " + IntegerToString(GetLastError());
        
        if(m_errorHandler != NULL)
            m_errorHandler.HandleTradeError(GetLastError(), "SELL order execution failed");
    }
    
    return params.result;
}

//+------------------------------------------------------------------+
//| Calculate trade prices                                           |
//+------------------------------------------------------------------+
bool TradeExecutor::CalculateTradePrices(TradeExecutionParams &params)
{
    bool isBuy = (params.action == "BUY");
    
    // Get current price
    params.entryPrice = GetCurrentPrice(params.symbol, isBuy);
    if(params.entryPrice <= 0) return false;
    
    // Calculate stop loss price
    params.stopLossPrice = CalculateStopLossPrice(params.symbol, params.entryPrice, params.stopLossPips, isBuy);
    if(params.stopLossPrice <= 0) return false;
    
    // Calculate take profit price
    params.takeProfitPrice = CalculateTakeProfitPrice(params.symbol, params.entryPrice, params.takeProfitPips, isBuy);
    if(params.takeProfitPrice <= 0) return false;
    
    // Validate stop levels
    if(!ValidateStopLevels(params.symbol, params.entryPrice, params.stopLossPrice, params.takeProfitPrice))
    {
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Manage open positions (basic management for now)                |
//+------------------------------------------------------------------+
void TradeExecutor::ManageOpenPositions()
{
    if(!m_initialized) return;
    
    // Basic position management - advanced features will be added in future tasks
    // For now, just check for weekend close
    if(m_weekendCloseEnabled && ShouldCloseForWeekend())
    {
        CloseAllPositions("Weekend close");
    }
    
    // Update total profit tracking
    m_totalProfit = GetTotalProfit();
}

//+------------------------------------------------------------------+
//| Initialize trading sessions                                      |
//+------------------------------------------------------------------+
void TradeExecutor::InitializeTradingSessions()
{
    // London session (08:00-17:00 GMT)
    m_sessions[0].name = "London";
    m_sessions[0].startHour = 8;
    m_sessions[0].startMinute = 0;
    m_sessions[0].endHour = 17;
    m_sessions[0].endMinute = 0;
    m_sessions[0].allowTrading = true;
    
    // New York session (13:00-22:00 GMT)
    m_sessions[1].name = "New York";
    m_sessions[1].startHour = 13;
    m_sessions[1].startMinute = 0;
    m_sessions[1].endHour = 22;
    m_sessions[1].endMinute = 0;
    m_sessions[1].allowTrading = true;
    
    // Asian session (23:00-08:00 GMT) - disabled by default
    m_sessions[2].name = "Asian";
    m_sessions[2].startHour = 23;
    m_sessions[2].startMinute = 0;
    m_sessions[2].endHour = 8;
    m_sessions[2].endMinute = 0;
    m_sessions[2].allowTrading = false;
    
    UpdateSessionStatus();
}

//+------------------------------------------------------------------+
//| Update session status                                            |
//+------------------------------------------------------------------+
void TradeExecutor::UpdateSessionStatus()
{
    datetime currentTime = TimeGMT();
    
    for(int i = 0; i < 3; i++)
    {
        m_sessions[i].isActive = IsTimeInSession(m_sessions[i], currentTime);
    }
}

//+------------------------------------------------------------------+
//| Check if within trading session                                  |
//+------------------------------------------------------------------+
bool TradeExecutor::IsWithinTradingSession()
{
    if(!m_enableSessionFilter) return true;
    
    UpdateSessionStatus();
    
    for(int i = 0; i < 3; i++)
    {
        if(m_sessions[i].isActive && m_sessions[i].allowTrading)
        {
            return true;
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Get current session name                                         |
//+------------------------------------------------------------------+
string TradeExecutor::GetCurrentSession()
{
    UpdateSessionStatus();
    
    for(int i = 0; i < 3; i++)
    {
        if(m_sessions[i].isActive)
        {
            return m_sessions[i].name;
        }
    }
    
    return "Off-Hours";
}

//+------------------------------------------------------------------+
//| Check if should close for weekend                               |
//+------------------------------------------------------------------+
bool TradeExecutor::ShouldCloseForWeekend()
{
    MqlDateTime dt;
    TimeToStruct(TimeGMT(), dt);
    
    // Close on Friday after specified hour
    return (dt.day_of_week == 5 && dt.hour >= m_weekendCloseHour);
}

//+------------------------------------------------------------------+
//| Log trade execution                                              |
//+------------------------------------------------------------------+
void TradeExecutor::LogTrade(const TradeExecutionParams &params)
{
    TradeLogEntry entry;
    entry.timestamp = params.executionTime;
    entry.symbol = params.symbol;
    entry.action = params.action;
    entry.lotSize = params.lotSize;
    entry.entryPrice = params.entryPrice;
    entry.stopLossPips = params.stopLossPips;
    entry.takeProfitPips = params.takeProfitPips;
    entry.reasoning = params.reasoning;
    entry.sourceTimeframe = params.sourceTimeframe;
    entry.confidence = params.confidence;
    entry.result = params.result;
    entry.resultMessage = params.resultMessage;
    entry.ticket = params.ticket;
    entry.magicNumber = m_magicNumber;
    
    AddToTradeLog(entry);
}

//+------------------------------------------------------------------+
//| Add entry to trade log                                           |
//+------------------------------------------------------------------+
void TradeExecutor::AddToTradeLog(const TradeLogEntry &entry)
{
    int currentSize = ArraySize(m_tradeLog);
    
    if(currentSize >= m_maxLogEntries)
    {
        // Remove oldest entry
        for(int i = 0; i < currentSize - 1; i++)
        {
            m_tradeLog[i] = m_tradeLog[i + 1];
        }
        m_tradeLog[currentSize - 1] = entry;
    }
    else
    {
        ArrayResize(m_tradeLog, currentSize + 1);
        m_tradeLog[currentSize] = entry;
    }
}

//+------------------------------------------------------------------+
//| Utility methods implementation                                   |
//+------------------------------------------------------------------+
bool TradeExecutor::HasOpenPosition(string symbol)
{
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(PositionGetTicket(i) > 0)
        {
            if(PositionGetString(POSITION_SYMBOL) == symbol && 
               PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
            {
                return true;
            }
        }
    }
    return false;
}

int TradeExecutor::GetOpenPositionCount()
{
    int count = 0;
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(PositionGetTicket(i) > 0)
        {
            if(PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
            {
                count++;
            }
        }
    }
    return count;
}

double TradeExecutor::GetSuccessRate()
{
    return (m_totalTrades > 0) ? (double)m_successfulTrades / m_totalTrades * 100.0 : 0.0;
}

bool TradeExecutor::ValidateSymbol(string symbol)
{
    return SymbolSelect(symbol, true);
}

bool TradeExecutor::ValidateMarketConditions(string symbol)
{
    double spread = SymbolInfoInteger(symbol, SYMBOL_SPREAD);
    double avgSpread = spread; // Could be enhanced with historical average
    
    // Reject if spread is too high (more than 3x normal)
    return (spread <= avgSpread * 3);
}

double TradeExecutor::GetCurrentPrice(string symbol, bool isBuy)
{
    return isBuy ? SymbolInfoDouble(symbol, SYMBOL_ASK) : SymbolInfoDouble(symbol, SYMBOL_BID);
}

double TradeExecutor::CalculateStopLossPrice(string symbol, double entryPrice, int stopLossPips, bool isBuy)
{
    double point = GetSymbolPoint(symbol);
    double slDistance = stopLossPips * point;
    
    return isBuy ? entryPrice - slDistance : entryPrice + slDistance;
}

double TradeExecutor::CalculateTakeProfitPrice(string symbol, double entryPrice, int takeProfitPips, bool isBuy)
{
    double point = GetSymbolPoint(symbol);
    double tpDistance = takeProfitPips * point;
    
    return isBuy ? entryPrice + tpDistance : entryPrice - tpDistance;
}

int TradeExecutor::GetSymbolDigits(string symbol)
{
    return (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
}

double TradeExecutor::GetSymbolPoint(string symbol)
{
    return SymbolInfoDouble(symbol, SYMBOL_POINT);
}

bool TradeExecutor::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Additional missing method implementations                        |
//+------------------------------------------------------------------+
bool TradeExecutor::ValidateLotSize(string symbol, double lotSize)
{
    double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
    double maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
    
    if(lotSize < minLot || lotSize > maxLot) return false;
    
    // Check if lot size is a valid step
    double steps = (lotSize - minLot) / lotStep;
    return (MathAbs(steps - MathRound(steps)) < 0.0001);
}

bool TradeExecutor::ValidateStopLevels(string symbol, double entryPrice, double stopLoss, double takeProfit)
{
    double minStopLevel = SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL) * SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(minStopLevel > 0)
    {
        double slDistance = MathAbs(entryPrice - stopLoss);
        double tpDistance = MathAbs(entryPrice - takeProfit);
        
        return (slDistance >= minStopLevel && tpDistance >= minStopLevel);
    }
    
    return true;
}

bool TradeExecutor::IsTimeInSession(const TradingSession &session, datetime time)
{
    MqlDateTime dt;
    TimeToStruct(time, dt);
    
    int currentMinutes = dt.hour * 60 + dt.min;
    int startMinutes = session.startHour * 60 + session.startMinute;
    int endMinutes = session.endHour * 60 + session.endMinute;
    
    // Handle sessions that cross midnight
    if(startMinutes > endMinutes)
    {
        return (currentMinutes >= startMinutes || currentMinutes <= endMinutes);
    }
    else
    {
        return (currentMinutes >= startMinutes && currentMinutes <= endMinutes);
    }
}

double TradeExecutor::GetTotalProfit()
{
    double totalProfit = 0.0;
    
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(PositionGetTicket(i) > 0)
        {
            if(PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
            {
                totalProfit += PositionGetDouble(POSITION_PROFIT);
            }
        }
    }
    
    return totalProfit;
}

bool TradeExecutor::CloseAllPositions(string reason = "Manual close")
{
    bool allClosed = true;
    
    for(int i = PositionsTotal() - 1; i >= 0; i--)
    {
        if(PositionGetTicket(i) > 0)
        {
            if(PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
            {
                string symbol = PositionGetString(POSITION_SYMBOL);
                if(!m_trade.PositionClose(symbol))
                {
                    allClosed = false;
                }
            }
        }
    }
    
    if(allClosed)
    {
        Print("✅ All positions closed: ", reason);
    }
    else
    {
        Print("⚠️ Some positions failed to close: ", reason);
    }
    
    return allClosed;
}

bool TradeExecutor::ClosePositionsBySymbol(string symbol, string reason = "Symbol close")
{
    bool result = m_trade.PositionClose(symbol);
    Print(result ? "✅" : "❌", " Position closed for ", symbol, ": ", reason);
    return result;
}

string TradeExecutor::GetTradeReport()
{
    string report = "=== Trade Execution Report ===\n";
    report += "Total Trades: " + IntegerToString(m_totalTrades) + "\n";
    report += "Successful: " + IntegerToString(m_successfulTrades) + "\n";
    report += "Rejected: " + IntegerToString(m_rejectedTrades) + "\n";
    report += "Success Rate: " + DoubleToString(GetSuccessRate(), 1) + "%\n";
    report += "Open Positions: " + IntegerToString(GetOpenPositionCount()) + "\n";
    report += "Total Profit: $" + DoubleToString(GetTotalProfit(), 2) + "\n";
    report += "Current Session: " + GetCurrentSession() + "\n";
    report += "Last Trade: " + (m_lastTradeTime > 0 ? TimeToString(m_lastTradeTime) : "None") + "\n";
    
    return report;
}

void TradeExecutor::ClearTradeLog()
{
    ArrayFree(m_tradeLog);
    ArrayResize(m_tradeLog, 0);
}

int TradeExecutor::GetTotalTrades()
{
    return m_totalTrades;
}

int TradeExecutor::GetRejectedTrades()
{
    return m_rejectedTrades;
}

datetime TradeExecutor::GetLastTradeTime()
{
    return m_lastTradeTime;
}

void TradeExecutor::ResetStatistics()
{
    m_totalTrades = 0;
    m_successfulTrades = 0;
    m_rejectedTrades = 0;
    m_totalProfit = 0.0;
    m_lastTradeTime = 0;
}

void TradeExecutor::SetMaxLogEntries(int maxEntries)
{
    m_maxLogEntries = maxEntries;
}

void TradeExecutor::ConfigureTradingSessions(bool enableFilter, bool weekendClose = true, int weekendHour = 21)
{
    m_enableSessionFilter = enableFilter;
    m_weekendCloseEnabled = weekendClose;
    m_weekendCloseHour = weekendHour;
    
    Print("Trading sessions configured:");
    Print("  - Session Filter: ", enableFilter ? "ENABLED" : "DISABLED");
    Print("  - Weekend Close: ", weekendClose ? "ENABLED" : "DISABLED");
    if(weekendClose)
        Print("  - Weekend Close Hour: ", weekendHour, ":00 GMT");
}

bool TradeExecutor::CorrectTradeParameters(TradeExecutionParams &params)
{
    // This method can be used to auto-correct parameters if needed
    // For now, validation handles the corrections
    return true;
}

string TradeExecutor::TradeResultToString(TradeExecutionResult result)
{
    switch(result)
    {
        case TRADE_RESULT_SUCCESS: return "SUCCESS";
        case TRADE_RESULT_RISK_REJECTED: return "RISK_REJECTED";
        case TRADE_RESULT_SESSION_BLOCKED: return "SESSION_BLOCKED";
        case TRADE_RESULT_NEWS_BLOCKED: return "NEWS_BLOCKED";
        case TRADE_RESULT_PARAMETER_ERROR: return "PARAMETER_ERROR";
        case TRADE_RESULT_BROKER_ERROR: return "BROKER_ERROR";
        case TRADE_RESULT_SYSTEM_ERROR: return "SYSTEM_ERROR";
        default: return "UNKNOWN";
    }
}

bool TradeExecutor::ValidateMarginRequirement(string symbol, double lotSize, string &reason)
{
    // Get current account information
    CAccountInfo accountInfo;
    double freeMargin = accountInfo.FreeMargin();
    double equity = accountInfo.Equity();
    double usedMargin = accountInfo.Margin();
    
    if(freeMargin <= 0)
    {
        reason = "No free margin available";
        return false;
    }
    
    // Calculate margin requirement for the trade (using correct order type)
    double marginRequired = 0.0;
    double price = SymbolInfoDouble(symbol, SYMBOL_ASK);
    if(!OrderCalcMargin(ORDER_TYPE_BUY, symbol, lotSize, price, marginRequired))
    {
        reason = "Failed to calculate margin requirement";
        return false;
    }
    
    // Basic check: Ensure we have sufficient margin
    if(marginRequired > freeMargin)
    {
        reason = StringFormat("Insufficient margin: Required %.2f, Available %.2f", 
                             marginRequired, freeMargin);
        return false;
    }
    
    // RELAXED: Only check margin level for larger positions
    // For small positions (0.01-0.05 lots), skip aggressive margin checks
    if(lotSize > 0.05)
    {
        // Only apply safety buffer for larger positions
        double maxAllowedMargin = freeMargin * 0.9;  // Relaxed from 0.8 to 0.9
        if(marginRequired > maxAllowedMargin)
        {
            reason = StringFormat("Margin safety exceeded: Required %.2f, Max allowed %.2f (90%% of free margin)", 
                                 marginRequired, maxAllowedMargin);
            return false;
        }
        
        // Check margin level only for larger positions
        double marginLevelAfter = ((usedMargin + marginRequired) > 0) ? 
                                  (equity / (usedMargin + marginRequired)) * 100.0 : 999999.0;
        
        // Relaxed margin level requirement from 200% to 150%
        if(marginLevelAfter < 150.0)
        {
            reason = StringFormat("Margin level would drop too low: %.1f%% (minimum 150%%)", marginLevelAfter);
            return false;
        }
    }
    
    reason = StringFormat("Margin OK: Required %.2f, Available %.2f, Lot size: %.2f", 
                         marginRequired, freeMargin, lotSize);
    return true;
}

#endif // TRADE_EXECUTOR_MQH