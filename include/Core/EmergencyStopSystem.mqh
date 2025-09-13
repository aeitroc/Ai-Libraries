//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                        EmergencyStopSystem.mqh |
//|                     Emergency Stop and Protection System        |
//+------------------------------------------------------------------+

#ifndef EMERGENCY_STOP_SYSTEM_MQH
#define EMERGENCY_STOP_SYSTEM_MQH

#include "ErrorHandler.mqh"
#include "../Utils/RiskManager.mqh"

//--- Emergency stop trigger types
enum EmergencyStopTrigger
{
    EMERGENCY_STOP_MANUAL,
    EMERGENCY_STOP_CRITICAL_ERROR,
    EMERGENCY_STOP_RISK_BREACH,
    EMERGENCY_STOP_DRAWDOWN_LIMIT,
    EMERGENCY_STOP_API_FAILURE,
    EMERGENCY_STOP_SYSTEM_HEALTH,
    EMERGENCY_STOP_ACCOUNT_PROTECTION,
    EMERGENCY_STOP_POSITION_LIMIT
};

//--- System health status
enum SystemHealthStatus
{
    SYSTEM_HEALTH_EXCELLENT,
    SYSTEM_HEALTH_GOOD,
    SYSTEM_HEALTH_WARNING,
    SYSTEM_HEALTH_CRITICAL,
    SYSTEM_HEALTH_EMERGENCY
};

//--- Protection action types
enum ProtectionAction
{
    PROTECTION_ACTION_NONE,
    PROTECTION_ACTION_STOP_NEW_TRADES,
    PROTECTION_ACTION_CLOSE_LOSING_POSITIONS,
    PROTECTION_ACTION_CLOSE_ALL_POSITIONS,
    PROTECTION_ACTION_EMERGENCY_SHUTDOWN
};

//--- Emergency stop information
struct EmergencyStopInfo
{
    bool isActive;
    EmergencyStopTrigger trigger;
    string reason;
    datetime activationTime;
    ProtectionAction actionTaken;
    double accountBalanceAtStop;
    double accountEquityAtStop;
    int positionsClosedCount;
    bool autoRecoveryEnabled;
    datetime nextRecoveryCheck;
};

//--- System health metrics
struct SystemHealthMetrics
{
    SystemHealthStatus overallStatus;
    double healthScore;
    
    // Connection health
    bool apiConnectionHealthy;
    int consecutiveApiFailures;
    datetime lastSuccessfulApiCall;
    
    // Trading health
    bool tradingSystemHealthy;
    int consecutiveTradeFailures;
    double recentSuccessRate;
    
    // Risk health
    bool riskSystemHealthy;
    double currentDrawdown;
    double riskUtilization;
    
    // Account health
    bool accountHealthy;
    double marginLevel;
    double freeMarginPercent;
    
    // Error health
    int criticalErrorCount;
    int totalErrorsLast24h;
    double errorRate;
    
    datetime lastHealthCheck;
};

//+------------------------------------------------------------------+
//| Emergency Stop and Protection System Class                      |
//+------------------------------------------------------------------+
class EmergencyStopSystem
{
private:
    bool m_initialized;
    ErrorHandler* m_errorHandler;
    RiskManager* m_riskManager;
    
    // Emergency stop state
    EmergencyStopInfo m_emergencyStop;
    
    // System health monitoring
    SystemHealthMetrics m_healthMetrics;
    int m_healthCheckIntervalSeconds;
    datetime m_lastHealthCheck;
    
    // Protection thresholds
    double m_criticalDrawdownPercent;
    double m_emergencyDrawdownPercent;
    int m_maxConsecutiveFailures;
    double m_minMarginLevel;
    int m_maxCriticalErrors;
    
    // Auto-recovery settings
    bool m_autoRecoveryEnabled;
    int m_recoveryCheckIntervalMinutes;
    int m_minRecoveryWaitMinutes;
    
    // Statistics
    int m_totalEmergencyStops;
    int m_autoRecoveries;
    int m_manualRecoveries;
    datetime m_lastEmergencyStop;
    
public:
    EmergencyStopSystem();
    ~EmergencyStopSystem();
    
    // Initialization
    bool Initialize(ErrorHandler* errorHandler, RiskManager* riskManager);
    void Shutdown();
    
    // Emergency stop management
    void ActivateEmergencyStop(EmergencyStopTrigger trigger, string reason, ProtectionAction action = PROTECTION_ACTION_CLOSE_ALL_POSITIONS);
    void DeactivateEmergencyStop(bool isManual = true);
    bool IsEmergencyStopActive();
    EmergencyStopInfo GetEmergencyStopInfo();
    
    // System health monitoring
    void UpdateSystemHealth();
    SystemHealthMetrics GetSystemHealthMetrics();
    SystemHealthStatus GetOverallSystemHealth();
    double CalculateHealthScore();
    
    // Protection actions
    bool ExecuteProtectionAction(ProtectionAction action, string reason);
    int CloseAllPositions(string reason);
    int CloseLosingPositions(string reason);
    void SuspendTrading(string reason);
    void ResumeTrading();
    
    // Health checks
    bool CheckCriticalErrors();
    bool CheckRiskLimits();
    bool CheckAccountHealth();
    bool CheckApiHealth();
    bool CheckTradingHealth();
    
    // Auto-recovery
    void CheckAutoRecovery();
    bool CanAutoRecover();
    void AttemptAutoRecovery();
    
    // Manual controls
    void TriggerManualEmergencyStop(string reason);
    void ForceSystemShutdown(string reason);
    
    // Configuration
    void SetProtectionThresholds(double criticalDrawdown, double emergencyDrawdown, 
                               int maxFailures, double minMargin, int maxErrors);
    void SetAutoRecoverySettings(bool enabled, int checkInterval, int minWaitTime);
    void SetHealthCheckInterval(int intervalSeconds);
    
    // Status and reporting
    string GetSystemStatusReport();
    string GetEmergencyStopReport();
    bool IsTradingSuspended();
    bool IsSystemHealthy();
    
    // Utility methods
    bool IsInitialized();
    void ResetStatistics();
    
private:
    void InitializeDefaults();
    void LogEmergencyEvent(string event, string details);
    void SendCriticalAlert(string message);
    void UpdateHealthScore();
    bool ValidateSystemIntegrity();
    void RecordEmergencyStop(EmergencyStopTrigger trigger, string reason);
    string GetTriggerString(EmergencyStopTrigger trigger);
    string GetActionString(ProtectionAction action);
    string GetHealthStatusString(SystemHealthStatus status);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
EmergencyStopSystem::EmergencyStopSystem()
{
    m_initialized = false;
    m_errorHandler = NULL;
    m_riskManager = NULL;
    
    InitializeDefaults();
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
EmergencyStopSystem::~EmergencyStopSystem()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize emergency stop system                                |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::Initialize(ErrorHandler* errorHandler, RiskManager* riskManager)
{
    m_errorHandler = errorHandler;
    m_riskManager = riskManager;
    
    if(m_errorHandler == NULL || m_riskManager == NULL)
    {
        Print("ERROR: EmergencyStopSystem requires ErrorHandler and RiskManager");
        return false;
    }
    
    // Initialize system health metrics
    m_healthMetrics.overallStatus = SYSTEM_HEALTH_GOOD;
    m_healthMetrics.healthScore = 100.0;
    m_healthMetrics.apiConnectionHealthy = true;
    m_healthMetrics.tradingSystemHealthy = true;
    m_healthMetrics.riskSystemHealthy = true;
    m_healthMetrics.accountHealthy = true;
    m_healthMetrics.consecutiveApiFailures = 0;
    m_healthMetrics.consecutiveTradeFailures = 0;
    m_healthMetrics.criticalErrorCount = 0;
    m_healthMetrics.totalErrorsLast24h = 0;
    m_healthMetrics.lastHealthCheck = TimeCurrent();
    
    m_lastHealthCheck = TimeCurrent();
    m_initialized = true;
    
    Print("✓ EmergencyStopSystem initialized");
    Print("  - Critical Drawdown Threshold: ", m_criticalDrawdownPercent, "%");
    Print("  - Emergency Drawdown Threshold: ", m_emergencyDrawdownPercent, "%");
    Print("  - Max Consecutive Failures: ", m_maxConsecutiveFailures);
    Print("  - Min Margin Level: ", m_minMarginLevel, "%");
    Print("  - Auto Recovery: ", m_autoRecoveryEnabled ? "Enabled" : "Disabled");
    
    LogEmergencyEvent("SYSTEM_INITIALIZED", "Emergency stop system ready");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown emergency stop system                                  |
//+------------------------------------------------------------------+
void EmergencyStopSystem::Shutdown()
{
    if(!m_initialized) return;
    
    Print("EmergencyStopSystem shutting down...");
    Print("Emergency Stop Statistics:");
    Print("  - Total Emergency Stops: ", m_totalEmergencyStops);
    Print("  - Auto Recoveries: ", m_autoRecoveries);
    Print("  - Manual Recoveries: ", m_manualRecoveries);
    Print("  - Current Status: ", m_emergencyStop.isActive ? "ACTIVE" : "INACTIVE");
    
    if(m_emergencyStop.isActive)
    {
        LogEmergencyEvent("SYSTEM_SHUTDOWN_WITH_ACTIVE_STOP", 
                         "System shutting down with active emergency stop: " + m_emergencyStop.reason);
    }
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Activate emergency stop                                          |
//+------------------------------------------------------------------+
void EmergencyStopSystem::ActivateEmergencyStop(EmergencyStopTrigger trigger, string reason, ProtectionAction action = PROTECTION_ACTION_CLOSE_ALL_POSITIONS)
{
    if(!m_initialized) return;
    
    // If already active, update with more severe trigger if needed
    if(m_emergencyStop.isActive)
    {
        Print("Emergency stop already active. Current: ", m_emergencyStop.reason, " | New: ", reason);
        
        // Only update if new trigger is more severe
        if(trigger == EMERGENCY_STOP_CRITICAL_ERROR || trigger == EMERGENCY_STOP_SYSTEM_HEALTH)
        {
            m_emergencyStop.trigger = trigger;
            m_emergencyStop.reason = reason;
        }
        return;
    }
    
    // Record account state at emergency stop
    m_emergencyStop.isActive = true;
    m_emergencyStop.trigger = trigger;
    m_emergencyStop.reason = reason;
    m_emergencyStop.activationTime = TimeCurrent();
    m_emergencyStop.actionTaken = action;
    m_emergencyStop.accountBalanceAtStop = AccountInfoDouble(ACCOUNT_BALANCE);
    m_emergencyStop.accountEquityAtStop = AccountInfoDouble(ACCOUNT_EQUITY);
    m_emergencyStop.positionsClosedCount = 0;
    m_emergencyStop.autoRecoveryEnabled = m_autoRecoveryEnabled;
    m_emergencyStop.nextRecoveryCheck = TimeCurrent() + (m_minRecoveryWaitMinutes * 60);
    
    m_totalEmergencyStops++;
    m_lastEmergencyStop = TimeCurrent();
    
    // Execute protection action
    if(action != PROTECTION_ACTION_NONE)
    {
        ExecuteProtectionAction(action, reason);
    }
    
    // Update system health
    m_healthMetrics.overallStatus = SYSTEM_HEALTH_EMERGENCY;
    m_healthMetrics.healthScore = 0.0;
    
    // Log and alert
    string alertMessage = "🚨 EMERGENCY STOP ACTIVATED 🚨\n";
    alertMessage += "Trigger: " + GetTriggerString(trigger) + "\n";
    alertMessage += "Reason: " + reason + "\n";
    alertMessage += "Action: " + GetActionString(action) + "\n";
    alertMessage += "Account Balance: $" + DoubleToString(m_emergencyStop.accountBalanceAtStop, 2) + "\n";
    alertMessage += "Account Equity: $" + DoubleToString(m_emergencyStop.accountEquityAtStop, 2);
    
    SendCriticalAlert(alertMessage);
    LogEmergencyEvent("EMERGENCY_STOP_ACTIVATED", 
                     "Trigger: " + GetTriggerString(trigger) + " | Reason: " + reason + " | Action: " + GetActionString(action));
    
    Print("🚨 EMERGENCY STOP ACTIVATED 🚨");
    Print("  Trigger: ", GetTriggerString(trigger));
    Print("  Reason: ", reason);
    Print("  Action: ", GetActionString(action));
    Print("  Balance at Stop: $", DoubleToString(m_emergencyStop.accountBalanceAtStop, 2));
    Print("  Equity at Stop: $", DoubleToString(m_emergencyStop.accountEquityAtStop, 2));
}

//+------------------------------------------------------------------+
//| Deactivate emergency stop                                        |
//+------------------------------------------------------------------+
void EmergencyStopSystem::DeactivateEmergencyStop(bool isManual = true)
{
    if(!m_initialized || !m_emergencyStop.isActive) return;
    
    string deactivationType = isManual ? "MANUAL" : "AUTO";
    
    LogEmergencyEvent("EMERGENCY_STOP_DEACTIVATED", 
                     "Type: " + deactivationType + " | Duration: " + 
                     IntegerToString((int)(TimeCurrent() - m_emergencyStop.activationTime)) + " seconds");
    
    // Reset emergency stop state
    m_emergencyStop.isActive = false;
    m_emergencyStop.trigger = EMERGENCY_STOP_MANUAL;
    m_emergencyStop.reason = "";
    m_emergencyStop.activationTime = 0;
    m_emergencyStop.actionTaken = PROTECTION_ACTION_NONE;
    
    // Update statistics
    if(isManual)
        m_manualRecoveries++;
    else
        m_autoRecoveries++;
    
    // Update system health
    UpdateSystemHealth();
    
    Print("✅ Emergency stop deactivated (", deactivationType, ")");
    
    // Log deactivation event
    Print("Emergency stop system deactivated - ", deactivationType);
}

//+------------------------------------------------------------------+
//| Execute protection action                                        |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::ExecuteProtectionAction(ProtectionAction action, string reason)
{
    if(!m_initialized) return false;
    
    bool success = false;
    int positionsClosed = 0;
    
    switch(action)
    {
        case PROTECTION_ACTION_STOP_NEW_TRADES:
            SuspendTrading(reason);
            success = true;
            break;
            
        case PROTECTION_ACTION_CLOSE_LOSING_POSITIONS:
            positionsClosed = CloseLosingPositions(reason);
            success = (positionsClosed >= 0);
            break;
            
        case PROTECTION_ACTION_CLOSE_ALL_POSITIONS:
            positionsClosed = CloseAllPositions(reason);
            success = (positionsClosed >= 0);
            SuspendTrading(reason);
            break;
            
        case PROTECTION_ACTION_EMERGENCY_SHUTDOWN:
            positionsClosed = CloseAllPositions(reason);
            SuspendTrading(reason);
            ForceSystemShutdown(reason);
            success = true;
            break;
            
        default:
            success = true; // No action needed
    }
    
    if(positionsClosed > 0)
    {
        m_emergencyStop.positionsClosedCount = positionsClosed;
        Print("Protection action executed: ", GetActionString(action), " - ", positionsClosed, " positions closed");
    }
    
    LogEmergencyEvent("PROTECTION_ACTION_EXECUTED", 
                     "Action: " + GetActionString(action) + " | Positions Closed: " + IntegerToString(positionsClosed) + " | Reason: " + reason);
    
    return success;
}

//+------------------------------------------------------------------+
//| Close all positions                                              |
//+------------------------------------------------------------------+
int EmergencyStopSystem::CloseAllPositions(string reason)
{
    int positionsClosed = 0;
    int totalPositions = PositionsTotal();
    
    Print("Closing all positions due to emergency: ", reason);
    
    for(int i = totalPositions - 1; i >= 0; i--)
    {
        if(PositionGetTicket(i) > 0)
        {
            string symbol = PositionGetString(POSITION_SYMBOL);
            ulong ticket = PositionGetInteger(POSITION_TICKET);
            double volume = PositionGetDouble(POSITION_VOLUME);
            ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
            
            CTrade trade;
            bool result = false;
            
            if(type == POSITION_TYPE_BUY)
                result = trade.Sell(volume, symbol, 0, 0, 0, "Emergency Close: " + reason);
            else
                result = trade.Buy(volume, symbol, 0, 0, 0, "Emergency Close: " + reason);
            
            if(result)
            {
                positionsClosed++;
                Print("✓ Closed position ", ticket, " (", symbol, ", ", DoubleToString(volume, 2), " lots)");
            }
            else
            {
                Print("✗ Failed to close position ", ticket, " - Error: ", trade.ResultRetcode());
            }
            
            Sleep(100); // Small delay between closes
        }
    }
    
    Print("Emergency position closure completed: ", positionsClosed, "/", totalPositions, " positions closed");
    
    // Log position closure
    Print("Emergency positions closed: ", positionsClosed, "/", totalPositions, " - ", reason);
    
    return positionsClosed;
}

//+------------------------------------------------------------------+
//| Close losing positions only                                      |
//+------------------------------------------------------------------+
int EmergencyStopSystem::CloseLosingPositions(string reason)
{
    int positionsClosed = 0;
    int totalPositions = PositionsTotal();
    
    Print("Closing losing positions due to emergency: ", reason);
    
    for(int i = totalPositions - 1; i >= 0; i--)
    {
        if(PositionGetTicket(i) > 0)
        {
            double profit = PositionGetDouble(POSITION_PROFIT);
            
            // Only close losing positions
            if(profit < 0)
            {
                string symbol = PositionGetString(POSITION_SYMBOL);
                ulong ticket = PositionGetInteger(POSITION_TICKET);
                double volume = PositionGetDouble(POSITION_VOLUME);
                ENUM_POSITION_TYPE type = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
                
                CTrade trade;
                bool result = false;
                
                if(type == POSITION_TYPE_BUY)
                    result = trade.Sell(volume, symbol, 0, 0, 0, "Emergency Close Losing: " + reason);
                else
                    result = trade.Buy(volume, symbol, 0, 0, 0, "Emergency Close Losing: " + reason);
                
                if(result)
                {
                    positionsClosed++;
                    Print("✓ Closed losing position ", ticket, " (", symbol, ", P&L: $", DoubleToString(profit, 2), ")");
                }
                else
                {
                    Print("✗ Failed to close losing position ", ticket, " - Error: ", trade.ResultRetcode());
                }
                
                Sleep(100); // Small delay between closes
            }
        }
    }
    
    Print("Emergency losing position closure completed: ", positionsClosed, " losing positions closed");
    
    // Log losing position closure
    Print("Emergency losing positions closed: ", positionsClosed, " - ", reason);
    
    return positionsClosed;
}

//+------------------------------------------------------------------+
//| Update system health metrics                                     |
//+------------------------------------------------------------------+
void EmergencyStopSystem::UpdateSystemHealth()
{
    if(!m_initialized) return;
    
    datetime currentTime = TimeCurrent();
    
    // Skip if too soon since last check
    if(currentTime - m_lastHealthCheck < m_healthCheckIntervalSeconds)
        return;
    
    m_lastHealthCheck = currentTime;
    m_healthMetrics.lastHealthCheck = currentTime;
    
    // Check all health components
    m_healthMetrics.apiConnectionHealthy = CheckApiHealth();
    m_healthMetrics.tradingSystemHealthy = CheckTradingHealth();
    m_healthMetrics.riskSystemHealthy = CheckRiskLimits();
    m_healthMetrics.accountHealthy = CheckAccountHealth();
    
    // Update error metrics
    if(m_errorHandler != NULL)
    {
        m_healthMetrics.criticalErrorCount = m_errorHandler.GetCriticalErrors();
        m_healthMetrics.totalErrorsLast24h = m_errorHandler.GetTotalErrors(); // Simplified
        m_healthMetrics.errorRate = m_errorHandler.GetErrorRate();
    }
    
    // Calculate overall health score
    UpdateHealthScore();
    
    // Determine overall status
    if(m_emergencyStop.isActive)
        m_healthMetrics.overallStatus = SYSTEM_HEALTH_EMERGENCY;
    else if(m_healthMetrics.healthScore >= 90)
        m_healthMetrics.overallStatus = SYSTEM_HEALTH_EXCELLENT;
    else if(m_healthMetrics.healthScore >= 75)
        m_healthMetrics.overallStatus = SYSTEM_HEALTH_GOOD;
    else if(m_healthMetrics.healthScore >= 50)
        m_healthMetrics.overallStatus = SYSTEM_HEALTH_WARNING;
    else
        m_healthMetrics.overallStatus = SYSTEM_HEALTH_CRITICAL;
    
    // Check for emergency conditions
    if(m_healthMetrics.overallStatus == SYSTEM_HEALTH_CRITICAL && !m_emergencyStop.isActive)
    {
        ActivateEmergencyStop(EMERGENCY_STOP_SYSTEM_HEALTH, 
                             "System health critical - Score: " + DoubleToString(m_healthMetrics.healthScore, 1),
                             PROTECTION_ACTION_STOP_NEW_TRADES);
    }
}

//+------------------------------------------------------------------+
//| Calculate system health score                                    |
//+------------------------------------------------------------------+
double EmergencyStopSystem::CalculateHealthScore()
{
    double score = 100.0;
    
    // API health (25% weight)
    if(!m_healthMetrics.apiConnectionHealthy)
        score -= 25.0;
    else if(m_healthMetrics.consecutiveApiFailures > 0)
        score -= (m_healthMetrics.consecutiveApiFailures * 5.0);
    
    // Trading health (20% weight)
    if(!m_healthMetrics.tradingSystemHealthy)
        score -= 20.0;
    else if(m_healthMetrics.consecutiveTradeFailures > 0)
        score -= (m_healthMetrics.consecutiveTradeFailures * 3.0);
    
    // Risk health (25% weight)
    if(!m_healthMetrics.riskSystemHealthy)
        score -= 25.0;
    else
    {
        // Penalize high drawdown
        if(m_healthMetrics.currentDrawdown > m_criticalDrawdownPercent * 0.5)
            score -= 10.0;
        
        // Penalize high risk utilization
        if(m_healthMetrics.riskUtilization > 80.0)
            score -= 10.0;
    }
    
    // Account health (20% weight)
    if(!m_healthMetrics.accountHealthy)
        score -= 20.0;
    else
    {
        // Penalize low margin
        if(m_healthMetrics.marginLevel < m_minMarginLevel * 1.5)
            score -= 10.0;
    }
    
    // Error health (10% weight)
    if(m_healthMetrics.criticalErrorCount > 0)
        score -= (m_healthMetrics.criticalErrorCount * 5.0);
    
    if(m_healthMetrics.errorRate > 10.0)
        score -= 10.0;
    
    // Ensure score is within bounds
    return MathMax(0.0, MathMin(100.0, score));
}

//+------------------------------------------------------------------+
//| Update system health score                                       |
//+------------------------------------------------------------------+
void EmergencyStopSystem::UpdateHealthScore()
{
    double score = 100.0;
    
    // API health (25% weight)
    if(!m_healthMetrics.apiConnectionHealthy)
        score -= 25.0;
    else if(m_healthMetrics.consecutiveApiFailures > 0)
        score -= (m_healthMetrics.consecutiveApiFailures * 5.0);
    
    // Trading health (20% weight)
    if(!m_healthMetrics.tradingSystemHealthy)
        score -= 20.0;
    else if(m_healthMetrics.consecutiveTradeFailures > 0)
        score -= (m_healthMetrics.consecutiveTradeFailures * 3.0);
    
    // Risk health (25% weight)
    if(!m_healthMetrics.riskSystemHealthy)
        score -= 25.0;
    else
    {
        // Penalize high drawdown
        if(m_healthMetrics.currentDrawdown > m_criticalDrawdownPercent * 0.5)
            score -= 10.0;
        
        // Penalize high risk utilization
        if(m_healthMetrics.riskUtilization > 80.0)
            score -= 10.0;
    }
    
    // Account health (20% weight)
    if(!m_healthMetrics.accountHealthy)
        score -= 20.0;
    else
    {
        // Penalize low margin
        if(m_healthMetrics.marginLevel < m_minMarginLevel * 1.5)
            score -= 10.0;
    }
    
    // Error health (10% weight)
    if(m_healthMetrics.criticalErrorCount > 0)
        score -= (m_healthMetrics.criticalErrorCount * 5.0);
    
    if(m_healthMetrics.errorRate > 10.0)
        score -= 10.0;
    
    // Ensure score is within bounds
    m_healthMetrics.healthScore = MathMax(0.0, MathMin(100.0, score));
}

//+------------------------------------------------------------------+
//| Check API health                                                 |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::CheckApiHealth()
{
    // This would be updated by the AI Manager
    // For now, assume healthy if no consecutive failures
    return (m_healthMetrics.consecutiveApiFailures < m_maxConsecutiveFailures);
}

//+------------------------------------------------------------------+
//| Check trading health                                             |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::CheckTradingHealth()
{
    // Check consecutive trade failures
    return (m_healthMetrics.consecutiveTradeFailures < m_maxConsecutiveFailures);
}

//+------------------------------------------------------------------+
//| Check risk limits                                                |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::CheckRiskLimits()
{
    if(m_riskManager == NULL) return false;
    
    // Update risk metrics
    RiskMetrics riskMetrics = m_riskManager.GetCurrentRiskMetrics();
    m_healthMetrics.currentDrawdown = riskMetrics.drawdownPercent;
    m_healthMetrics.riskUtilization = riskMetrics.riskUtilization;
    
    // Check critical drawdown
    if(m_healthMetrics.currentDrawdown >= m_emergencyDrawdownPercent)
    {
        if(!m_emergencyStop.isActive)
        {
            ActivateEmergencyStop(EMERGENCY_STOP_DRAWDOWN_LIMIT,
                                 "Emergency drawdown limit exceeded: " + DoubleToString(m_healthMetrics.currentDrawdown, 2) + "%",
                                 PROTECTION_ACTION_CLOSE_ALL_POSITIONS);
        }
        return false;
    }
    
    // Check critical risk utilization
    if(m_healthMetrics.riskUtilization >= 95.0)
    {
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Check account health                                             |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::CheckAccountHealth()
{
    m_healthMetrics.marginLevel = AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
    double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    double equity = AccountInfoDouble(ACCOUNT_EQUITY);
    
    m_healthMetrics.freeMarginPercent = (equity > 0) ? (freeMargin / equity) * 100.0 : 0.0;
    
    // Check margin level
    if(m_healthMetrics.marginLevel < m_minMarginLevel && m_healthMetrics.marginLevel > 0)
    {
        if(!m_emergencyStop.isActive)
        {
            ActivateEmergencyStop(EMERGENCY_STOP_ACCOUNT_PROTECTION,
                                 "Critical margin level: " + DoubleToString(m_healthMetrics.marginLevel, 2) + "%",
                                 PROTECTION_ACTION_CLOSE_LOSING_POSITIONS);
        }
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Initialize default settings                                      |
//+------------------------------------------------------------------+
void EmergencyStopSystem::InitializeDefaults()
{
    // Emergency stop state
    m_emergencyStop.isActive = false;
    m_emergencyStop.trigger = EMERGENCY_STOP_MANUAL;
    m_emergencyStop.reason = "";
    m_emergencyStop.activationTime = 0;
    m_emergencyStop.actionTaken = PROTECTION_ACTION_NONE;
    m_emergencyStop.accountBalanceAtStop = 0.0;
    m_emergencyStop.accountEquityAtStop = 0.0;
    m_emergencyStop.positionsClosedCount = 0;
    m_emergencyStop.autoRecoveryEnabled = false;
    m_emergencyStop.nextRecoveryCheck = 0;
    
    // Health monitoring settings
    m_healthCheckIntervalSeconds = 60; // Check every minute
    m_lastHealthCheck = 0;
    
    // Protection thresholds (conservative defaults)
    m_criticalDrawdownPercent = 10.0;  // 10% drawdown warning
    m_emergencyDrawdownPercent = 15.0; // 15% emergency stop
    m_maxConsecutiveFailures = 5;      // Max 5 consecutive failures
    m_minMarginLevel = 200.0;          // 200% minimum margin level
    m_maxCriticalErrors = 3;           // Max 3 critical errors
    
    // Auto-recovery settings
    m_autoRecoveryEnabled = false;     // Disabled by default for safety
    m_recoveryCheckIntervalMinutes = 30; // Check every 30 minutes
    m_minRecoveryWaitMinutes = 60;     // Wait at least 1 hour
    
    // Statistics
    m_totalEmergencyStops = 0;
    m_autoRecoveries = 0;
    m_manualRecoveries = 0;
    m_lastEmergencyStop = 0;
}

//+------------------------------------------------------------------+
//| Get system status report                                         |
//+------------------------------------------------------------------+
string EmergencyStopSystem::GetSystemStatusReport()
{
    string report = "=== Emergency Stop System Status ===\n";
    
    // Emergency stop status
    report += "Emergency Stop: " + (m_emergencyStop.isActive ? "ACTIVE" : "INACTIVE") + "\n";
    if(m_emergencyStop.isActive)
    {
        report += "  Trigger: " + GetTriggerString(m_emergencyStop.trigger) + "\n";
        report += "  Reason: " + m_emergencyStop.reason + "\n";
        report += "  Duration: " + IntegerToString((int)(TimeCurrent() - m_emergencyStop.activationTime)) + " seconds\n";
        report += "  Positions Closed: " + IntegerToString(m_emergencyStop.positionsClosedCount) + "\n";
    }
    
    // System health
    report += "\nSystem Health: " + GetHealthStatusString(m_healthMetrics.overallStatus) + "\n";
    report += "Health Score: " + DoubleToString(m_healthMetrics.healthScore, 1) + "/100\n";
    report += "API Health: " + (m_healthMetrics.apiConnectionHealthy ? "OK" : "FAILED") + "\n";
    report += "Trading Health: " + (m_healthMetrics.tradingSystemHealthy ? "OK" : "FAILED") + "\n";
    report += "Risk Health: " + (m_healthMetrics.riskSystemHealthy ? "OK" : "FAILED") + "\n";
    report += "Account Health: " + (m_healthMetrics.accountHealthy ? "OK" : "FAILED") + "\n";
    
    // Statistics
    report += "\nStatistics:\n";
    report += "Total Emergency Stops: " + IntegerToString(m_totalEmergencyStops) + "\n";
    report += "Auto Recoveries: " + IntegerToString(m_autoRecoveries) + "\n";
    report += "Manual Recoveries: " + IntegerToString(m_manualRecoveries) + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Trigger manual emergency stop                                    |
//+------------------------------------------------------------------+
void EmergencyStopSystem::TriggerManualEmergencyStop(string reason)
{
    ActivateEmergencyStop(EMERGENCY_STOP_MANUAL, "Manual trigger: " + reason, PROTECTION_ACTION_CLOSE_ALL_POSITIONS);
}

//+------------------------------------------------------------------+
//| Force system shutdown                                            |
//+------------------------------------------------------------------+
void EmergencyStopSystem::ForceSystemShutdown(string reason)
{
    LogEmergencyEvent("FORCE_SYSTEM_SHUTDOWN", reason);
    SendCriticalAlert("🚨 SYSTEM SHUTDOWN FORCED: " + reason);
    
    Print("🚨 FORCING SYSTEM SHUTDOWN: ", reason);
    
    // This would trigger EA removal in a real implementation
    // For now, just log the event
}

//+------------------------------------------------------------------+
//| Suspend trading                                                  |
//+------------------------------------------------------------------+
void EmergencyStopSystem::SuspendTrading(string reason)
{
    LogEmergencyEvent("TRADING_SUSPENDED", reason);
    Print("⏸️ Trading suspended: ", reason);
}

//+------------------------------------------------------------------+
//| Resume trading                                                   |
//+------------------------------------------------------------------+
void EmergencyStopSystem::ResumeTrading()
{
    LogEmergencyEvent("TRADING_RESUMED", "Trading resumed after emergency stop deactivation");
    Print("▶️ Trading resumed");
}

//+------------------------------------------------------------------+
//| Log emergency event                                              |
//+------------------------------------------------------------------+
void EmergencyStopSystem::LogEmergencyEvent(string event, string details)
{
    string logMessage = "EMERGENCY[" + event + "]";
    if(StringLen(details) > 0) logMessage += " - " + details;
    
    Print(logMessage);
    
    // Log emergency event to console
    Print("EMERGENCY_", event, " - ", details);
}

//+------------------------------------------------------------------+
//| Send critical alert                                              |
//+------------------------------------------------------------------+
void EmergencyStopSystem::SendCriticalAlert(string message)
{
    Print("CRITICAL_ALERT: ", message);
    Alert("AI Trading Engine - " + message);
    
    if(m_errorHandler != NULL)
        m_errorHandler.ShowCriticalAlert(message);
}

//+------------------------------------------------------------------+
//| Get trigger string                                               |
//+------------------------------------------------------------------+
string EmergencyStopSystem::GetTriggerString(EmergencyStopTrigger trigger)
{
    switch(trigger)
    {
        case EMERGENCY_STOP_MANUAL: return "MANUAL";
        case EMERGENCY_STOP_CRITICAL_ERROR: return "CRITICAL_ERROR";
        case EMERGENCY_STOP_RISK_BREACH: return "RISK_BREACH";
        case EMERGENCY_STOP_DRAWDOWN_LIMIT: return "DRAWDOWN_LIMIT";
        case EMERGENCY_STOP_API_FAILURE: return "API_FAILURE";
        case EMERGENCY_STOP_SYSTEM_HEALTH: return "SYSTEM_HEALTH";
        case EMERGENCY_STOP_ACCOUNT_PROTECTION: return "ACCOUNT_PROTECTION";
        case EMERGENCY_STOP_POSITION_LIMIT: return "POSITION_LIMIT";
        default: return "UNKNOWN";
    }
}

//+------------------------------------------------------------------+
//| Get action string                                                |
//+------------------------------------------------------------------+
string EmergencyStopSystem::GetActionString(ProtectionAction action)
{
    switch(action)
    {
        case PROTECTION_ACTION_NONE: return "NONE";
        case PROTECTION_ACTION_STOP_NEW_TRADES: return "STOP_NEW_TRADES";
        case PROTECTION_ACTION_CLOSE_LOSING_POSITIONS: return "CLOSE_LOSING_POSITIONS";
        case PROTECTION_ACTION_CLOSE_ALL_POSITIONS: return "CLOSE_ALL_POSITIONS";
        case PROTECTION_ACTION_EMERGENCY_SHUTDOWN: return "EMERGENCY_SHUTDOWN";
        default: return "UNKNOWN";
    }
}

//+------------------------------------------------------------------+
//| Get health status string                                         |
//+------------------------------------------------------------------+
string EmergencyStopSystem::GetHealthStatusString(SystemHealthStatus status)
{
    switch(status)
    {
        case SYSTEM_HEALTH_EXCELLENT: return "EXCELLENT";
        case SYSTEM_HEALTH_GOOD: return "GOOD";
        case SYSTEM_HEALTH_WARNING: return "WARNING";
        case SYSTEM_HEALTH_CRITICAL: return "CRITICAL";
        case SYSTEM_HEALTH_EMERGENCY: return "EMERGENCY";
        default: return "UNKNOWN";
    }
}

//+------------------------------------------------------------------+
//| Check if emergency stop is active                               |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::IsEmergencyStopActive()
{
    return m_emergencyStop.isActive;
}

//+------------------------------------------------------------------+
//| Get emergency stop info                                          |
//+------------------------------------------------------------------+
EmergencyStopInfo EmergencyStopSystem::GetEmergencyStopInfo()
{
    return m_emergencyStop;
}

//+------------------------------------------------------------------+
//| Get system health metrics                                        |
//+------------------------------------------------------------------+
SystemHealthMetrics EmergencyStopSystem::GetSystemHealthMetrics()
{
    return m_healthMetrics;
}

//+------------------------------------------------------------------+
//| Check if system is healthy                                       |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::IsSystemHealthy()
{
    return (m_healthMetrics.overallStatus == SYSTEM_HEALTH_EXCELLENT || 
            m_healthMetrics.overallStatus == SYSTEM_HEALTH_GOOD);
}

//+------------------------------------------------------------------+
//| Check if trading is suspended                                    |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::IsTradingSuspended()
{
    return m_emergencyStop.isActive;
}

//+------------------------------------------------------------------+
//| Check if initialized                                             |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Set protection thresholds                                        |
//+------------------------------------------------------------------+
void EmergencyStopSystem::SetProtectionThresholds(double criticalDrawdown, double emergencyDrawdown, 
                                                  int maxFailures, double minMargin, int maxErrors)
{
    m_criticalDrawdownPercent = criticalDrawdown;
    m_emergencyDrawdownPercent = emergencyDrawdown;
    m_maxConsecutiveFailures = maxFailures;
    m_minMarginLevel = minMargin;
    m_maxCriticalErrors = maxErrors;
    
    LogEmergencyEvent("THRESHOLDS_UPDATED", 
                     "Critical DD: " + DoubleToString(criticalDrawdown, 1) + "%, Emergency DD: " + DoubleToString(emergencyDrawdown, 1) + "%");
}

//+------------------------------------------------------------------+
//| Reset statistics                                                 |
//+------------------------------------------------------------------+
void EmergencyStopSystem::ResetStatistics()
{
    m_totalEmergencyStops = 0;
    m_autoRecoveries = 0;
    m_manualRecoveries = 0;
    m_lastEmergencyStop = 0;
    
    LogEmergencyEvent("STATISTICS_RESET", "Emergency stop statistics reset");
}

//+------------------------------------------------------------------+
//| Check auto recovery                                              |
//+------------------------------------------------------------------+
void EmergencyStopSystem::CheckAutoRecovery()
{
    if(!m_initialized || !m_emergencyStop.isActive) return;
    
    // Only check if auto recovery is enabled
    if(!m_emergencyStop.autoRecoveryEnabled) return;
    
    // Check if enough time has passed since emergency stop
    datetime currentTime = TimeCurrent();
    if(currentTime < m_emergencyStop.nextRecoveryCheck) return;
    
    // Check if conditions are suitable for recovery
    if(CanAutoRecover())
    {
        AttemptAutoRecovery();
    }
    else
    {
        // Schedule next recovery check
        m_emergencyStop.nextRecoveryCheck = currentTime + (m_recoveryCheckIntervalMinutes * 60);
    }
}

//+------------------------------------------------------------------+
//| Check if auto recovery is possible                              |
//+------------------------------------------------------------------+
bool EmergencyStopSystem::CanAutoRecover()
{
    if(!m_initialized || !m_emergencyStop.isActive) return false;
    
    // Don't auto-recover from manual emergency stops
    if(m_emergencyStop.trigger == EMERGENCY_STOP_MANUAL) return false;
    
    // Don't auto-recover from critical system errors
    if(m_emergencyStop.trigger == EMERGENCY_STOP_CRITICAL_ERROR) return false;
    
    // Check if system health has improved
    UpdateSystemHealth();
    SystemHealthMetrics health = GetSystemHealthMetrics();
    
    // Only recover if system health is good or excellent
    if(health.overallStatus != SYSTEM_HEALTH_GOOD && 
       health.overallStatus != SYSTEM_HEALTH_EXCELLENT) return false;
    
    // Check if enough time has passed (minimum wait time)
    datetime currentTime = TimeCurrent();
    if(currentTime - m_emergencyStop.activationTime < (m_minRecoveryWaitMinutes * 60)) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Attempt auto recovery                                            |
//+------------------------------------------------------------------+
void EmergencyStopSystem::AttemptAutoRecovery()
{
    if(!m_initialized || !m_emergencyStop.isActive) return;
    
    LogEmergencyEvent("AUTO_RECOVERY_ATTEMPT", 
                     "Attempting auto recovery from: " + m_emergencyStop.reason);
    
    // Deactivate emergency stop
    DeactivateEmergencyStop(false); // false = auto recovery
    
    Print("🔄 Auto recovery completed successfully");
}

#endif // EMERGENCY_STOP_SYSTEM_MQH