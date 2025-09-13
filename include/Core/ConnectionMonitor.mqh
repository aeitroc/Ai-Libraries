//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                            ConnectionMonitor.mqh |
//|                     AI Trading Engine Connection Monitor         |
//|                                                                  |
//+------------------------------------------------------------------+

#ifndef CONNECTION_MONITOR_MQH
#define CONNECTION_MONITOR_MQH

//--- Connection Status enumeration
enum ConnectionStatus
{
    CONNECTION_UNKNOWN,
    CONNECTION_CONNECTED,
    CONNECTION_DISCONNECTED,
    CONNECTION_TESTING,
    CONNECTION_RECONNECTING,
    CONNECTION_FAILED
};

//--- Connection Health Metrics structure
struct ConnectionHealthMetrics
{
    ConnectionStatus status;
    datetime lastSuccessfulConnection;
    datetime lastFailedConnection;
    int consecutiveFailures;
    int totalConnectionTests;
    int successfulConnections;
    double averageResponseTime;
    double connectionReliability; // percentage
    string lastError;
    bool isHealthy;
};

//--- Connection Test Result structure
struct ConnectionTestResult
{
    bool success;
    double responseTime;
    int httpCode;
    string errorMessage;
    datetime testTime;
    string modelTested;
};

//+------------------------------------------------------------------+
//| Connection Monitor Class                                         |
//+------------------------------------------------------------------+
// Forward declarations
class MultiModelAIManager;
class ErrorHandler;
class DashboardManager;

class ConnectionMonitor
{
private:
    // Core properties
    bool m_initialized;
    bool m_monitoringActive;
    int m_healthCheckInterval; // seconds
    datetime m_lastHealthCheck;
    datetime m_lastReconnectAttempt;
    int m_reconnectCooldown; // seconds
    
    // Health metrics
    ConnectionHealthMetrics m_healthMetrics;
    ConnectionTestResult m_lastTestResults[3]; // Store last 3 test results
    int m_testResultIndex;
    
    // Component references
    MultiModelAIManager* m_aiManager;
    ErrorHandler* m_errorHandler;
    DashboardManager* m_dashboard;
    
    // Configuration
    int m_maxConsecutiveFailures;
    int m_connectionTimeout;
    bool m_autoReconnectEnabled;
    
    // Statistics
    int m_totalHealthChecks;
    int m_successfulHealthChecks;
    datetime m_monitoringStartTime;
    
public:
    ConnectionMonitor();
    ~ConnectionMonitor();
    
    // Initialization and configuration
    bool Initialize(MultiModelAIManager* aiManager, ErrorHandler* errorHandler = NULL, 
                   DashboardManager* dashboard = NULL);
    void Shutdown();
    
    // Core monitoring functions
    bool StartMonitoring(int healthCheckIntervalSeconds = 300); // 5 minutes default
    void StopMonitoring();
    bool PerformHealthCheck();
    bool TestAllConnections();
    bool TestSingleConnection(int modelIndex);
    
    // Connection management
    bool AttemptReconnection();
    void HandleConnectionFailure(string errorDetails);
    void HandleConnectionSuccess();
    void ResetConnectionMetrics();
    
    // Status and metrics
    ConnectionStatus GetConnectionStatus();
    ConnectionHealthMetrics GetHealthMetrics();
    double GetConnectionReliability();
    bool IsConnectionHealthy();
    string GetConnectionStatusString();
    string GetDetailedStatusReport();
    
    // Configuration
    void SetHealthCheckInterval(int seconds) { m_healthCheckInterval = seconds; }
    void SetMaxConsecutiveFailures(int count) { m_maxConsecutiveFailures = count; }
    void SetConnectionTimeout(int seconds) { m_connectionTimeout = seconds; }
    void EnableAutoReconnect(bool enable) { m_autoReconnectEnabled = enable; }
    
    // Event handlers
    void OnTimer();
    void OnConnectionEvent(bool success, double responseTime, string details);
    
    // Utility methods
    bool IsInitialized() const { return m_initialized; }
    bool IsMonitoringActive() const { return m_monitoringActive; }
    datetime GetLastHealthCheckTime() const { return m_lastHealthCheck; }
    int GetSecondsUntilNextHealthCheck();
    
private:
    // Internal methods
    void InitializeHealthMetrics();
    void UpdateHealthMetrics(bool success, double responseTime, string errorMessage = "");
    void StoreTestResult(bool success, double responseTime, int httpCode, 
                        string errorMessage, string modelTested);
    bool ShouldAttemptReconnection();
    void LogConnectionEvent(string event, string details = "");
    void NotifyDashboard();
    double CalculateAverageResponseTime();
    double CalculateConnectionReliability();
    string FormatUptime();
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
ConnectionMonitor::ConnectionMonitor()
{
    m_initialized = false;
    m_monitoringActive = false;
    m_healthCheckInterval = 300; // 5 minutes
    m_lastHealthCheck = 0;
    m_lastReconnectAttempt = 0;
    m_reconnectCooldown = 60; // 1 minute
    m_testResultIndex = 0;
    
    // Component references
    m_aiManager = NULL;
    m_errorHandler = NULL;
    m_dashboard = NULL;
    
    // Configuration defaults
    m_maxConsecutiveFailures = 3;
    m_connectionTimeout = 30;
    m_autoReconnectEnabled = true;
    
    // Statistics
    m_totalHealthChecks = 0;
    m_successfulHealthChecks = 0;
    m_monitoringStartTime = 0;
    
    InitializeHealthMetrics();
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
ConnectionMonitor::~ConnectionMonitor()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize Connection Monitor                                    |
//+------------------------------------------------------------------+
bool ConnectionMonitor::Initialize(MultiModelAIManager* aiManager, ErrorHandler* errorHandler = NULL, 
                                  DashboardManager* dashboard = NULL)
{
    if(m_initialized)
        return true;
    
    if(aiManager == NULL)
    {
        Print("ERROR: ConnectionMonitor - AI Manager reference is required");
        return false;
    }
    
    m_aiManager = aiManager;
    m_errorHandler = errorHandler;
    m_dashboard = dashboard;
    
    InitializeHealthMetrics();
    
    Print("✓ ConnectionMonitor initialized successfully");
    Print("  - Health Check Interval: ", m_healthCheckInterval, " seconds");
    Print("  - Max Consecutive Failures: ", m_maxConsecutiveFailures);
    Print("  - Connection Timeout: ", m_connectionTimeout, " seconds");
    Print("  - Auto Reconnect: ", m_autoReconnectEnabled ? "ENABLED" : "DISABLED");
    Print("  - Error Handler: ", m_errorHandler != NULL ? "ENABLED" : "DISABLED");
    Print("  - Dashboard Integration: ", m_dashboard != NULL ? "ENABLED" : "DISABLED");
    
    m_initialized = true;
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown Connection Monitor                                      |
//+------------------------------------------------------------------+
void ConnectionMonitor::Shutdown()
{
    if(!m_initialized)
        return;
    
    Print("ConnectionMonitor shutting down...");
    
    StopMonitoring();
    
    // Log final statistics
    if(m_totalHealthChecks > 0)
    {
        Print("Final Connection Statistics:");
        Print("  - Total Health Checks: ", m_totalHealthChecks);
        Print("  - Successful Checks: ", m_successfulHealthChecks);
        Print("  - Success Rate: ", DoubleToString(GetConnectionReliability(), 2), "%");
        Print("  - Monitoring Uptime: ", FormatUptime());
        Print("  - Average Response Time: ", DoubleToString(m_healthMetrics.averageResponseTime, 2), "s");
    }
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Start Connection Monitoring                                      |
//+------------------------------------------------------------------+
bool ConnectionMonitor::StartMonitoring(int healthCheckIntervalSeconds = 300)
{
    if(!m_initialized)
    {
        Print("ERROR: ConnectionMonitor not initialized");
        return false;
    }
    
    if(m_monitoringActive)
    {
        Print("WARNING: Connection monitoring already active");
        return true;
    }
    
    m_healthCheckInterval = healthCheckIntervalSeconds;
    m_monitoringStartTime = TimeCurrent();
    m_lastHealthCheck = 0; // Force immediate health check
    
    // Perform initial comprehensive connection test
    Print("🔍 Starting connection monitoring with initial comprehensive test...");
    bool initialTestPassed = TestAllConnections();
    
    if(initialTestPassed)
    {
        m_healthMetrics.status = CONNECTION_CONNECTED;
        Print("✅ Initial connection test passed - monitoring started");
    }
    else
    {
        m_healthMetrics.status = CONNECTION_FAILED;
        Print("❌ Initial connection test failed - monitoring started in failed state");
        
        if(m_errorHandler != NULL)
        {
            m_errorHandler.HandleAPIError(-1, "Initial connection test failed", "Connection monitoring startup");
        }
    }
    
    m_monitoringActive = true;
    LogConnectionEvent("MONITORING_STARTED", "Health check interval: " + IntegerToString(m_healthCheckInterval) + "s");
    
    // Notify dashboard
    NotifyDashboard();
    
    return true;
}

//+------------------------------------------------------------------+
//| Stop Connection Monitoring                                       |
//+------------------------------------------------------------------+
void ConnectionMonitor::StopMonitoring()
{
    if(!m_monitoringActive)
        return;
    
    Print("Stopping connection monitoring...");
    
    m_monitoringActive = false;
    m_healthMetrics.status = CONNECTION_UNKNOWN;
    
    LogConnectionEvent("MONITORING_STOPPED", "");
    
    // Notify dashboard
    NotifyDashboard();
}

//+------------------------------------------------------------------+
//| Perform Health Check                                             |
//+------------------------------------------------------------------+
bool ConnectionMonitor::PerformHealthCheck()
{
    if(!m_initialized || !m_monitoringActive)
        return false;
    
    m_totalHealthChecks++;
    m_lastHealthCheck = TimeCurrent();
    m_healthMetrics.status = CONNECTION_TESTING;
    
    Print("🔍 Performing connection health check...");
    
    // Test current model first (quick test)
    int currentModelIndex = m_aiManager.GetCurrentModelIndex();
    bool currentModelWorking = TestSingleConnection(currentModelIndex);
    
    if(currentModelWorking)
    {
        m_successfulHealthChecks++;
        HandleConnectionSuccess();
        LogConnectionEvent("HEALTH_CHECK_SUCCESS", "Current model responsive");
        return true;
    }
    
    // Current model failed, test all models
    Print("Current model failed health check, testing all models...");
    bool anyModelWorking = TestAllConnections();
    
    if(anyModelWorking)
    {
        m_successfulHealthChecks++;
        HandleConnectionSuccess();
        LogConnectionEvent("HEALTH_CHECK_SUCCESS", "Fallback model found");
        return true;
    }
    
    // All models failed
    HandleConnectionFailure("All models failed health check");
    LogConnectionEvent("HEALTH_CHECK_FAILED", "All models unresponsive");
    
    // Attempt reconnection if enabled
    if(m_autoReconnectEnabled && ShouldAttemptReconnection())
    {
        Print("Attempting automatic reconnection...");
        AttemptReconnection();
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Test All Connections                                             |
//+------------------------------------------------------------------+
bool ConnectionMonitor::TestAllConnections()
{
    if(!m_initialized || m_aiManager == NULL)
        return false;
    
    Print("🔍 Testing all AI model connections...");
    
    uint startTime = GetTickCount();
    bool result = m_aiManager.TestAllConnections();
    double totalTime = (GetTickCount() - startTime) / 1000.0;
    
    // Store comprehensive test result
    StoreTestResult(result, totalTime, result ? 200 : -1, 
                   result ? "All connections tested" : "Connection test failed", 
                   "All Models");
    
    UpdateHealthMetrics(result, totalTime, result ? "" : "Comprehensive connection test failed");
    
    return result;
}

//+------------------------------------------------------------------+
//| Test Single Connection                                           |
//+------------------------------------------------------------------+
bool ConnectionMonitor::TestSingleConnection(int modelIndex)
{
    if(!m_initialized || m_aiManager == NULL)
        return false;
    
    uint startTime = GetTickCount();
    bool result = m_aiManager.TestModelConnection(modelIndex);
    double responseTime = (GetTickCount() - startTime) / 1000.0;
    
    string modelName = "Model_" + IntegerToString(modelIndex);
    
    // Store test result
    StoreTestResult(result, responseTime, result ? 200 : -1,
                   result ? "Single connection test passed" : "Single connection test failed",
                   modelName);
    
    UpdateHealthMetrics(result, responseTime, result ? "" : "Single model test failed");
    
    return result;
}

//+------------------------------------------------------------------+
//| Attempt Reconnection                                             |
//+------------------------------------------------------------------+
bool ConnectionMonitor::AttemptReconnection()
{
    if(!m_initialized || !ShouldAttemptReconnection())
        return false;
    
    m_lastReconnectAttempt = TimeCurrent();
    m_healthMetrics.status = CONNECTION_RECONNECTING;
    
    Print("🔄 Attempting reconnection...");
    LogConnectionEvent("RECONNECTION_ATTEMPT", "Consecutive failures: " + IntegerToString(m_healthMetrics.consecutiveFailures));
    
    // Reset AI Manager to first model
    if(m_aiManager != NULL)
    {
        m_aiManager.ResetToFirstModel();
    }
    
    // Test all connections
    bool reconnectionSuccessful = TestAllConnections();
    
    if(reconnectionSuccessful)
    {
        Print("✅ Reconnection successful");
        HandleConnectionSuccess();
        LogConnectionEvent("RECONNECTION_SUCCESS", "Connection restored");
        
        if(m_errorHandler != NULL)
        {
            m_errorHandler.HandleSystemError("Connection restored after failure", "Reconnection successful");
        }
        
        return true;
    }
    else
    {
        Print("❌ Reconnection failed");
        m_healthMetrics.status = CONNECTION_FAILED;
        LogConnectionEvent("RECONNECTION_FAILED", "All models still unresponsive");
        
        if(m_errorHandler != NULL)
        {
            m_errorHandler.HandleAPIError(-1, "Reconnection failed", "All models unresponsive");
        }
        
        return false;
    }
}

//+------------------------------------------------------------------+
//| Handle Connection Failure                                        |
//+------------------------------------------------------------------+
void ConnectionMonitor::HandleConnectionFailure(string errorDetails)
{
    m_healthMetrics.status = CONNECTION_FAILED;
    m_healthMetrics.lastFailedConnection = TimeCurrent();
    m_healthMetrics.consecutiveFailures++;
    m_healthMetrics.lastError = errorDetails;
    m_healthMetrics.isHealthy = false;
    
    Print("❌ Connection failure detected: ", errorDetails);
    Print("Consecutive failures: ", m_healthMetrics.consecutiveFailures);
    
    // Update reliability calculation
    m_healthMetrics.connectionReliability = CalculateConnectionReliability();
    
    // Notify dashboard
    NotifyDashboard();
    
    // Log critical error if too many consecutive failures
    if(m_healthMetrics.consecutiveFailures >= m_maxConsecutiveFailures)
    {
        if(m_errorHandler != NULL)
        {
            m_errorHandler.HandleAPIError(-1, "Critical connection failure", 
                                         "Consecutive failures: " + IntegerToString(m_healthMetrics.consecutiveFailures));
        }
    }
}

//+------------------------------------------------------------------+
//| Handle Connection Success                                        |
//+------------------------------------------------------------------+
void ConnectionMonitor::HandleConnectionSuccess()
{
    m_healthMetrics.status = CONNECTION_CONNECTED;
    m_healthMetrics.lastSuccessfulConnection = TimeCurrent();
    m_healthMetrics.consecutiveFailures = 0; // Reset failure counter
    m_healthMetrics.lastError = "";
    m_healthMetrics.isHealthy = true;
    
    // Update reliability calculation
    m_healthMetrics.connectionReliability = CalculateConnectionReliability();
    
    // Notify dashboard
    NotifyDashboard();
}

//+------------------------------------------------------------------+
//| Timer Event Handler                                              |
//+------------------------------------------------------------------+
void ConnectionMonitor::OnTimer()
{
    if(!m_initialized || !m_monitoringActive)
        return;
    
    // Check if it's time for a health check
    if(TimeCurrent() - m_lastHealthCheck >= m_healthCheckInterval)
    {
        PerformHealthCheck();
    }
}

//+------------------------------------------------------------------+
//| Get Connection Status                                            |
//+------------------------------------------------------------------+
ConnectionStatus ConnectionMonitor::GetConnectionStatus()
{
    return m_healthMetrics.status;
}

//+------------------------------------------------------------------+
//| Get Health Metrics                                               |
//+------------------------------------------------------------------+
ConnectionHealthMetrics ConnectionMonitor::GetHealthMetrics()
{
    return m_healthMetrics;
}

//+------------------------------------------------------------------+
//| Get Connection Reliability                                       |
//+------------------------------------------------------------------+
double ConnectionMonitor::GetConnectionReliability()
{
    return CalculateConnectionReliability();
}

//+------------------------------------------------------------------+
//| Check if Connection is Healthy                                   |
//+------------------------------------------------------------------+
bool ConnectionMonitor::IsConnectionHealthy()
{
    return m_healthMetrics.isHealthy && 
           m_healthMetrics.consecutiveFailures < m_maxConsecutiveFailures &&
           m_healthMetrics.status == CONNECTION_CONNECTED;
}

//+------------------------------------------------------------------+
//| Get Connection Status String                                     |
//+------------------------------------------------------------------+
string ConnectionMonitor::GetConnectionStatusString()
{
    switch(m_healthMetrics.status)
    {
        case CONNECTION_CONNECTED: return "Connected";
        case CONNECTION_DISCONNECTED: return "Disconnected";
        case CONNECTION_TESTING: return "Testing...";
        case CONNECTION_RECONNECTING: return "Reconnecting...";
        case CONNECTION_FAILED: return "Failed";
        default: return "Unknown";
    }
}

//+------------------------------------------------------------------+
//| Get Detailed Status Report                                       |
//+------------------------------------------------------------------+
string ConnectionMonitor::GetDetailedStatusReport()
{
    string report = "=== Connection Monitor Status Report ===\n";
    report += "Status: " + GetConnectionStatusString() + "\n";
    report += "Reliability: " + DoubleToString(GetConnectionReliability(), 2) + "%\n";
    report += "Consecutive Failures: " + IntegerToString(m_healthMetrics.consecutiveFailures) + "\n";
    report += "Total Health Checks: " + IntegerToString(m_totalHealthChecks) + "\n";
    report += "Successful Checks: " + IntegerToString(m_successfulHealthChecks) + "\n";
    report += "Average Response Time: " + DoubleToString(m_healthMetrics.averageResponseTime, 2) + "s\n";
    report += "Last Successful Connection: " + TimeToString(m_healthMetrics.lastSuccessfulConnection) + "\n";
    report += "Last Failed Connection: " + TimeToString(m_healthMetrics.lastFailedConnection) + "\n";
    report += "Monitoring Uptime: " + FormatUptime() + "\n";
    report += "Next Health Check: " + IntegerToString(GetSecondsUntilNextHealthCheck()) + "s\n";
    
    if(StringLen(m_healthMetrics.lastError) > 0)
    {
        report += "Last Error: " + m_healthMetrics.lastError + "\n";
    }
    
    return report;
}

//+------------------------------------------------------------------+
//| Get Seconds Until Next Health Check                             |
//+------------------------------------------------------------------+
int ConnectionMonitor::GetSecondsUntilNextHealthCheck()
{
    if(!m_monitoringActive)
        return -1;
    
    int elapsed = (int)(TimeCurrent() - m_lastHealthCheck);
    int remaining = m_healthCheckInterval - elapsed;
    return MathMax(0, remaining);
}

//+------------------------------------------------------------------+
//| Initialize Health Metrics                                        |
//+------------------------------------------------------------------+
void ConnectionMonitor::InitializeHealthMetrics()
{
    m_healthMetrics.status = CONNECTION_UNKNOWN;
    m_healthMetrics.lastSuccessfulConnection = 0;
    m_healthMetrics.lastFailedConnection = 0;
    m_healthMetrics.consecutiveFailures = 0;
    m_healthMetrics.totalConnectionTests = 0;
    m_healthMetrics.successfulConnections = 0;
    m_healthMetrics.averageResponseTime = 0.0;
    m_healthMetrics.connectionReliability = 0.0;
    m_healthMetrics.lastError = "";
    m_healthMetrics.isHealthy = false;
    
    // Initialize test results array
    for(int i = 0; i < 3; i++)
    {
        m_lastTestResults[i].success = false;
        m_lastTestResults[i].responseTime = 0.0;
        m_lastTestResults[i].httpCode = 0;
        m_lastTestResults[i].errorMessage = "";
        m_lastTestResults[i].testTime = 0;
        m_lastTestResults[i].modelTested = "";
    }
}

//+------------------------------------------------------------------+
//| Update Health Metrics                                            |
//+------------------------------------------------------------------+
void ConnectionMonitor::UpdateHealthMetrics(bool success, double responseTime, string errorMessage = "")
{
    m_healthMetrics.totalConnectionTests++;
    
    if(success)
    {
        m_healthMetrics.successfulConnections++;
        m_healthMetrics.lastSuccessfulConnection = TimeCurrent();
        m_healthMetrics.consecutiveFailures = 0;
        m_healthMetrics.lastError = "";
        m_healthMetrics.isHealthy = true;
    }
    else
    {
        m_healthMetrics.consecutiveFailures++;
        m_healthMetrics.lastFailedConnection = TimeCurrent();
        m_healthMetrics.lastError = errorMessage;
        m_healthMetrics.isHealthy = false;
    }
    
    // Update average response time
    m_healthMetrics.averageResponseTime = CalculateAverageResponseTime();
    
    // Update reliability
    m_healthMetrics.connectionReliability = CalculateConnectionReliability();
}

//+------------------------------------------------------------------+
//| Store Test Result                                                |
//+------------------------------------------------------------------+
void ConnectionMonitor::StoreTestResult(bool success, double responseTime, int httpCode, 
                                       string errorMessage, string modelTested)
{
    m_lastTestResults[m_testResultIndex].success = success;
    m_lastTestResults[m_testResultIndex].responseTime = responseTime;
    m_lastTestResults[m_testResultIndex].httpCode = httpCode;
    m_lastTestResults[m_testResultIndex].errorMessage = errorMessage;
    m_lastTestResults[m_testResultIndex].testTime = TimeCurrent();
    m_lastTestResults[m_testResultIndex].modelTested = modelTested;
    
    m_testResultIndex = (m_testResultIndex + 1) % 3;
}

//+------------------------------------------------------------------+
//| Should Attempt Reconnection                                      |
//+------------------------------------------------------------------+
bool ConnectionMonitor::ShouldAttemptReconnection()
{
    if(!m_autoReconnectEnabled)
        return false;
    
    if(m_healthMetrics.consecutiveFailures < 2)
        return false;
    
    // Check cooldown period
    if(TimeCurrent() - m_lastReconnectAttempt < m_reconnectCooldown)
        return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Log Connection Event                                             |
//+------------------------------------------------------------------+
void ConnectionMonitor::LogConnectionEvent(string event, string details = "")
{
    string logMessage = "CONNECTION_MONITOR[" + event + "]";
    if(StringLen(details) > 0)
        logMessage += " - " + details;
    
    Print(logMessage);
}

//+------------------------------------------------------------------+
//| Notify Dashboard                                                 |
//+------------------------------------------------------------------+
void ConnectionMonitor::NotifyDashboard()
{
    if(m_dashboard != NULL)
    {
        // Dashboard will be updated through its regular update cycle
        // This method can be extended to push specific connection status updates
    }
}

//+------------------------------------------------------------------+
//| Calculate Average Response Time                                  |
//+------------------------------------------------------------------+
double ConnectionMonitor::CalculateAverageResponseTime()
{
    if(m_healthMetrics.totalConnectionTests == 0)
        return 0.0;
    
    double totalTime = 0.0;
    int validTests = 0;
    
    for(int i = 0; i < 3; i++)
    {
        if(m_lastTestResults[i].testTime > 0)
        {
            totalTime += m_lastTestResults[i].responseTime;
            validTests++;
        }
    }
    
    return validTests > 0 ? totalTime / validTests : 0.0;
}

//+------------------------------------------------------------------+
//| Calculate Connection Reliability                                 |
//+------------------------------------------------------------------+
double ConnectionMonitor::CalculateConnectionReliability()
{
    if(m_healthMetrics.totalConnectionTests == 0)
        return 0.0;
    
    return (double)m_healthMetrics.successfulConnections / m_healthMetrics.totalConnectionTests * 100.0;
}

//+------------------------------------------------------------------+
//| Format Uptime                                                    |
//+------------------------------------------------------------------+
string ConnectionMonitor::FormatUptime()
{
    if(m_monitoringStartTime == 0)
        return "N/A";
    
    int uptimeSeconds = (int)(TimeCurrent() - m_monitoringStartTime);
    int hours = uptimeSeconds / 3600;
    int minutes = (uptimeSeconds % 3600) / 60;
    int seconds = uptimeSeconds % 60;
    
    return IntegerToString(hours) + "h " + IntegerToString(minutes) + "m " + IntegerToString(seconds) + "s";
}

#endif // CONNECTION_MONITOR_MQH