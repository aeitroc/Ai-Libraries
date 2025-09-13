//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                              DashboardManager.mqh |
//|                           AI Trading Engine Dashboard Manager    |
//|                                                                  |
//+------------------------------------------------------------------+
#ifndef __AI_DASHBOARD_MANAGER_MQH__
#define __AI_DASHBOARD_MANAGER_MQH__

#property copyright "AI Trading Engine"
#property version   "1.0"

// Include necessary MQL5 libraries
#include <Object.mqh>
#include <ChartObjects/ChartObjectsTxtControls.mqh>

// Forward declarations - avoid circular includes
class MultiModelAIManager;
class NewsFilterSystem;
class RiskManager;
class ErrorHandler;

//+------------------------------------------------------------------+
//| Dashboard Status Structure                                       |
//+------------------------------------------------------------------+
struct DashboardStatus
{
    // System Status
    bool systemInitialized;
    bool apiConnected;
    string currentModel;
    string sessionStatus;
    datetime lastUpdate;

    // Account Info
    double balance;
    double equity;
    double currentPL;
    double marginLevel;
    double freeMargin;

    // Trading Activity
    int openPositions;
    int dailyTrades;
    double dailyPL;
    double successRate;
    string lastTradeAction;
    datetime lastTradeTime;

    // AI Status
    string lastDecision;
    double lastConfidence;
    int totalApiCalls;
    double apiSuccessRate;
    string aiStatus;

    // Connection Status
    string connectionStatus;
    double connectionReliability;
    int consecutiveFailures;
    datetime lastHealthCheck;
    bool connectionHealthy;

    // Decision Validation Metrics
    double lastQualityScore;
    string lastQualityRating;
    double averageQualityScore;
    double validationSuccessRate;
    bool advancedValidationEnabled;

    // News Status
    bool newsFilterActive;
    string nextNewsEvent;
    int minutesToNews;
    string newsStatus;

    // Risk Metrics
    double dailyRiskUsed;
    double weeklyRiskUsed;
    double maxDrawdown;
    double currentDrawdown;
    int riskLevel; // 0=Low, 1=Medium, 2=High, 3=Critical
};

//+------------------------------------------------------------------+
//| AI Trading Engine Dashboard Manager                             |
//+------------------------------------------------------------------+
class DashboardManager
{
private:
    // Dashboard properties
    bool m_initialized;
    bool m_visible;
    int m_x, m_y;
    int m_width, m_height;
    int m_updateInterval;
    int m_verticalSpacing;
    int m_horizontalSpacing;
    int m_sectionGap;
    datetime m_lastUpdate;

    // Dynamic section layout helpers
    int m_nextYLeft;   // running Y for left column sections
    int m_nextYRight;  // running Y for right column sections

    // Object names
    string m_prefix;
    string m_backgroundName;
    string m_titleName;

    // Status data
    DashboardStatus m_status;

    // References to other components
    MultiModelAIManager* m_aiManager;
    NewsFilterSystem* m_newsFilter;
    RiskManager* m_riskManager;
    ErrorHandler* m_errorHandler;

    // Account info will be retrieved directly from global functions

    // Private methods
    void CreateBackground();
    void CreateTitle();
    void CreateSystemStatusSection();
    void CreateAccountInfoSection();
    void CreateTradingActivitySection();
    void CreateAIStatusSection();
    void CreateProviderConfigSection();
    void CreateNewsStatusSection();
    void CreateRiskMetricsSection();
    void UpdateSystemStatus();
    void UpdateAccountInfo();
    void UpdateTradingActivity();
    void UpdateAIStatus();
    void UpdateProviderConfig();
    void UpdateNewsStatus();
    void UpdateRiskMetrics();
    void RebuildLayout();
    void CreateLabel(string name, int x, int y, string text, color textColor = clrWhite, int fontSize = 12);  // 8 * 1.2 = 9.6 ≈ 10
    void CreateValueLabel(string name, int x, int y, string text, color textColor = clrLightGray, int fontSize = 12);
    void UpdateLabel(string name, string text, color textColor = clrWhite);
    color GetStatusColor(bool isGood);
    color GetRiskColor(int riskLevel);
    string FormatCurrency(double value);
    string FormatPercentage(double value);

public:
    // Constructor/Destructor
    DashboardManager();
    ~DashboardManager();

    // Core methods
    bool Initialize(int x = 20, int y = 30, int width = 637, int height = 728, int updateIntervalMs = 1000, int verticalSpacing = 18, int horizontalSpacing = 120, int sectionGap = 12);
    void Shutdown();

    // Component references
    void SetAIManager(MultiModelAIManager* aiManager) { m_aiManager = aiManager; }
    void SetNewsFilter(NewsFilterSystem* newsFilter) { m_newsFilter = newsFilter; }
    void SetRiskManager(RiskManager* riskManager) { m_riskManager = riskManager; }
    void SetErrorHandler(ErrorHandler* errorHandler) { m_errorHandler = errorHandler; }

    // Event handlers
    void OnTick();
    void OnTimer();
    void OnChartEvent(const int id, const long& lparam, const double& dparam, const string& sparam);

    // Display control
    void Show();
    void Hide();
    void Toggle();
    void Refresh();

    // Status updates
    void UpdateStatus();
    void SetLastDecision(string action, double confidence, string reasoning);
    void SetValidationMetrics(double qualityScore, string qualityRating,
                            double averageQuality, double successRate, bool enabled);
    void SetLastTrade(string action, datetime time);
    void IncrementDailyTrades();
    void UpdateDailyPL(double pl);

    // Configuration
    void SetPosition(int x, int y);
    void SetSize(int width, int height);
    void SetUpdateInterval(int intervalMs) { m_updateInterval = intervalMs; }

    // Status
    bool IsInitialized() const { return m_initialized; }
    bool IsVisible() const { return m_visible; }
    datetime GetLastUpdateTime() const { return m_lastUpdate; }
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
DashboardManager::DashboardManager()
{
    m_initialized = false;
    m_visible = false;
    m_x = 20;
    m_y = 30;
    m_width = 637;  // 455 * 1.4 = 637 (40% bigger from current size)
    m_height = 728; // 520 * 1.4 = 728 (40% bigger from current size)
    m_updateInterval = 1000;
    m_verticalSpacing = 18; // Default vertical spacing
    m_horizontalSpacing = 120; // Default horizontal spacing
    m_sectionGap = 10; // Default section gap
    m_lastUpdate = 0;

    // Initialize dynamic layout cursors
    m_nextYLeft = 35;   // start below the title
    m_nextYRight = 260; // aligns with left AI section by default

    m_prefix = "ATE_Dashboard_";
    m_backgroundName = m_prefix + "Background";
    m_titleName = m_prefix + "Title";

    // Initialize status
    ZeroMemory(m_status);
    m_status.systemInitialized = false;
    m_status.apiConnected = false;
    m_status.currentModel = "None";
    m_status.connectionStatus = "Disconnected";
    m_status.sessionStatus = "Unknown";
    m_status.lastUpdate = TimeCurrent();

    // Initialize component references
    m_aiManager = NULL;
    m_newsFilter = NULL;
    m_riskManager = NULL;
    m_errorHandler = NULL;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
DashboardManager::~DashboardManager()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize Dashboard                                             |
//+------------------------------------------------------------------+
bool DashboardManager::Initialize(int x, int y, int width, int height, int updateIntervalMs, int verticalSpacing, int horizontalSpacing, int sectionGap)
{
    if(m_initialized)
        return true;

    Print("Initializing AI Trading Engine Dashboard...");

    SetPosition(x, y);
    SetSize(width, height);
    SetUpdateInterval(updateIntervalMs);
    m_verticalSpacing = verticalSpacing;
    m_horizontalSpacing = horizontalSpacing;
    m_sectionGap = sectionGap;

    // Reset dynamic layout cursors when initializing
    m_nextYLeft = 35;   // below title
    m_nextYRight = 35;  // start below title since AI/Provider/News sections removed

    // Clean any old dashboard objects with this prefix to avoid leftover sections
    ObjectsDeleteAll(0, m_prefix, -1);

    // Create dashboard elements
    CreateBackground();
    CreateTitle();
    CreateSystemStatusSection();
    CreateAccountInfoSection();
    CreateTradingActivitySection();
    // CreateAIStatusSection(); // removed per user request
    // CreateProviderConfigSection(); // removed per user request
    // CreateNewsStatusSection(); // removed per user request
    CreateRiskMetricsSection();

    m_initialized = true;
    m_visible = true;
    m_lastUpdate = TimeCurrent();

    Print("AI Trading Engine Dashboard initialized successfully");
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown Dashboard                                               |
//+------------------------------------------------------------------+
void DashboardManager::Shutdown()
{
    if(!m_initialized)
        return;

    Print("Shutting down AI Trading Engine Dashboard...");

    // Remove all dashboard objects
    ObjectsDeleteAll(0, m_prefix, -1);

    m_initialized = false;
    m_visible = false;

    Print("AI Trading Engine Dashboard shut down");
}

//+------------------------------------------------------------------+
//| Modern Color Palette Constants                                   |
//+------------------------------------------------------------------+
// Primary Colors - Professional Dark Theme
#define COLOR_BG_PRIMARY         C'30,41,59'    // Deep slate blue-gray #1E293B
#define COLOR_BG_SECONDARY       C'51,65,85'    // Medium slate gray #334155
#define COLOR_ACCENT_PRIMARY     C'233,165,14'  // Electric blue #0EA5E9
#define COLOR_ACCENT_SECONDARY   C'59,130,246'  // Modern blue #3B82F6

// Status Colors - Modern Palette
#define COLOR_SUCCESS           C'16,185,129'   // Emerald green #10B981
#define COLOR_WARNING           C'245,158,11'   // Amber #F59E0B
#define COLOR_ERROR             C'239,68,68'    // Modern red #EF4444
#define COLOR_INFO              C'14,165,233'   // Sky blue #0EA5E9

// Typography Colors
#define COLOR_TEXT_PRIMARY      C'255,255,255'  // Pure white #FFFFFF
#define COLOR_TEXT_SECONDARY    C'203,213,225'  // Light slate #CBD5E1
#define COLOR_TEXT_MUTED        C'148,163,184'  // Slate gray #94A3B8

// Brand Colors
#define COLOR_BRAND_PRIMARY     C'233,165,14'   // Electric blue #0EA5E9
#define COLOR_BRAND_GLOW        C'56,189,248'   // Light blue glow #38BDF8

//+------------------------------------------------------------------+
//| Create Background                                                |
//+------------------------------------------------------------------+
void DashboardManager::CreateBackground()
{
    if(ObjectCreate(0, m_backgroundName, OBJ_RECTANGLE_LABEL, 0, 0, 0))
    {
        ObjectSetInteger(0, m_backgroundName, OBJPROP_XDISTANCE, m_x);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_YDISTANCE, m_y);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_XSIZE, m_width);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_YSIZE, m_height);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_BGCOLOR, COLOR_BG_PRIMARY);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_BORDER_TYPE, 0);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_CORNER, 0);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_STYLE, 0);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_WIDTH, 2);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_COLOR, COLOR_BRAND_PRIMARY);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_BACK, false);
        // Note: OBJPROP_TRANSPARENCY not available in MQL5 for OBJ_RECTANGLE_LABEL
        ObjectSetInteger(0, m_backgroundName, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_SELECTED, false);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_HIDDEN, true);
        ObjectSetInteger(0, m_backgroundName, OBJPROP_TIMEFRAMES, -1);
    }
}

//+------------------------------------------------------------------+
//| Create Title                                                     |
//+------------------------------------------------------------------+
void DashboardManager::CreateTitle()
{
    CreateLabel(m_titleName, m_x + 10, m_y + 8, "🤖 AI Trading Engine Dashboard", COLOR_BRAND_PRIMARY, 13);  // 11 * 1.2 = 13.2 ≈ 13
}

//+------------------------------------------------------------------+
//| Create System Status Section                                     |
//+------------------------------------------------------------------+
void DashboardManager::CreateSystemStatusSection()
{
    // Start at current left column cursor
    int yOffset = m_nextYLeft;

    CreateLabel(m_prefix + "SystemTitle", m_x + 10, m_y + yOffset, "📊 System Status", COLOR_ACCENT_PRIMARY, 14);  // 9 * 1.2 = 10.8 ≈ 11
    yOffset += (m_verticalSpacing + 5);

    

    CreateLabel(m_prefix + "ConnectionLabel", m_x + 15, m_y + yOffset, "API:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "ConnectionValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "Disconnected", COLOR_ERROR, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "ModelLabel", m_x + 15, m_y + yOffset, "Model:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "ModelValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "None", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    // Removed Session label/value per user request
    // CreateLabel(m_prefix + "SessionLabel", m_x + 15, m_y + yOffset, "Session:", COLOR_TEXT_PRIMARY, 12);
    // CreateValueLabel(m_prefix + "SessionValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "Unknown", COLOR_TEXT_SECONDARY, 12);

    // Advance left column cursor with configurable section gap
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create Account Info Section                                      |
//+------------------------------------------------------------------+
void DashboardManager::CreateAccountInfoSection()
{
    // Continue from left column cursor
    int yOffset = m_nextYLeft;

    CreateLabel(m_prefix + "AccountTitle", m_x + 10, m_y + yOffset, "💰 Account Info", COLOR_ACCENT_PRIMARY, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "BalanceLabel", m_x + 15, m_y + yOffset, "Balance:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "BalanceValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "$0.00", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "EquityLabel", m_x + 15, m_y + yOffset, "Equity:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "EquityValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "$0.00", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "PLLabel", m_x + 15, m_y + yOffset, "P&L:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "PLValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "$0.00", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "MarginLabel", m_x + 15, m_y + yOffset, "Margin:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "MarginValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);

    // Advance left column cursor
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create Trading Activity Section                                  |
//+------------------------------------------------------------------+
void DashboardManager::CreateTradingActivitySection()
{
    // Continue from left column cursor
    int yOffset = m_nextYLeft;

    CreateLabel(m_prefix + "TradingTitle", m_x + 10, m_y + yOffset, "📈 Trading Activity", COLOR_ACCENT_PRIMARY, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "PositionsLabel", m_x + 15, m_y + yOffset, "Positions:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "PositionsValue", m_x + 165 + m_horizontalSpacing, m_y + yOffset, "0", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "DailyTradesLabel", m_x + 15, m_y + yOffset, "Daily Trades:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "DailyTradesValue", m_x + 200 + m_horizontalSpacing, m_y + yOffset, "0", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "DailyPLLabel", m_x + 15, m_y + yOffset, "Daily P&L:", COLOR_TEXT_PRIMARY, 12);
    // Nudge the value 5px to the right for improved alignment
    CreateValueLabel(m_prefix + "DailyPLValue", m_x + 60 + m_horizontalSpacing + 5, m_y + yOffset, "$0.00", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "SuccessLabel", m_x + 15, m_y + yOffset, "Success:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "SuccessValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);

    // Advance left column cursor
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create AI Status Section                                         |
//+------------------------------------------------------------------+
void DashboardManager::CreateAIStatusSection()
{
    // Continue from left column cursor
    int yOffset = m_nextYLeft;

    CreateLabel(m_prefix + "AITitle", m_x + 10, m_y + yOffset, "🧠 AI Status", COLOR_BRAND_GLOW, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "DecisionLabel", m_x + 15, m_y + yOffset, "Decision:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "DecisionValue", m_x + 85 + m_horizontalSpacing, m_y + yOffset, "HOLD", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "ConfidenceLabel", m_x + 15, m_y + yOffset, "Confidence:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "ConfidenceValue", m_x + 85 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "APICallsLabel", m_x + 15, m_y + yOffset, "API Calls:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "APICallsValue", m_x + 35 + m_horizontalSpacing, m_y + yOffset, "0", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "APISuccessLabel", m_x + 15, m_y + yOffset, "API Success:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "APISuccessValue", m_x + 35 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);

    // Set right column start to align with AI section top (first time)
    if(m_nextYRight == 0)
        m_nextYRight = yOffset;

    // Advance left column cursor
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create Provider Configuration Section                            |
//+------------------------------------------------------------------+
void DashboardManager::CreateProviderConfigSection()
{
    // Start at current right column cursor (aligned with AI section)
    int yOffset = (m_nextYRight > 0 ? m_nextYRight : 275);

    CreateLabel(m_prefix + "ProviderTitle", m_x + 350, m_y + yOffset, "⚙️ Provider Config", COLOR_ACCENT_SECONDARY, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "PrimaryProviderLabel", m_x + 350, m_y + yOffset, "Primary:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "PrimaryProviderValue", m_x + 350 + 150, m_y + yOffset, "OpenRouter", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "FallbackProviderLabel", m_x + 350, m_y + yOffset, "Fallback:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "FallbackProviderValue", m_x + 350 + 150, m_y + yOffset, "Claude", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "CurrentModelLabel", m_x + 350, m_y + yOffset, "Model:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "CurrentModelValue", m_x + 350 + 150, m_y + yOffset, "gpt-4", COLOR_INFO, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "ProviderStatusLabel", m_x + 350, m_y + yOffset, "Status:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "ProviderStatusValue", m_x + 350 + 150, m_y + yOffset, "Active", COLOR_SUCCESS, 12);

    // Advance right column cursor
    yOffset += m_verticalSpacing;
    m_nextYRight = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create News Status Section                                       |
//+------------------------------------------------------------------+
void DashboardManager::CreateNewsStatusSection()
{
    // Continue from left column cursor
    int yOffset = m_nextYLeft;

    CreateLabel(m_prefix + "NewsTitle", m_x + 10, m_y + yOffset, "📰 News Status", COLOR_WARNING, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "NewsFilterLabel", m_x + 15, m_y + yOffset, "Filter:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "NewsFilterValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "Inactive", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "NextNewsLabel", m_x + 15, m_y + yOffset, "Next Event:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "NextNewsValue", m_x + 15 + m_horizontalSpacing, m_y + yOffset, "None", COLOR_TEXT_SECONDARY, 12);

    // Advance left column cursor
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Create Risk Metrics Section                                      |
//+------------------------------------------------------------------+
void DashboardManager::CreateRiskMetricsSection()
{
    // Place below Trading Activity in left column.
    // If prior objects exist, ensure we start below the Trading section.
    int yOffset = m_nextYLeft;
    int minBelowTrading = yOffset;
    if(ObjectFind(0, m_prefix + "SuccessValue") >= 0)
    {
        long successY = ObjectGetInteger(0, m_prefix + "SuccessValue", OBJPROP_YDISTANCE);
        minBelowTrading = (int)successY + (m_verticalSpacing * 2);
    }
    yOffset = MathMax(yOffset, minBelowTrading);

    CreateLabel(m_prefix + "RiskTitle", m_x + 10, m_y + yOffset, "⚠️ Risk Metrics", COLOR_ERROR, 14);
    yOffset += (m_verticalSpacing + 5);

    CreateLabel(m_prefix + "DailyRiskLabel", m_x + 15, m_y + yOffset, "Daily Risk:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "DailyRiskValue", m_x + 65 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "DrawdownLabel", m_x + 15, m_y + yOffset, "Drawdown:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "DrawdownValue", m_x + 45 + m_horizontalSpacing, m_y + yOffset, "0%", COLOR_TEXT_SECONDARY, 12);
    yOffset += m_verticalSpacing;

    CreateLabel(m_prefix + "RiskLevelLabel", m_x + 15, m_y + yOffset, "Risk Level:", COLOR_TEXT_PRIMARY, 12);
    CreateValueLabel(m_prefix + "RiskLevelValue", m_x + 85 + m_horizontalSpacing, m_y + yOffset, "Low", COLOR_SUCCESS, 12);

    // Advance left column cursor to keep it at the bottom
    yOffset += m_verticalSpacing;
    m_nextYLeft = yOffset + m_sectionGap;
}

//+------------------------------------------------------------------+
//| Rebuild full dashboard layout                                    |
//+------------------------------------------------------------------+
void DashboardManager::RebuildLayout()
{
    // Reset dynamic layout cursors
    m_nextYLeft = 35;
    m_nextYRight = 35;

    // Remove all existing dashboard objects for clean re-layout
    ObjectsDeleteAll(0, m_prefix, -1);

    // Recreate all sections in order
    CreateBackground();
    CreateTitle();
    CreateSystemStatusSection();
    CreateAccountInfoSection();
    CreateTradingActivitySection();
    CreateRiskMetricsSection();

    // Refresh content values
    UpdateStatus();
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Create Label                                                     |
//+------------------------------------------------------------------+
void DashboardManager::CreateLabel(string name, int x, int y, string text, color textColor = clrWhite, int fontSize = 12)
{
    if(ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0))
    {
        ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
        ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
        ObjectSetString(0, name, OBJPROP_TEXT, text);
        ObjectSetInteger(0, name, OBJPROP_COLOR, textColor);
        ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
        ObjectSetString(0, name, OBJPROP_FONT, "Consolas");
        ObjectSetInteger(0, name, OBJPROP_CORNER, 0);
        ObjectSetInteger(0, name, OBJPROP_ANCHOR, 0);
        ObjectSetInteger(0, name, OBJPROP_BACK, false);
        // Remove OBJPROP_TRANSPARENCY as it may not be valid in MQL5
        // ObjectSetInteger(0, name, OBJPROP_TRANSPARENCY, 0);
        ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
        ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
        ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
        ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, -1);
    }
}

//+------------------------------------------------------------------+
//| Create Value Label                                               |
//+------------------------------------------------------------------+
void DashboardManager::CreateValueLabel(string name, int x, int y, string text, color textColor = clrLightGray, int fontSize = 12)
{
    CreateLabel(name, x, y, text, textColor, fontSize);
}

//+------------------------------------------------------------------+
//| Update Label                                                     |
//+------------------------------------------------------------------+
void DashboardManager::UpdateLabel(string name, string text, color textColor = clrWhite)
{
    if(ObjectFind(0, name) >= 0)
    {
        ObjectSetString(0, name, OBJPROP_TEXT, text);
        ObjectSetInteger(0, name, OBJPROP_COLOR, textColor);
    }
}

//+------------------------------------------------------------------+
//| Get Status Color                                                 |
//+------------------------------------------------------------------+
color DashboardManager::GetStatusColor(bool isGood)
{
    return isGood ? COLOR_SUCCESS : COLOR_ERROR;
}

//+------------------------------------------------------------------+
//| Get Risk Color                                                   |
//+------------------------------------------------------------------+
color DashboardManager::GetRiskColor(int riskLevel)
{
    switch(riskLevel)
    {
        case 0: return COLOR_SUCCESS;        // Low
        case 1: return COLOR_WARNING;        // Medium
        case 2: return COLOR_ERROR;          // High
        case 3: return COLOR_ERROR;          // Critical
        default: return COLOR_TEXT_MUTED;
    }
}

//+------------------------------------------------------------------+
//| Format Currency                                                  |
//+------------------------------------------------------------------+
string DashboardManager::FormatCurrency(double value)
{
    return "$" + DoubleToString(value, 2);
}

//+------------------------------------------------------------------+
//| Format Percentage                                                |
//+------------------------------------------------------------------+
string DashboardManager::FormatPercentage(double value)
{
    // Auto-detect if the value is a fraction (0..1) and scale to percent.
    // If already a percentage (e.g., 52.3), keep as is.
    double v = value;
    if(v >= 0.0 && v <= 1.0)
        v = v * 100.0;

    // Clamp to a reasonable display range to avoid extreme values cluttering UI
    if(v > 9999.9)
        v = 9999.9;
    if(v < -9999.9)
        v = -9999.9;

    return DoubleToString(v, 1) + "%";
}

//+------------------------------------------------------------------+
//| On Tick Event                                                    |
//+------------------------------------------------------------------+
void DashboardManager::OnTick()
{
    if(!m_initialized || !m_visible)
        return;

    // Update real-time data (prices, P&L)
    UpdateAccountInfo();
}

//+------------------------------------------------------------------+
//| On Timer Event                                                   |
//+------------------------------------------------------------------+
void DashboardManager::OnTimer()
{
    if(!m_initialized || !m_visible)
        return;

    static datetime lastTimerUpdate = 0;
    datetime currentTime = TimeCurrent();

    if(currentTime - lastTimerUpdate >= m_updateInterval / 1000)
    {
        UpdateStatus();
        lastTimerUpdate = currentTime;
        m_lastUpdate = currentTime;
    }
}

//+------------------------------------------------------------------+
//| On Chart Event                                                   |
//+------------------------------------------------------------------+
void DashboardManager::OnChartEvent(const int id, const long& lparam, const double& dparam, const string& sparam)
{
    if(!m_initialized)
        return;

    // Handle keyboard shortcuts
    if(id == CHARTEVENT_KEYDOWN)
    {
        switch((int)lparam)
        {
            case 68: // 'D' key - Toggle dashboard
                Toggle();
                break;

            case 82: // 'R' key - Refresh dashboard
                Refresh();
                break;
        }
    }
}

//+------------------------------------------------------------------+
//| Show Dashboard                                                   |
//+------------------------------------------------------------------+
void DashboardManager::Show()
{
    if(!m_initialized || m_visible)
        return;

    // Show all objects
    for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
    {
        string objName = ObjectName(0, i);
        if(StringFind(objName, m_prefix) == 0)
        {
            ObjectSetInteger(0, objName, OBJPROP_TIMEFRAMES, -1);
        }
    }

    m_visible = true;
    ChartRedraw();
    Print("AI Trading Engine Dashboard is now visible");
}

//+------------------------------------------------------------------+
//| Hide Dashboard                                                   |
//+------------------------------------------------------------------+
void DashboardManager::Hide()
{
    if(!m_initialized || !m_visible)
        return;

    // Hide all objects
    for(int i = ObjectsTotal(0) - 1; i >= 0; i--)
    {
        string objName = ObjectName(0, i);
        if(StringFind(objName, m_prefix) == 0)
        {
            ObjectSetInteger(0, objName, OBJPROP_TIMEFRAMES, 0);
        }
    }

    m_visible = false;
    ChartRedraw();
    Print("AI Trading Engine Dashboard is now hidden");
}

//+------------------------------------------------------------------+
//| Toggle Dashboard Visibility                                      |
//+------------------------------------------------------------------+
void DashboardManager::Toggle()
{
    if(m_visible)
        Hide();
    else
        Show();
}

//+------------------------------------------------------------------+
//| Refresh Dashboard                                                |
//+------------------------------------------------------------------+
void DashboardManager::Refresh()
{
    if(!m_initialized)
        return;

    // Rebuild layout to apply any positional changes
    RebuildLayout();
    Print("AI Trading Engine Dashboard rebuilt & refreshed");
}

//+------------------------------------------------------------------+
//| Update Status                                                    |
//+------------------------------------------------------------------+
void DashboardManager::UpdateStatus()
{
    UpdateSystemStatus();
    UpdateAccountInfo();
    UpdateTradingActivity();
    UpdateAIStatus();      // Re-enabled to show actual AI status
    // UpdateProviderConfig(); // removed section
    // UpdateNewsStatus();     // removed section
    UpdateRiskMetrics();
}

//+------------------------------------------------------------------+
//| Update System Status                                             |
//+------------------------------------------------------------------+
void DashboardManager::UpdateSystemStatus()
{
    // Update system status
    string systemStatus = m_status.systemInitialized ? "Active" : "Initializing";
    color systemColor = GetStatusColor(m_status.systemInitialized);
    UpdateLabel(m_prefix + "SystemValue", systemStatus, systemColor);

    // Update connection status
    UpdateLabel(m_prefix + "ConnectionValue", m_status.connectionStatus, GetStatusColor(m_status.apiConnected));

    // Update current model
    UpdateLabel(m_prefix + "ModelValue", m_status.currentModel, COLOR_INFO);

    // Update session status (removed as per user request)
    // UpdateLabel(m_prefix + "SessionValue", m_status.sessionStatus, COLOR_TEXT_SECONDARY);
}

//+------------------------------------------------------------------+
//| Update Account Info                                              |
//+------------------------------------------------------------------+
void DashboardManager::UpdateAccountInfo()
{
    m_status.balance = AccountInfoDouble(ACCOUNT_BALANCE);
    m_status.equity = AccountInfoDouble(ACCOUNT_EQUITY);
    m_status.currentPL = m_status.equity - m_status.balance;
    m_status.marginLevel = AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
    m_status.freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);

    UpdateLabel(m_prefix + "BalanceValue", FormatCurrency(m_status.balance), COLOR_TEXT_PRIMARY);
    UpdateLabel(m_prefix + "EquityValue", FormatCurrency(m_status.equity), COLOR_TEXT_PRIMARY);

    color plColor = m_status.currentPL >= 0 ? COLOR_SUCCESS : COLOR_ERROR;
    UpdateLabel(m_prefix + "PLValue", FormatCurrency(m_status.currentPL), plColor);

    color marginColor = m_status.marginLevel > 200 ? COLOR_SUCCESS : (m_status.marginLevel > 100 ? COLOR_WARNING : COLOR_ERROR);
    UpdateLabel(m_prefix + "MarginValue", FormatPercentage(m_status.marginLevel), marginColor);
}

//+------------------------------------------------------------------+
//| Update Trading Activity                                          |
//+------------------------------------------------------------------+
void DashboardManager::UpdateTradingActivity()
{
    // Count open positions
    m_status.openPositions = PositionsTotal();

    UpdateLabel(m_prefix + "PositionsValue", IntegerToString(m_status.openPositions), COLOR_TEXT_PRIMARY);
    UpdateLabel(m_prefix + "DailyTradesValue", IntegerToString(m_status.dailyTrades), COLOR_TEXT_PRIMARY);

    color dailyPLColor = m_status.dailyPL >= 0 ? COLOR_SUCCESS : COLOR_ERROR;
    UpdateLabel(m_prefix + "DailyPLValue", FormatCurrency(m_status.dailyPL), dailyPLColor);

    UpdateLabel(m_prefix + "SuccessValue", FormatPercentage(m_status.successRate), COLOR_TEXT_PRIMARY);
}

//+------------------------------------------------------------------+
//| Update AI Status                                                 |
//+------------------------------------------------------------------+
void DashboardManager::UpdateAIStatus()
{
    // Update AI status if AI Manager is available
    if(m_aiManager != NULL)
    {
        m_status.currentModel = m_aiManager.GetCurrentModel();
        m_status.totalApiCalls = m_aiManager.GetTotalApiCalls();
        m_status.apiSuccessRate = m_aiManager.GetSuccessRate();
        // For now, assume connected if we have a current model
        m_status.apiConnected = (StringLen(m_status.currentModel) > 0);
        m_status.connectionStatus = m_status.apiConnected ? "Connected" : "Disconnected";
    }

    color decisionColor = COLOR_TEXT_PRIMARY;
    if(m_status.lastDecision == "BUY") decisionColor = COLOR_SUCCESS;
    else if(m_status.lastDecision == "SELL") decisionColor = COLOR_ERROR;
    else if(m_status.lastDecision == "HOLD") decisionColor = COLOR_WARNING;

    UpdateLabel(m_prefix + "DecisionValue", m_status.lastDecision, decisionColor);
    UpdateLabel(m_prefix + "ConfidenceValue", FormatPercentage(m_status.lastConfidence * 100), COLOR_BRAND_GLOW);
    UpdateLabel(m_prefix + "APICallsValue", IntegerToString(m_status.totalApiCalls), COLOR_TEXT_PRIMARY);
    UpdateLabel(m_prefix + "APISuccessValue", FormatPercentage(m_status.apiSuccessRate), COLOR_INFO);
}

//+------------------------------------------------------------------+
//| Update Provider Configuration                                    |
//+------------------------------------------------------------------+
void DashboardManager::UpdateProviderConfig()
{
    // Update provider configuration if AI Manager is available
    if(m_aiManager != NULL)
    {
        // These calls will be enabled when the AI Manager interface is properly defined
        // string currentProvider = m_aiManager.GetCurrentProvider();
        // string fallbackProvider = m_aiManager.GetFallbackProvider();
        // string currentModel = m_aiManager.GetCurrentModel();
        // bool providerActive = m_aiManager.IsProviderActive();

        // For now, use placeholder values
        string currentProvider = "OpenRouter";
        string fallbackProvider = "Claude";
        string currentModel = "gpt-4";
        bool providerActive = true;

        UpdateLabel(m_prefix + "PrimaryProviderValue", currentProvider, clrLightGray);
        UpdateLabel(m_prefix + "FallbackProviderValue", fallbackProvider, clrLightGray);
        UpdateLabel(m_prefix + "CurrentModelValue", currentModel, clrLightGray);

        string statusText = providerActive ? "Active" : "Inactive";
        color statusColor = GetStatusColor(providerActive);
        UpdateLabel(m_prefix + "ProviderStatusValue", statusText, statusColor);
    }
    else
    {
        // Default values when AI Manager is not available
        UpdateLabel(m_prefix + "PrimaryProviderValue", "Not Set", clrRed);
        UpdateLabel(m_prefix + "FallbackProviderValue", "Not Set", clrRed);
        UpdateLabel(m_prefix + "CurrentModelValue", "None", clrRed);
        UpdateLabel(m_prefix + "ProviderStatusValue", "Inactive", clrRed);
    }
}

//+------------------------------------------------------------------+
//| Update News Status                                               |
//+------------------------------------------------------------------+
void DashboardManager::UpdateNewsStatus()
{
    // Update news status if News Filter is available
    // Note: Method calls will be implemented when News Filter is properly integrated
    if(m_newsFilter != NULL)
    {
        // These calls will be enabled when the News Filter interface is properly defined
        // m_status.newsFilterActive = m_newsFilter.IsNewsFilterActive();
        // m_status.nextNewsEvent = m_newsFilter.GetNextHighImpactEvent();
        // m_status.minutesToNews = m_newsFilter.GetMinutesToNextNews();
        // m_status.newsStatus = m_newsFilter.GetNewsStatus();
    }

    string filterStatus = m_status.newsFilterActive ? "Active" : "Inactive";
    color filterColor = GetStatusColor(!m_status.newsFilterActive); // Green when inactive (trading allowed)
    UpdateLabel(m_prefix + "NewsFilterValue", filterStatus, filterColor);

    string nextEvent = m_status.nextNewsEvent;
    if(m_status.minutesToNews > 0 && m_status.minutesToNews <= 120)
    {
        nextEvent = IntegerToString(m_status.minutesToNews) + "m";
    }
    else if(StringLen(nextEvent) == 0)
    {
        nextEvent = "None";
    }

    UpdateLabel(m_prefix + "NextNewsValue", nextEvent, clrLightGray);
}

//+------------------------------------------------------------------+
//| Update Risk Metrics                                              |
//+------------------------------------------------------------------+
void DashboardManager::UpdateRiskMetrics()
{
    if(m_riskManager != NULL)
    {
        // These would be implemented when RiskManager is available
        // m_status.dailyRiskUsed = m_riskManager.GetDailyRiskUsed();
        // m_status.currentDrawdown = m_riskManager.GetCurrentDrawdown();
        // m_status.riskLevel = m_riskManager.GetRiskLevel();
    }

    UpdateLabel(m_prefix + "DailyRiskValue", FormatPercentage(m_status.dailyRiskUsed), clrWhite);
    UpdateLabel(m_prefix + "DrawdownValue", FormatPercentage(m_status.currentDrawdown), clrWhite);

    string riskLevelText = "Low";
    switch(m_status.riskLevel)
    {
        case 0: riskLevelText = "Low"; break;
        case 1: riskLevelText = "Medium"; break;
        case 2: riskLevelText = "High"; break;
        case 3: riskLevelText = "Critical"; break;
    }

    UpdateLabel(m_prefix + "RiskLevelValue", riskLevelText, GetRiskColor(m_status.riskLevel));
}

//+------------------------------------------------------------------+
//| Set Position                                                     |
//+------------------------------------------------------------------+
void DashboardManager::SetPosition(int x, int y)
{
    m_x = x;
    m_y = y;
}

//+------------------------------------------------------------------+
//| Set Size                                                         |
//+------------------------------------------------------------------+
void DashboardManager::SetSize(int width, int height)
{
    m_width = width;
    m_height = height;
}

//+------------------------------------------------------------------+
//| Set Last Decision                                                |
//+------------------------------------------------------------------+
void DashboardManager::SetLastDecision(string action, double confidence, string reasoning)
{
    m_status.lastDecision = action;
    m_status.lastConfidence = confidence;
    m_status.aiStatus = reasoning;
}

//+------------------------------------------------------------------+
//| Set Decision Validation Metrics                                 |
//+------------------------------------------------------------------+
void DashboardManager::SetValidationMetrics(double qualityScore, string qualityRating,
                                           double averageQuality, double successRate, bool enabled)
{
    m_status.lastQualityScore = qualityScore;
    m_status.lastQualityRating = qualityRating;
    m_status.averageQualityScore = averageQuality;
    m_status.validationSuccessRate = successRate;
    m_status.advancedValidationEnabled = enabled;
}

//+------------------------------------------------------------------+
//| Set Last Trade                                                   |
//+------------------------------------------------------------------+
void DashboardManager::SetLastTrade(string action, datetime time)
{
    m_status.lastTradeAction = action;
    m_status.lastTradeTime = time;
}

//+------------------------------------------------------------------+
//| Increment Daily Trades                                           |
//+------------------------------------------------------------------+
void DashboardManager::IncrementDailyTrades()
{
    m_status.dailyTrades++;
}

//+------------------------------------------------------------------+
//| Update Daily P&L                                                 |
//+------------------------------------------------------------------+
void DashboardManager::UpdateDailyPL(double pl)
{
    m_status.dailyPL += pl;
}

#endif // __AI_DASHBOARD_MANAGER_MQH__
