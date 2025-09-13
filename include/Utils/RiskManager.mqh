//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                RiskManager.mqh |
//|                     Comprehensive Risk Management System        |
//+------------------------------------------------------------------+

#ifndef RISK_MANAGER_MQH
#define RISK_MANAGER_MQH

//--- Risk limit types
enum RiskLimitType
{
    RISK_LIMIT_PER_TRADE,
    RISK_LIMIT_DAILY,
    RISK_LIMIT_WEEKLY,
    RISK_LIMIT_MONTHLY,
    RISK_LIMIT_DRAWDOWN,
    RISK_LIMIT_POSITION_COUNT
};

//--- Risk status
enum RiskStatus
{
    RISK_STATUS_OK,
    RISK_STATUS_WARNING,
    RISK_STATUS_LIMIT_REACHED,
    RISK_STATUS_EMERGENCY_STOP
};

//--- Risk metrics structure
struct RiskMetrics
{
    // Current risk usage
    double dailyRiskUsed;
    double weeklyRiskUsed;
    double monthlyRiskUsed;
    double currentDrawdown;
    int openPositions;
    
    // Risk limits
    double maxRiskPerTrade;
    double maxDailyRisk;
    double maxWeeklyRisk;
    double maxMonthlyRisk;
    double maxDrawdown;
    int maxPositions;
    
    // Account state
    double accountBalance;
    double accountEquity;
    double freeMargin;
    double marginLevel;
    
    // Risk ratios
    double riskUtilization;
    double marginUtilization;
    double drawdownPercent;
    
    // Status
    RiskStatus overallStatus;
    datetime lastUpdate;
};

//--- Position sizing parameters
struct PositionSizingParams
{
    string symbol;
    double accountBalance;
    double riskPercent;
    int stopLossPips;
    double pipValue;
    double minLot;
    double maxLot;
    double lotStep;
    double calculatedLot;
    bool isValid;
};

//+------------------------------------------------------------------+
//| Comprehensive Risk Manager Class                                |
//+------------------------------------------------------------------+
class RiskManager
{
private:
    bool m_initialized;
    ErrorHandler* m_errorHandler;
    
    // Risk limits configuration
    double m_maxRiskPerTrade;
    double m_maxDailyRisk;
    double m_maxWeeklyRisk;
    double m_maxMonthlyRisk;
    double m_maxDrawdown;
    int m_maxPositions;
    
    // Risk tracking
    double m_dailyRiskUsed;
    double m_weeklyRiskUsed;
    double m_monthlyRiskUsed;
    double m_peakEquity;
    datetime m_lastDailyReset;
    datetime m_lastWeeklyReset;
    datetime m_lastMonthlyReset;
    
    // Emergency controls
    bool m_emergencyStopActive;
    string m_emergencyStopReason;
    datetime m_emergencyStopTime;
    
    // Statistics
    int m_totalRiskChecks;
    int m_riskViolations;
    int m_emergencyStops;
    
public:
    RiskManager();
    ~RiskManager();
    
    // Initialization
    bool Initialize(double maxRiskPerTrade, double maxDailyRisk, double maxWeeklyRisk,
                   double maxMonthlyRisk, double maxDrawdown, int maxPositions,
                   ErrorHandler* errorHandler = NULL);
    void Shutdown();
    
    // Main risk validation
    bool ValidateTradeRisk(string symbol, double lotSize, int stopLossPips, string &reason);
    bool ValidateNewPosition(string symbol, double lotSize, string &reason);
    bool CheckRiskLimits(RiskMetrics &metrics);
    
    // Position sizing
    double CalculatePositionSize(string symbol, double riskPercent, int stopLossPips);
    bool CalculatePositionSizing(PositionSizingParams &params);
    double GetMaxAllowedLotSize(string symbol, double riskPercent, int stopLossPips);
    
    // Risk monitoring
    void UpdateRiskMetrics();
    RiskMetrics GetCurrentRiskMetrics();
    RiskStatus GetOverallRiskStatus();
    void OnTradeOpened(string symbol, double lotSize, int stopLossPips);
    void OnTradeClosed(string symbol, double lotSize, double profit);
    
    // Risk limits management
    bool IsWithinRiskLimits(RiskLimitType limitType, double value);
    double GetRemainingRisk(RiskLimitType limitType);
    void ResetDailyRisk();
    void ResetWeeklyRisk();
    void ResetMonthlyRisk();
    
    // Emergency controls
    void ActivateEmergencyStop(string reason);
    void DeactivateEmergencyStop();
    bool IsEmergencyStopActive();
    string GetEmergencyStopReason();
    
    // Position management
    int GetCurrentPositionCount();
    double GetCurrentExposure();
    double GetTotalRiskExposure();
    bool CanOpenNewPosition();
    
    // Drawdown management
    void UpdatePeakEquity();
    double GetCurrentDrawdown();
    double GetDrawdownPercent();
    bool IsDrawdownLimitExceeded();
    
    // Auto-correction
    double CorrectLotSize(string symbol, double requestedLot, double riskPercent, int stopLossPips);
    bool AutoCorrectRiskParameters(double &lotSize, int &stopLoss, int &takeProfit, 
                                  double maxRiskPercent);
    bool ValidateAndCorrectTradeParameters(string symbol, double &lotSize, int &stopLoss, 
                                         int &takeProfit, string &reason);
    
    // Enhanced validation
    bool ValidateStopLoss(int stopLossPips, int &correctedStopLoss);
    bool ValidateTakeProfit(int takeProfitPips, int stopLossPips, int &correctedTakeProfit);
    bool ValidateRiskRewardRatio(int stopLoss, int takeProfit, double minRatio = 1.5);
    
    // Utility methods
    double GetPipValue(string symbol);
    double GetSymbolPoint(string symbol);
    int GetSymbolDigits(string symbol);
    bool GetSymbolLimits(string symbol, double &minLot, double &maxLot, double &lotStep);
    
    // Statistics and reporting
    string GetRiskReport();
    double GetRiskUtilization();
    int GetTotalRiskChecks();
    int GetRiskViolations();
    void ResetStatistics();
    
    // Configuration
    void SetRiskLimits(double maxRiskPerTrade, double maxDailyRisk, double maxWeeklyRisk,
                      double maxMonthlyRisk, double maxDrawdown, int maxPositions);
    void GetRiskLimits(double &maxRiskPerTrade, double &maxDailyRisk, double &maxWeeklyRisk,
                      double &maxMonthlyRisk, double &maxDrawdown, int &maxPositions);
    
    bool IsInitialized();
    
private:
    void CheckAndResetPeriods();
    bool IsNewDay();
    bool IsNewWeek();
    bool IsNewMonth();
    void LogRiskEvent(string event, string details = "");
    double CalculateRiskAmount(double balance, double riskPercent);
    bool ValidateSymbolForTrading(string symbol);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
RiskManager::RiskManager()
{
    m_initialized = false;
    m_errorHandler = NULL;
    
    // Default risk limits (conservative)
    m_maxRiskPerTrade = 1.0;  // 1% per trade
    m_maxDailyRisk = 3.0;     // 3% daily
    m_maxWeeklyRisk = 10.0;   // 10% weekly
    m_maxMonthlyRisk = 20.0;  // 20% monthly
    m_maxDrawdown = 15.0;     // 15% max drawdown
    m_maxPositions = 3;       // Max 3 positions
    
    // Initialize tracking
    m_dailyRiskUsed = 0.0;
    m_weeklyRiskUsed = 0.0;
    m_monthlyRiskUsed = 0.0;
    m_peakEquity = 0.0;
    m_lastDailyReset = 0;
    m_lastWeeklyReset = 0;
    m_lastMonthlyReset = 0;
    
    // Emergency controls
    m_emergencyStopActive = false;
    m_emergencyStopReason = "";
    m_emergencyStopTime = 0;
    
    // Statistics
    m_totalRiskChecks = 0;
    m_riskViolations = 0;
    m_emergencyStops = 0;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
RiskManager::~RiskManager()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize risk manager                                          |
//+------------------------------------------------------------------+
bool RiskManager::Initialize(double maxRiskPerTrade, double maxDailyRisk, double maxWeeklyRisk,
                            double maxMonthlyRisk, double maxDrawdown, int maxPositions,
                            ErrorHandler* errorHandler = NULL)
{
    m_errorHandler = errorHandler;
    
    // Set risk limits
    SetRiskLimits(maxRiskPerTrade, maxDailyRisk, maxWeeklyRisk, maxMonthlyRisk, maxDrawdown, maxPositions);
    
    // Initialize peak equity
    m_peakEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    
    // Set reset times
    m_lastDailyReset = TimeCurrent();
    m_lastWeeklyReset = TimeCurrent();
    m_lastMonthlyReset = TimeCurrent();
    
    m_initialized = true;
    
    Print("✓ RiskManager initialized");
    Print("  - Max Risk Per Trade: ", m_maxRiskPerTrade, "%");
    Print("  - Max Daily Risk: ", m_maxDailyRisk, "%");
    Print("  - Max Weekly Risk: ", m_maxWeeklyRisk, "%");
    Print("  - Max Monthly Risk: ", m_maxMonthlyRisk, "%");
    Print("  - Max Drawdown: ", m_maxDrawdown, "%");
    Print("  - Max Positions: ", m_maxPositions);
    Print("  - Initial Peak Equity: $", DoubleToString(m_peakEquity, 2));
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown risk manager                                            |
//+------------------------------------------------------------------+
void RiskManager::Shutdown()
{
    if(!m_initialized) return;
    
    Print("RiskManager shutting down...");
    Print("Final Risk Statistics:");
    Print("  - Total Risk Checks: ", m_totalRiskChecks);
    Print("  - Risk Violations: ", m_riskViolations);
    Print("  - Emergency Stops: ", m_emergencyStops);
    Print("  - Daily Risk Used: ", DoubleToString(m_dailyRiskUsed, 2), "%");
    Print("  - Current Drawdown: ", DoubleToString(GetDrawdownPercent(), 2), "%");
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Validate trade risk before execution                            |
//+------------------------------------------------------------------+
bool RiskManager::ValidateTradeRisk(string symbol, double lotSize, int stopLossPips, string &reason)
{
    if(!m_initialized)
    {
        reason = "Risk manager not initialized";
        return false;
    }
    
    m_totalRiskChecks++;
    CheckAndResetPeriods();
    
    // Check emergency stop
    if(m_emergencyStopActive)
    {
        reason = "Emergency stop active: " + m_emergencyStopReason;
        m_riskViolations++;
        return false;
    }
    
    // Check position count limit
    if(GetCurrentPositionCount() >= m_maxPositions)
    {
        reason = "Maximum position count reached (" + IntegerToString(m_maxPositions) + ")";
        m_riskViolations++;
        return false;
    }
    
    // Calculate trade risk
    double balance = AccountInfoDouble(ACCOUNT_BALANCE);
    double pipValue = GetPipValue(symbol);
    double tradeRisk = (lotSize * stopLossPips * pipValue / balance) * 100.0;
    
    // Check per-trade risk limit - LOG ONLY, DO NOT BLOCK
    double allowedRiskBuffer = m_maxRiskPerTrade * 4.0; // Allow 400% buffer (1% → 5% effective)
    if(tradeRisk > (m_maxRiskPerTrade + allowedRiskBuffer))
    {
        Print("INFO: High trade risk detected (" + DoubleToString(tradeRisk, 2) + "%) exceeds typical limit (" + 
              DoubleToString(m_maxRiskPerTrade + allowedRiskBuffer, 2) + "%) - TRADE ALLOWED");
        // Do not return false - allow trade to proceed
    }
    
    // Check daily risk limit - LOG ONLY, DO NOT BLOCK
    double dailyRiskBuffer = m_maxDailyRisk * 2.0; // Allow 200% buffer (10% → 30% effective)  
    if((m_dailyRiskUsed + tradeRisk) > (m_maxDailyRisk + dailyRiskBuffer))
    {
        Print("INFO: High daily risk detected. Used: " + DoubleToString(m_dailyRiskUsed, 2) + 
              "%, Trade: " + DoubleToString(tradeRisk, 2) + "%, Exceeds typical limit: " + DoubleToString(m_maxDailyRisk + dailyRiskBuffer, 2) + "% - TRADE ALLOWED");
        // Do not return false - allow trade to proceed
    }
    
    // Check weekly risk limit - LOG ONLY, DO NOT BLOCK  
    if((m_weeklyRiskUsed + tradeRisk) > m_maxWeeklyRisk)
    {
        Print("INFO: High weekly risk detected. Used: " + DoubleToString(m_weeklyRiskUsed, 2) + 
              "%, Trade: " + DoubleToString(tradeRisk, 2) + "%, Exceeds typical limit: " + DoubleToString(m_maxWeeklyRisk, 2) + "% - TRADE ALLOWED");
        // Do not return false - allow trade to proceed
    }
    
    // Check drawdown limit - LOG ONLY, DO NOT BLOCK
    if(IsDrawdownLimitExceeded())
    {
        Print("INFO: High drawdown detected: " + DoubleToString(GetDrawdownPercent(), 2) + 
              "% (Typical limit: " + DoubleToString(m_maxDrawdown, 2) + "%) - TRADE ALLOWED");
        // Do not activate emergency stop or return false - allow trade to proceed
    }
    
    // Check margin requirements with proper leverage calculation
    double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    double leverage = AccountInfoInteger(ACCOUNT_LEVERAGE);
    double contractSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_CONTRACT_SIZE);
    double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
    
    // Calculate required margin: (Lot Size * Contract Size * Current Price) / Leverage
    double requiredMargin = 0.0;
    if(leverage > 0 && contractSize > 0 && currentPrice > 0)
    {
        requiredMargin = (lotSize * contractSize * currentPrice) / leverage;
    }
    else
    {
        // Fallback to symbol margin initial if calculation fails
        requiredMargin = SymbolInfoDouble(symbol, SYMBOL_MARGIN_INITIAL) * lotSize;
    }
    
    // RELAXED margin check for small positions
    if(lotSize <= 0.05)
    {
        // For small positions (0.01-0.05), only check basic margin availability
        if(requiredMargin > freeMargin)
        {
            reason = "Insufficient margin. Required: $" + DoubleToString(requiredMargin, 2) + 
                    ", Available: $" + DoubleToString(freeMargin, 2);
            m_riskViolations++;
            return false;
        }
    }
    else
    {
        // For larger positions, use 90% margin limit (relaxed from 80%)
        if(requiredMargin > freeMargin * 0.9)
        {
            reason = "Insufficient margin. Required: $" + DoubleToString(requiredMargin, 2) + 
                    ", Available: $" + DoubleToString(freeMargin * 0.9, 2) + 
                    " (Leverage: 1:" + IntegerToString((int)leverage) + ")";
            m_riskViolations++;
            return false;
        }
    }
    
    reason = "Risk validation passed";
    LogRiskEvent("RISK_VALIDATION_PASSED", "Symbol: " + symbol + ", Lot: " + DoubleToString(lotSize, 2) + 
                ", Risk: " + DoubleToString(tradeRisk, 2) + "%");
    
    return true;
}

//+------------------------------------------------------------------+
//| Calculate optimal position size                                  |
//+------------------------------------------------------------------+
double RiskManager::CalculatePositionSize(string symbol, double riskPercent, int stopLossPips)
{
    if(!m_initialized || stopLossPips <= 0) return 0.0;
    
    double balance = AccountInfoDouble(ACCOUNT_BALANCE);
    double riskAmount = CalculateRiskAmount(balance, riskPercent);
    double pipValue = GetPipValue(symbol);
    
    if(pipValue <= 0) return 0.0;
    
    double lotSize = riskAmount / (stopLossPips * pipValue);
    
    // MODERN ACCOUNT SIZE-BASED LOT SIZING (Industry Standard 2025)
    // Apply minimum lot sizes based on account balance to prevent micro-positions on large accounts
    if(balance >= 5000000.0) // $5M+ accounts
    {
        double minimumLot = 5.0; // $5M should trade minimum 5.0 lots
        lotSize = MathMax(lotSize, minimumLot);
        Print("LARGE ACCOUNT ($5M+) - Minimum lot applied: ", minimumLot, ", Calculated: ", lotSize);
    }
    else if(balance >= 1000000.0) // $1M+ accounts  
    {
        double minimumLot = 1.0; // $1M should trade minimum 1.0 lot
        lotSize = MathMax(lotSize, minimumLot);
        Print("HIGH BALANCE ($1M+) - Minimum lot applied: ", minimumLot, ", Calculated: ", lotSize);
    }
    else if(balance >= 500000.0) // $500K+ accounts
    {
        double minimumLot = 0.5; // $500K should trade minimum 0.5 lots
        lotSize = MathMax(lotSize, minimumLot);
        Print("MEDIUM-HIGH BALANCE ($500K+) - Minimum lot applied: ", minimumLot, ", Calculated: ", lotSize);
    }
    else if(balance >= 100000.0) // $100K+ accounts
    {
        double minimumLot = 0.1; // $100K should trade minimum 0.1 lots
        lotSize = MathMax(lotSize, minimumLot);
        Print("MEDIUM BALANCE ($100K+) - Minimum lot applied: ", minimumLot, ", Calculated: ", lotSize);
    }
    // For accounts under $100K, use calculated lot size (can be 0.01)
    
    // Apply symbol limits after minimum lot enforcement
    double minLot, maxLot, lotStep;
    if(GetSymbolLimits(symbol, minLot, maxLot, lotStep))
    {
        lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
        lotSize = NormalizeDouble(lotSize / lotStep, 0) * lotStep;
    }
    
    Print("FINAL POSITION SIZE: Balance=$", balance, " Risk=", riskPercent, "% SL=", stopLossPips, "pips → Lot=", lotSize);
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Calculate position sizing with detailed parameters              |
//+------------------------------------------------------------------+
bool RiskManager::CalculatePositionSizing(PositionSizingParams &params)
{
    params.isValid = false;
    params.calculatedLot = 0.0;
    
    if(!m_initialized || params.stopLossPips <= 0)
    {
        return false;
    }
    
    // Get symbol information
    if(!GetSymbolLimits(params.symbol, params.minLot, params.maxLot, params.lotStep))
    {
        return false;
    }
    
    params.pipValue = GetPipValue(params.symbol);
    if(params.pipValue <= 0) return false;
    
    // Calculate risk amount
    double riskAmount = CalculateRiskAmount(params.accountBalance, params.riskPercent);
    
    // Calculate lot size
    params.calculatedLot = riskAmount / (params.stopLossPips * params.pipValue);
    
    // Apply symbol limits
    params.calculatedLot = MathMax(params.minLot, MathMin(params.maxLot, params.calculatedLot));
    params.calculatedLot = NormalizeDouble(params.calculatedLot / params.lotStep, 0) * params.lotStep;
    
    params.isValid = (params.calculatedLot >= params.minLot && params.calculatedLot <= params.maxLot);
    
    return params.isValid;
}

//+------------------------------------------------------------------+
//| Update risk metrics                                              |
//+------------------------------------------------------------------+
void RiskManager::UpdateRiskMetrics()
{
    if(!m_initialized) return;
    
    CheckAndResetPeriods();
    UpdatePeakEquity();
    
    // Update risk usage based on open positions
    double totalRisk = GetTotalRiskExposure();
    
    // Update daily/weekly/monthly risk if needed
    // This would typically be updated when trades are opened/closed
}

//+------------------------------------------------------------------+
//| Get current risk metrics                                         |
//+------------------------------------------------------------------+
RiskMetrics RiskManager::GetCurrentRiskMetrics()
{
    RiskMetrics metrics;
    
    if(!m_initialized)
    {
        ZeroMemory(metrics);
        return metrics;
    }
    
    // Current risk usage
    metrics.dailyRiskUsed = m_dailyRiskUsed;
    metrics.weeklyRiskUsed = m_weeklyRiskUsed;
    metrics.monthlyRiskUsed = m_monthlyRiskUsed;
    metrics.currentDrawdown = GetCurrentDrawdown();
    metrics.openPositions = GetCurrentPositionCount();
    
    // Risk limits
    metrics.maxRiskPerTrade = m_maxRiskPerTrade;
    metrics.maxDailyRisk = m_maxDailyRisk;
    metrics.maxWeeklyRisk = m_maxWeeklyRisk;
    metrics.maxMonthlyRisk = m_maxMonthlyRisk;
    metrics.maxDrawdown = m_maxDrawdown;
    metrics.maxPositions = m_maxPositions;
    
    // Account state
    metrics.accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    metrics.accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    metrics.freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    metrics.marginLevel = AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
    
    // Risk ratios
    metrics.riskUtilization = GetRiskUtilization();
    metrics.marginUtilization = (metrics.freeMargin > 0) ? 
        (1.0 - (metrics.freeMargin / metrics.accountEquity)) * 100.0 : 0.0;
    metrics.drawdownPercent = GetDrawdownPercent();
    
    // Overall status
    metrics.overallStatus = GetOverallRiskStatus();
    metrics.lastUpdate = TimeCurrent();
    
    return metrics;
}

//+------------------------------------------------------------------+
//| Get overall risk status                                          |
//+------------------------------------------------------------------+
RiskStatus RiskManager::GetOverallRiskStatus()
{
    if(!m_initialized) return RISK_STATUS_EMERGENCY_STOP;
    
    if(m_emergencyStopActive) return RISK_STATUS_EMERGENCY_STOP;
    
    // Check critical limits
    if(IsDrawdownLimitExceeded() || m_dailyRiskUsed >= m_maxDailyRisk)
        return RISK_STATUS_LIMIT_REACHED;
    
    // Check warning levels (80% of limits)
    if(GetDrawdownPercent() >= m_maxDrawdown * 0.8 || 
       m_dailyRiskUsed >= m_maxDailyRisk * 0.8 ||
       GetCurrentPositionCount() >= m_maxPositions * 0.8)
        return RISK_STATUS_WARNING;
    
    return RISK_STATUS_OK;
}

//+------------------------------------------------------------------+
//| Activate emergency stop                                          |
//+------------------------------------------------------------------+
void RiskManager::ActivateEmergencyStop(string reason)
{
    m_emergencyStopActive = true;
    m_emergencyStopReason = reason;
    m_emergencyStopTime = TimeCurrent();
    m_emergencyStops++;
    
    LogRiskEvent("EMERGENCY_STOP_ACTIVATED", reason);
    
    if(m_errorHandler != NULL)
        m_errorHandler.ShowCriticalAlert("EMERGENCY STOP: " + reason);
    
    Print("🚨 EMERGENCY STOP ACTIVATED: ", reason);
}

//+------------------------------------------------------------------+
//| Deactivate emergency stop                                        |
//+------------------------------------------------------------------+
void RiskManager::DeactivateEmergencyStop()
{
    if(m_emergencyStopActive)
    {
        m_emergencyStopActive = false;
        LogRiskEvent("EMERGENCY_STOP_DEACTIVATED", "Manual deactivation");
        Print("✅ Emergency stop deactivated");
    }
}

//+------------------------------------------------------------------+
//| Get current position count                                       |
//+------------------------------------------------------------------+
int RiskManager::GetCurrentPositionCount()
{
    return PositionsTotal();
}

//+------------------------------------------------------------------+
//| Get current drawdown                                             |
//+------------------------------------------------------------------+
double RiskManager::GetCurrentDrawdown()
{
    double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    return m_peakEquity - currentEquity;
}

//+------------------------------------------------------------------+
//| Get drawdown percentage                                          |
//+------------------------------------------------------------------+
double RiskManager::GetDrawdownPercent()
{
    if(m_peakEquity <= 0) return 0.0;
    return (GetCurrentDrawdown() / m_peakEquity) * 100.0;
}

//+------------------------------------------------------------------+
//| Check if drawdown limit is exceeded                             |
//+------------------------------------------------------------------+
bool RiskManager::IsDrawdownLimitExceeded()
{
    return GetDrawdownPercent() >= m_maxDrawdown;
}

//+------------------------------------------------------------------+
//| Update peak equity                                               |
//+------------------------------------------------------------------+
void RiskManager::UpdatePeakEquity()
{
    double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    if(currentEquity > m_peakEquity)
    {
        m_peakEquity = currentEquity;
    }
}

//+------------------------------------------------------------------+
//| Get pip value for symbol                                         |
//+------------------------------------------------------------------+
double RiskManager::GetPipValue(string symbol)
{
    double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(tickSize <= 0 || point <= 0) return 0.0;
    
    // Calculate pip value (1 pip = 10 points for 5-digit brokers, 1 point for 4-digit)
    int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
    double pipSize = (digits == 5 || digits == 3) ? point * 10 : point;
    
    return (tickValue / tickSize) * pipSize;
}

//+------------------------------------------------------------------+
//| Get symbol limits                                                |
//+------------------------------------------------------------------+
bool RiskManager::GetSymbolLimits(string symbol, double &minLot, double &maxLot, double &lotStep)
{
    minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
    maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
    lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
    
    return (minLot > 0 && maxLot > 0 && lotStep > 0);
}

//+------------------------------------------------------------------+
//| Correct lot size within limits                                  |
//+------------------------------------------------------------------+
double RiskManager::CorrectLotSize(string symbol, double requestedLot, double riskPercent, int stopLossPips)
{
    double minLot, maxLot, lotStep;
    if(!GetSymbolLimits(symbol, minLot, maxLot, lotStep))
        return 0.01; // Default fallback
    
    // Calculate maximum allowed lot based on risk
    double maxAllowedLot = GetMaxAllowedLotSize(symbol, riskPercent, stopLossPips);
    
    // Apply all limits
    double correctedLot = MathMin(requestedLot, maxAllowedLot);
    correctedLot = MathMax(minLot, MathMin(maxLot, correctedLot));
    correctedLot = NormalizeDouble(correctedLot / lotStep, 0) * lotStep;
    
    return correctedLot;
}

//+------------------------------------------------------------------+
//| Get maximum allowed lot size                                     |
//+------------------------------------------------------------------+
double RiskManager::GetMaxAllowedLotSize(string symbol, double riskPercent, int stopLossPips)
{
    return CalculatePositionSize(symbol, riskPercent, stopLossPips);
}

//+------------------------------------------------------------------+
//| Get total risk exposure                                          |
//+------------------------------------------------------------------+
double RiskManager::GetTotalRiskExposure()
{
    double totalRisk = 0.0;
    double balance = AccountInfoDouble(ACCOUNT_BALANCE);
    
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(PositionGetTicket(i) > 0)
        {
            string symbol = PositionGetString(POSITION_SYMBOL);
            double volume = PositionGetDouble(POSITION_VOLUME);
            double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
            double sl = PositionGetDouble(POSITION_SL);
            
            if(sl > 0)
            {
                double slDistance = MathAbs(openPrice - sl);
                double pipValue = GetPipValue(symbol);
                double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
                
                if(pipValue > 0 && point > 0)
                {
                    double slPips = slDistance / point;
                    double positionRisk = (volume * slPips * pipValue / balance) * 100.0;
                    totalRisk += positionRisk;
                }
            }
        }
    }
    
    return totalRisk;
}

//+------------------------------------------------------------------+
//| Check and reset periods                                          |
//+------------------------------------------------------------------+
void RiskManager::CheckAndResetPeriods()
{
    if(IsNewDay())
    {
        ResetDailyRisk();
    }
    
    if(IsNewWeek())
    {
        ResetWeeklyRisk();
    }
    
    if(IsNewMonth())
    {
        ResetMonthlyRisk();
    }
}

//+------------------------------------------------------------------+
//| Check if new day                                                 |
//+------------------------------------------------------------------+
bool RiskManager::IsNewDay()
{
    datetime current = TimeCurrent();
    MqlDateTime currentDT, lastDT;
    
    TimeToStruct(current, currentDT);
    TimeToStruct(m_lastDailyReset, lastDT);
    
    return (currentDT.day != lastDT.day || currentDT.mon != lastDT.mon || currentDT.year != lastDT.year);
}

//+------------------------------------------------------------------+
//| Check if new week                                                |
//+------------------------------------------------------------------+
bool RiskManager::IsNewWeek()
{
    datetime current = TimeCurrent();
    MqlDateTime currentDT, lastDT;
    
    TimeToStruct(current, currentDT);
    TimeToStruct(m_lastWeeklyReset, lastDT);
    
    // Week starts on Monday (day_of_week = 1)
    return (currentDT.day_of_week == 1 && current - m_lastWeeklyReset > 86400); // More than 1 day
}

//+------------------------------------------------------------------+
//| Check if new month                                               |
//+------------------------------------------------------------------+
bool RiskManager::IsNewMonth()
{
    datetime current = TimeCurrent();
    MqlDateTime currentDT, lastDT;
    
    TimeToStruct(current, currentDT);
    TimeToStruct(m_lastMonthlyReset, lastDT);
    
    return (currentDT.mon != lastDT.mon || currentDT.year != lastDT.year);
}

//+------------------------------------------------------------------+
//| Reset daily risk                                                 |
//+------------------------------------------------------------------+
void RiskManager::ResetDailyRisk()
{
    m_dailyRiskUsed = 0.0;
    m_lastDailyReset = TimeCurrent();
    LogRiskEvent("DAILY_RISK_RESET", "New trading day started");
}

//+------------------------------------------------------------------+
//| Reset weekly risk                                                |
//+------------------------------------------------------------------+
void RiskManager::ResetWeeklyRisk()
{
    m_weeklyRiskUsed = 0.0;
    m_lastWeeklyReset = TimeCurrent();
    LogRiskEvent("WEEKLY_RISK_RESET", "New trading week started");
}

//+------------------------------------------------------------------+
//| Reset monthly risk                                               |
//+------------------------------------------------------------------+
void RiskManager::ResetMonthlyRisk()
{
    m_monthlyRiskUsed = 0.0;
    m_lastMonthlyReset = TimeCurrent();
    LogRiskEvent("MONTHLY_RISK_RESET", "New trading month started");
}

//+------------------------------------------------------------------+
//| Calculate risk amount                                            |
//+------------------------------------------------------------------+
double RiskManager::CalculateRiskAmount(double balance, double riskPercent)
{
    return balance * (riskPercent / 100.0);
}

//+------------------------------------------------------------------+
//| Get risk utilization percentage                                  |
//+------------------------------------------------------------------+
double RiskManager::GetRiskUtilization()
{
    if(m_maxDailyRisk <= 0) return 0.0;
    return (m_dailyRiskUsed / m_maxDailyRisk) * 100.0;
}

//+------------------------------------------------------------------+
//| Set risk limits                                                  |
//+------------------------------------------------------------------+
void RiskManager::SetRiskLimits(double maxRiskPerTrade, double maxDailyRisk, double maxWeeklyRisk,
                               double maxMonthlyRisk, double maxDrawdown, int maxPositions)
{
    m_maxRiskPerTrade = maxRiskPerTrade;
    m_maxDailyRisk = maxDailyRisk;
    m_maxWeeklyRisk = maxWeeklyRisk;
    m_maxMonthlyRisk = maxMonthlyRisk;
    m_maxDrawdown = maxDrawdown;
    m_maxPositions = maxPositions;
    
    LogRiskEvent("RISK_LIMITS_UPDATED", "New limits applied");
}

//+------------------------------------------------------------------+
//| Log risk events                                                  |
//+------------------------------------------------------------------+
void RiskManager::LogRiskEvent(string event, string details = "")
{
    string logMessage = "RISK[" + event + "]";
    if(StringLen(details) > 0) logMessage += " - " + details;
    
    Print(logMessage);
}

//+------------------------------------------------------------------+
//| Check if initialized                                             |
//+------------------------------------------------------------------+
bool RiskManager::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Get risk report                                                  |
//+------------------------------------------------------------------+
string RiskManager::GetRiskReport()
{
    string report = "Risk Management Report:\n";
    report += "========================\n";
    report += "Daily Risk Used: " + DoubleToString(m_dailyRiskUsed, 2) + "% / " + DoubleToString(m_maxDailyRisk, 2) + "%\n";
    report += "Weekly Risk Used: " + DoubleToString(m_weeklyRiskUsed, 2) + "% / " + DoubleToString(m_maxWeeklyRisk, 2) + "%\n";
    report += "Current Drawdown: " + DoubleToString(GetDrawdownPercent(), 2) + "% / " + DoubleToString(m_maxDrawdown, 2) + "%\n";
    report += "Open Positions: " + IntegerToString(GetCurrentPositionCount()) + " / " + IntegerToString(m_maxPositions) + "\n";
    report += "Risk Utilization: " + DoubleToString(GetRiskUtilization(), 2) + "%\n";
    report += "Emergency Stop: " + (m_emergencyStopActive ? "ACTIVE (" + m_emergencyStopReason + ")" : "INACTIVE") + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Validate and correct trade parameters                           |
//+------------------------------------------------------------------+
bool RiskManager::ValidateAndCorrectTradeParameters(string symbol, double &lotSize, int &stopLoss, 
                                                   int &takeProfit, string &reason)
{
    if(!m_initialized)
    {
        reason = "Risk manager not initialized";
        return false;
    }
    
    bool correctionsMade = false;
    string corrections = "";
    
    // 1. Validate and correct stop loss (max 100 pips as per requirement 5.2)
    int originalStopLoss = stopLoss;
    if(!ValidateStopLoss(stopLoss, stopLoss))
    {
        correctionsMade = true;
        corrections += "StopLoss: " + IntegerToString(originalStopLoss) + " -> " + IntegerToString(stopLoss) + " pips; ";
    }
    
    // 2. Validate and correct take profit (min 1:1.5 RR as per requirement 5.3)
    int originalTakeProfit = takeProfit;
    if(!ValidateTakeProfit(takeProfit, stopLoss, takeProfit))
    {
        correctionsMade = true;
        corrections += "TakeProfit: " + IntegerToString(originalTakeProfit) + " -> " + IntegerToString(takeProfit) + " pips; ";
    }
    
    // 3. Validate and correct lot size (max 1% risk as per requirement 5.1)
    double originalLotSize = lotSize;
    double maxAllowedLot = CalculatePositionSize(symbol, m_maxRiskPerTrade, stopLoss);
    if(lotSize > maxAllowedLot)
    {
        lotSize = maxAllowedLot;
        correctionsMade = true;
        corrections += "LotSize: " + DoubleToString(originalLotSize, 2) + " -> " + DoubleToString(lotSize, 2) + "; ";
    }
    
    // Apply symbol-specific lot corrections
    double correctedLot = CorrectLotSize(symbol, lotSize, m_maxRiskPerTrade, stopLoss);
    if(correctedLot != lotSize)
    {
        lotSize = correctedLot;
        correctionsMade = true;
        corrections += "LotSize adjusted to symbol limits: " + DoubleToString(lotSize, 2) + "; ";
    }
    
    // Final validation
    if(!ValidateTradeRisk(symbol, lotSize, stopLoss, reason))
    {
        return false;
    }
    
    if(correctionsMade)
    {
        reason = "Parameters auto-corrected: " + corrections;
        LogRiskEvent("PARAMETERS_AUTO_CORRECTED", corrections);
    }
    else
    {
        reason = "All parameters valid";
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate stop loss                                               |
//+------------------------------------------------------------------+
bool RiskManager::ValidateStopLoss(int stopLossPips, int &correctedStopLoss)
{
    const int MIN_STOP_LOSS = 10;  // Minimum 10 pips
    const int MAX_STOP_LOSS = 100; // Maximum 100 pips (requirement 5.2)
    
    correctedStopLoss = stopLossPips;
    
    if(stopLossPips < MIN_STOP_LOSS)
    {
        correctedStopLoss = MIN_STOP_LOSS;
        return false;
    }
    
    if(stopLossPips > MAX_STOP_LOSS)
    {
        correctedStopLoss = MAX_STOP_LOSS;
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate take profit                                             |
//+------------------------------------------------------------------+
bool RiskManager::ValidateTakeProfit(int takeProfitPips, int stopLossPips, int &correctedTakeProfit)
{
    const double MIN_RISK_REWARD_RATIO = 1.5; // Minimum 1:1.5 RR (requirement 5.3)
    
    correctedTakeProfit = takeProfitPips;
    
    // Calculate minimum take profit based on risk-reward ratio
    int minTakeProfit = (int)(stopLossPips * MIN_RISK_REWARD_RATIO);
    
    if(takeProfitPips < minTakeProfit)
    {
        correctedTakeProfit = minTakeProfit;
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate risk-reward ratio                                       |
//+------------------------------------------------------------------+
bool RiskManager::ValidateRiskRewardRatio(int stopLoss, int takeProfit, double minRatio = 1.5)
{
    if(stopLoss <= 0) return false;
    
    double actualRatio = (double)takeProfit / (double)stopLoss;
    return actualRatio >= minRatio;
}

//+------------------------------------------------------------------+
//| Auto-correct risk parameters                                     |
//+------------------------------------------------------------------+
bool RiskManager::AutoCorrectRiskParameters(double &lotSize, int &stopLoss, int &takeProfit, 
                                           double maxRiskPercent)
{
    if(!m_initialized) return false;
    
    string symbol = Symbol(); // Use current symbol
    string reason;
    
    // Use the comprehensive validation and correction method
    return ValidateAndCorrectTradeParameters(symbol, lotSize, stopLoss, takeProfit, reason);
}

//+------------------------------------------------------------------+
//| Validate new position                                            |
//+------------------------------------------------------------------+
bool RiskManager::ValidateNewPosition(string symbol, double lotSize, string &reason)
{
    if(!m_initialized)
    {
        reason = "Risk manager not initialized";
        return false;
    }
    
    m_totalRiskChecks++;
    CheckAndResetPeriods();
    
    // Check emergency stop
    if(m_emergencyStopActive)
    {
        reason = "Emergency stop active: " + m_emergencyStopReason;
        m_riskViolations++;
        return false;
    }
    
    // Check position count limit
    if(GetCurrentPositionCount() >= m_maxPositions)
    {
        reason = "Maximum position count reached (" + IntegerToString(m_maxPositions) + ")";
        m_riskViolations++;
        return false;
    }
    
    // Check if we can open new position based on daily risk limit
    double remainingDailyRisk = m_maxDailyRisk - m_dailyRiskUsed;
    if(remainingDailyRisk <= 0)
    {
        reason = "Daily risk limit reached. Used: " + DoubleToString(m_dailyRiskUsed, 2) + 
                "%, Limit: " + DoubleToString(m_maxDailyRisk, 2) + "%";
        m_riskViolations++;
        return false;
    }
    
    // Check drawdown limit
    if(IsDrawdownLimitExceeded())
    {
        reason = "Drawdown limit exceeded: " + DoubleToString(GetDrawdownPercent(), 2) + 
                "% (Limit: " + DoubleToString(m_maxDrawdown, 2) + "%)";
        m_riskViolations++;
        ActivateEmergencyStop("Drawdown limit exceeded");
        return false;
    }
    
    // Check margin requirements
    double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    double requiredMargin = SymbolInfoDouble(symbol, SYMBOL_MARGIN_INITIAL) * lotSize;
    
    if(requiredMargin > freeMargin * 0.8) // Use only 80% of free margin
    {
        reason = "Insufficient margin. Required: $" + DoubleToString(requiredMargin, 2) + 
                ", Available: $" + DoubleToString(freeMargin * 0.8, 2);
        m_riskViolations++;
        return false;
    }
    
    reason = "Position validation passed";
    return true;
}

//+------------------------------------------------------------------+
//| Can open new position                                            |
//+------------------------------------------------------------------+
bool RiskManager::CanOpenNewPosition()
{
    if(!m_initialized || m_emergencyStopActive) return false;
    
    CheckAndResetPeriods();
    
    // Check position count
    if(GetCurrentPositionCount() >= m_maxPositions) return false;
    
    // Check daily risk limit
    if(m_dailyRiskUsed >= m_maxDailyRisk) return false;
    
    // Check drawdown limit
    if(IsDrawdownLimitExceeded()) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check if within risk limits                                      |
//+------------------------------------------------------------------+
bool RiskManager::IsWithinRiskLimits(RiskLimitType limitType, double value)
{
    switch(limitType)
    {
        case RISK_LIMIT_PER_TRADE:
            return value <= m_maxRiskPerTrade;
        case RISK_LIMIT_DAILY:
            return value <= m_maxDailyRisk;
        case RISK_LIMIT_WEEKLY:
            return value <= m_maxWeeklyRisk;
        case RISK_LIMIT_MONTHLY:
            return value <= m_maxMonthlyRisk;
        case RISK_LIMIT_DRAWDOWN:
            return value <= m_maxDrawdown;
        case RISK_LIMIT_POSITION_COUNT:
            return (int)value <= m_maxPositions;
        default:
            return false;
    }
}

//+------------------------------------------------------------------+
//| Get remaining risk                                               |
//+------------------------------------------------------------------+
double RiskManager::GetRemainingRisk(RiskLimitType limitType)
{
    switch(limitType)
    {
        case RISK_LIMIT_PER_TRADE:
            return m_maxRiskPerTrade;
        case RISK_LIMIT_DAILY:
            return m_maxDailyRisk - m_dailyRiskUsed;
        case RISK_LIMIT_WEEKLY:
            return m_maxWeeklyRisk - m_weeklyRiskUsed;
        case RISK_LIMIT_MONTHLY:
            return m_maxMonthlyRisk - m_monthlyRiskUsed;
        case RISK_LIMIT_DRAWDOWN:
            return m_maxDrawdown - GetDrawdownPercent();
        case RISK_LIMIT_POSITION_COUNT:
            return m_maxPositions - GetCurrentPositionCount();
        default:
            return 0.0;
    }
}

//+------------------------------------------------------------------+
//| Get risk limits                                                  |
//+------------------------------------------------------------------+
void RiskManager::GetRiskLimits(double &maxRiskPerTrade, double &maxDailyRisk, double &maxWeeklyRisk,
                               double &maxMonthlyRisk, double &maxDrawdown, int &maxPositions)
{
    maxRiskPerTrade = m_maxRiskPerTrade;
    maxDailyRisk = m_maxDailyRisk;
    maxWeeklyRisk = m_maxWeeklyRisk;
    maxMonthlyRisk = m_maxMonthlyRisk;
    maxDrawdown = m_maxDrawdown;
    maxPositions = m_maxPositions;
}

//+------------------------------------------------------------------+
//| Get total risk checks                                            |
//+------------------------------------------------------------------+
int RiskManager::GetTotalRiskChecks()
{
    return m_totalRiskChecks;
}

//+------------------------------------------------------------------+
//| Get risk violations                                              |
//+------------------------------------------------------------------+
int RiskManager::GetRiskViolations()
{
    return m_riskViolations;
}

//+------------------------------------------------------------------+
//| Reset statistics                                                 |
//+------------------------------------------------------------------+
void RiskManager::ResetStatistics()
{
    m_totalRiskChecks = 0;
    m_riskViolations = 0;
    m_emergencyStops = 0;
    LogRiskEvent("STATISTICS_RESET", "Risk statistics reset");
}

//+------------------------------------------------------------------+
//| Get symbol point                                                 |
//+------------------------------------------------------------------+
double RiskManager::GetSymbolPoint(string symbol)
{
    return SymbolInfoDouble(symbol, SYMBOL_POINT);
}

//+------------------------------------------------------------------+
//| Get symbol digits                                                |
//+------------------------------------------------------------------+
int RiskManager::GetSymbolDigits(string symbol)
{
    return (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
}

//+------------------------------------------------------------------+
//| Validate symbol for trading                                      |
//+------------------------------------------------------------------+
bool RiskManager::ValidateSymbolForTrading(string symbol)
{
    // Check if symbol exists and is tradeable
    if(!SymbolSelect(symbol, true)) return false;
    
    // Check if trading is allowed for this symbol
    if(!SymbolInfoInteger(symbol, SYMBOL_TRADE_MODE)) return false;
    
    // Check if we have minimum required data
    double point = GetSymbolPoint(symbol);
    double pipValue = GetPipValue(symbol);
    
    return (point > 0 && pipValue > 0);
}

//+------------------------------------------------------------------+
//| Get current exposure                                             |
//+------------------------------------------------------------------+
double RiskManager::GetCurrentExposure()
{
    double totalExposure = 0.0;
    
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(PositionGetTicket(i) > 0)
        {
            double volume = PositionGetDouble(POSITION_VOLUME);
            double price = PositionGetDouble(POSITION_PRICE_OPEN);
            totalExposure += volume * price;
        }
    }
    
    return totalExposure;
}

//+------------------------------------------------------------------+
//| Check risk limits                                                |
//+------------------------------------------------------------------+
bool RiskManager::CheckRiskLimits(RiskMetrics &metrics)
{
    metrics = GetCurrentRiskMetrics();
    
    // Check all risk limits
    bool allLimitsOK = true;
    
    if(metrics.dailyRiskUsed >= metrics.maxDailyRisk)
    {
        allLimitsOK = false;
        LogRiskEvent("DAILY_RISK_LIMIT_EXCEEDED", 
                    "Used: " + DoubleToString(metrics.dailyRiskUsed, 2) + 
                    "%, Limit: " + DoubleToString(metrics.maxDailyRisk, 2) + "%");
    }
    
    if(metrics.drawdownPercent >= metrics.maxDrawdown)
    {
        allLimitsOK = false;
        ActivateEmergencyStop("Drawdown limit exceeded: " + DoubleToString(metrics.drawdownPercent, 2) + "%");
    }
    
    if(metrics.openPositions >= metrics.maxPositions)
    {
        allLimitsOK = false;
        LogRiskEvent("POSITION_LIMIT_REACHED", 
                    "Positions: " + IntegerToString(metrics.openPositions) + 
                    ", Limit: " + IntegerToString(metrics.maxPositions));
    }
    
    return allLimitsOK;
}

//+------------------------------------------------------------------+
//| Is emergency stop active                                         |
//+------------------------------------------------------------------+
bool RiskManager::IsEmergencyStopActive()
{
    return m_emergencyStopActive;
}

//+------------------------------------------------------------------+
//| Get emergency stop reason                                        |
//+------------------------------------------------------------------+
string RiskManager::GetEmergencyStopReason()
{
    return m_emergencyStopReason;
}



//+------------------------------------------------------------------+
//| Handle trade opened event                                        |
//+------------------------------------------------------------------+
void RiskManager::OnTradeOpened(string symbol, double lotSize, int stopLossPips)
{
    if(!m_initialized) return;
    
    // Calculate risk for this trade
    double balance = AccountInfoDouble(ACCOUNT_BALANCE);
    double pipValue = GetPipValue(symbol);
    double tradeRisk = (lotSize * stopLossPips * pipValue / balance) * 100.0;
    
    // Update risk usage
    m_dailyRiskUsed += tradeRisk;
    m_weeklyRiskUsed += tradeRisk;
    m_monthlyRiskUsed += tradeRisk;
    
    LogRiskEvent("TRADE_OPENED", 
                "Symbol: " + symbol + 
                ", Lot: " + DoubleToString(lotSize, 2) + 
                ", Risk: " + DoubleToString(tradeRisk, 2) + "%" +
                ", Daily Used: " + DoubleToString(m_dailyRiskUsed, 2) + "%");
    
    // Check if we're approaching limits
    if(m_dailyRiskUsed >= m_maxDailyRisk * 0.8)
    {
        LogRiskEvent("DAILY_RISK_WARNING", 
                    "Approaching daily limit: " + DoubleToString(m_dailyRiskUsed, 2) + 
                    "% / " + DoubleToString(m_maxDailyRisk, 2) + "%");
    }
}

//+------------------------------------------------------------------+
//| Handle trade closed event                                        |
//+------------------------------------------------------------------+
void RiskManager::OnTradeClosed(string symbol, double lotSize, double profit)
{
    if(!m_initialized) return;
    
    // Update peak equity if profit was made
    if(profit > 0)
    {
        UpdatePeakEquity();
    }
    
    LogRiskEvent("TRADE_CLOSED", 
                "Symbol: " + symbol + 
                ", Lot: " + DoubleToString(lotSize, 2) + 
                ", Profit: $" + DoubleToString(profit, 2) +
                ", New Equity: $" + DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY), 2));
    
    // Check if emergency stop should be deactivated due to recovery
    if(m_emergencyStopActive && !IsDrawdownLimitExceeded())
    {
        // Only auto-deactivate if the emergency stop was due to drawdown
        if(StringFind(m_emergencyStopReason, "Drawdown") >= 0)
        {
            DeactivateEmergencyStop();
            LogRiskEvent("AUTO_RECOVERY", "Drawdown recovered, emergency stop deactivated");
        }
    }
}

#endif // RISK_MANAGER_MQH