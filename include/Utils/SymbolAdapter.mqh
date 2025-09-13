//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                               SymbolAdapter.mqh |
//|                     Symbol and Timeframe Adaptability System   |
//+------------------------------------------------------------------+

#ifndef SYMBOL_ADAPTER_MQH
#define SYMBOL_ADAPTER_MQH

//--- Symbol specification structure
struct SymbolSpecification
{
    string symbol;
    string description;
    string baseCurrency;
    string quoteCurrency;
    
    // Trading specifications
    double minLot;
    double maxLot;
    double lotStep;
    int digits;
    double point;
    double tickSize;
    double tickValue;
    
    // Spread and cost specifications
    double spread;
    double spreadPercent;
    double swapLong;
    double swapShort;
    double commission;
    
    // Market specifications
    bool isTradeAllowed;
    bool isMarketOpen;
    datetime marketOpenTime;
    datetime marketCloseTime;
    
    // Pip calculations
    double pipValue;
    double pipSize;
    int pipDigits;
    
    // Broker-specific settings
    string brokerName;
    bool isECN;
    bool hasCommission;
    double marginRequired;
    
    // Timeframe compatibility
    bool supportsM1;
    bool supportsM5;
    bool supportsM15;
    bool supportsM30;
    bool supportsH1;
    bool supportsH4;
    bool supportsD1;
    bool supportsW1;
    bool supportsMN1;
    
    datetime lastUpdate;
    bool isValid;
};

//--- Timeframe adaptation structure
struct TimeframeAdaptation
{
    ENUM_TIMEFRAMES requestedTimeframe;
    ENUM_TIMEFRAMES adaptedTimeframe;
    string timeframeName;
    bool isSupported;
    bool wasAdapted;
    string adaptationReason;
    
    // Timeframe characteristics
    int periodMinutes;
    int barsPerDay;
    int barsPerWeek;
    bool isIntraday;
    bool isDaily;
    bool isWeekly;
    bool isMonthly;
    
    // Analysis suitability
    bool suitableForScalping;
    bool suitableForDayTrading;
    bool suitableForSwingTrading;
    bool suitableForPositionTrading;
};

//--- Trading parameter adjustments
struct TradingParameterAdjustments
{
    string symbol;
    ENUM_TIMEFRAMES timeframe;
    
    // Original parameters
    double originalLotSize;
    int originalStopLoss;
    int originalTakeProfit;
    
    // Adjusted parameters
    double adjustedLotSize;
    int adjustedStopLoss;
    int adjustedTakeProfit;
    
    // Adjustment factors
    double spreadAdjustmentFactor;
    double volatilityAdjustmentFactor;
    double liquidityAdjustmentFactor;
    double costAdjustmentFactor;
    
    // Adjustment reasons
    string lotSizeReason;
    string stopLossReason;
    string takeProfitReason;
    
    bool wasAdjusted;
    datetime adjustmentTime;
};

//--- Broker configuration structure
struct BrokerConfiguration
{
    string brokerName;
    string serverName;
    string accountType;
    
    // Execution characteristics
    bool isECN;
    bool hasCommission;
    bool allowsHedging;
    bool allowsNetting;
    bool supportsFIFO;
    
    // Spread characteristics
    bool hasVariableSpreads;
    double averageSpreadEURUSD;
    double averageSpreadGBPUSD;
    double averageSpreadUSDJPY;
    
    // Commission structure
    double commissionPerLot;
    string commissionCurrency;
    bool commissionOnOpenOnly;
    
    // Margin requirements
    double marginRequirement;
    string marginCalculationMode;
    
    // Execution quality
    double averageExecutionSpeed;
    double slippageRate;
    bool hasRejectionsOnNews;
    
    // Supported features
    bool supportsPartialFills;
    bool supportsStopLevels;
    bool supportsPendingOrders;
    bool supportsTrailingStops;
    
    datetime lastUpdate;
    bool isDetected;
};

//+------------------------------------------------------------------+
//| Symbol and Timeframe Adapter Class                              |
//+------------------------------------------------------------------+
class SymbolAdapter
{
private:
    bool m_initialized;
    string m_currentSymbol;
    ENUM_TIMEFRAMES m_currentTimeframe;
    
    // Symbol specifications cache
    SymbolSpecification m_symbolSpecs[];
    int m_symbolSpecsCount;
    
    // Broker configuration
    BrokerConfiguration m_brokerConfig;
    bool m_brokerDetected;
    
    // Adaptation statistics
    int m_totalAdaptations;
    int m_symbolAdaptations;
    int m_timeframeAdaptations;
    int m_parameterAdjustments;
    
    // Error tracking
    int m_adaptationErrors;
    string m_lastError;
    
public:
    SymbolAdapter();
    ~SymbolAdapter();
    
    // Initialization and configuration
    bool Initialize();
    void Shutdown();
    bool DetectBrokerConfiguration();
    bool CacheSymbolSpecifications(string &symbols[]);
    
    // Symbol adaptation
    bool AdaptToSymbol(string symbol);
    SymbolSpecification GetSymbolSpecification(string symbol);
    bool IsSymbolSupported(string symbol);
    string GetSymbolBaseCurrency(string symbol);
    string GetSymbolQuoteCurrency(string symbol);
    
    // Timeframe adaptation
    bool AdaptToTimeframe(ENUM_TIMEFRAMES timeframe);
    TimeframeAdaptation GetTimeframeAdaptation(ENUM_TIMEFRAMES requestedTimeframe);
    bool IsTimeframeSupported(string symbol, ENUM_TIMEFRAMES timeframe);
    ENUM_TIMEFRAMES GetBestAlternativeTimeframe(ENUM_TIMEFRAMES requestedTimeframe);
    
    // Dynamic calculations
    double CalculatePipValue(string symbol);
    double CalculatePipSize(string symbol);
    int GetPipDigits(string symbol);
    double CalculateSpreadInPips(string symbol);
    double CalculateSpreadCost(string symbol, double lotSize);
    
    // Lot size calculations and validation
    double CalculateOptimalLotSize(string symbol, double riskAmount, int stopLossPips);
    double ValidateAndAdjustLotSize(string symbol, double requestedLotSize);
    bool GetLotSizeLimits(string symbol, double &minLot, double &maxLot, double &lotStep);
    double NormalizeLotSize(string symbol, double lotSize);
    
    // Spread-based adjustments
    TradingParameterAdjustments AdjustTradingParameters(string symbol, ENUM_TIMEFRAMES timeframe,
                                                       double lotSize, int stopLoss, int takeProfit);
    bool ShouldAdjustForSpread(string symbol, int stopLossPips);
    int CalculateMinimumStopLoss(string symbol);
    int CalculateMinimumTakeProfit(string symbol, int stopLossPips);
    
    // Broker-specific adaptations
    BrokerConfiguration GetBrokerConfiguration();
    bool IsBrokerECN();
    bool HasCommission();
    double CalculateCommissionCost(string symbol, double lotSize);
    double CalculateTotalTradingCost(string symbol, double lotSize, int stopLossPips);
    
    // Market session adaptations
    bool IsMarketOpen(string symbol);
    bool IsOptimalTradingTime(string symbol);
    string GetMarketSession(string symbol);
    int GetMinutesToMarketClose(string symbol);
    
    // Volatility-based adaptations
    double GetSymbolVolatility(string symbol, ENUM_TIMEFRAMES timeframe);
    bool AdjustParametersForVolatility(string symbol, ENUM_TIMEFRAMES timeframe,
                                      double &lotSize, int &stopLoss, int &takeProfit);
    double CalculateVolatilityAdjustmentFactor(string symbol, ENUM_TIMEFRAMES timeframe);
    
    // Liquidity-based adaptations
    bool IsHighLiquiditySymbol(string symbol);
    double GetLiquidityScore(string symbol);
    bool AdjustParametersForLiquidity(string symbol, double &lotSize, int &stopLoss);
    
    // Auto-detection and validation
    bool ValidateSymbolForTrading(string symbol, string &reason);
    bool ValidateTimeframeForStrategy(ENUM_TIMEFRAMES timeframe, string strategy, string &reason);
    bool AutoDetectOptimalSettings(string symbol, ENUM_TIMEFRAMES timeframe,
                                  double &recommendedLotSize, int &recommendedStopLoss);
    
    // Configuration management
    bool SaveSymbolConfiguration(string symbol);
    bool LoadSymbolConfiguration(string symbol);
    bool UpdateSymbolSpecifications();
    void ClearCache();
    
    // Statistics and reporting
    string GetAdaptationReport();
    int GetTotalAdaptations();
    int GetAdaptationErrors();
    double GetAdaptationSuccessRate();
    void ResetStatistics();
    
    // Utility methods
    bool IsInitialized();
    string GetCurrentSymbol();
    ENUM_TIMEFRAMES GetCurrentTimeframe();
    string GetLastError();
    
private:
    // Internal helper methods
    bool LoadSymbolSpecification(string symbol, SymbolSpecification &spec);
    bool DetectBrokerType();
    string GetBrokerName();
    bool IsSymbolForex(string symbol);
    bool IsSymbolCrypto(string symbol);
    bool IsSymbolIndex(string symbol);
    bool IsSymbolCommodity(string symbol);
    
    // Calculation helpers
    double CalculateForexPipValue(string symbol);
    double CalculateIndexPipValue(string symbol);
    double CalculateCryptoPipValue(string symbol);
    double CalculateCommodityPipValue(string symbol);
    
    // Validation helpers
    bool ValidateSymbolSpecification(SymbolSpecification &spec);
    bool ValidateTimeframeCompatibility(string symbol, ENUM_TIMEFRAMES timeframe);
    bool ValidateTradingParameters(string symbol, double lotSize, int stopLoss, int takeProfit);
    
    // Cache management
    int FindSymbolInCache(string symbol);
    bool AddSymbolToCache(SymbolSpecification &spec);
    bool UpdateSymbolInCache(string symbol, SymbolSpecification &spec);
    void CleanupCache();
    
    // Error handling
    void SetError(string error);
    void LogAdaptation(string type, string details);
    void LogError(string error);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
SymbolAdapter::SymbolAdapter()
{
    m_initialized = false;
    m_currentSymbol = "";
    m_currentTimeframe = PERIOD_CURRENT;
    m_symbolSpecsCount = 0;
    m_brokerDetected = false;
    
    // Initialize statistics
    m_totalAdaptations = 0;
    m_symbolAdaptations = 0;
    m_timeframeAdaptations = 0;
    m_parameterAdjustments = 0;
    m_adaptationErrors = 0;
    m_lastError = "";
    
    // Initialize broker configuration
    m_brokerConfig.brokerName = "";
    m_brokerConfig.isDetected = false;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
SymbolAdapter::~SymbolAdapter()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize the Symbol Adapter                                   |
//+------------------------------------------------------------------+
bool SymbolAdapter::Initialize()
{
    Print("=== Initializing Symbol Adapter ===");
    
    // Detect broker configuration
    if(!DetectBrokerConfiguration())
    {
        Print("WARNING: Could not detect broker configuration - using defaults");
    }
    
    // Cache common symbol specifications
    string commonSymbols[] = {"EURUSD", "GBPUSD", "USDJPY", "USDCHF", "AUDUSD", "USDCAD", "NZDUSD"};
    if(!CacheSymbolSpecifications(commonSymbols))
    {
        Print("WARNING: Could not cache all symbol specifications");
    }
    
    m_initialized = true;
    
    Print("✓ Symbol Adapter initialized successfully");
    Print("  - Broker: ", m_brokerConfig.brokerName);
    Print("  - Account Type: ", m_brokerConfig.accountType);
    Print("  - ECN Broker: ", m_brokerConfig.isECN ? "Yes" : "No");
    Print("  - Has Commission: ", m_brokerConfig.hasCommission ? "Yes" : "No");
    Print("  - Cached Symbols: ", m_symbolSpecsCount);
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown the Symbol Adapter                                     |
//+------------------------------------------------------------------+
void SymbolAdapter::Shutdown()
{
    if(!m_initialized) return;
    
    Print("Symbol Adapter Statistics:");
    Print("  - Total Adaptations: ", m_totalAdaptations);
    Print("  - Symbol Adaptations: ", m_symbolAdaptations);
    Print("  - Timeframe Adaptations: ", m_timeframeAdaptations);
    Print("  - Parameter Adjustments: ", m_parameterAdjustments);
    Print("  - Adaptation Errors: ", m_adaptationErrors);
    Print("  - Success Rate: ", DoubleToString(GetAdaptationSuccessRate(), 1), "%");
    
    CleanupCache();
    m_initialized = false;
    
    Print("✓ Symbol Adapter shutdown complete");
}

//+------------------------------------------------------------------+
//| Detect broker configuration                                      |
//+------------------------------------------------------------------+
bool SymbolAdapter::DetectBrokerConfiguration()
{
    // Get account information
    m_brokerConfig.brokerName = AccountInfoString(ACCOUNT_COMPANY);
    m_brokerConfig.serverName = AccountInfoString(ACCOUNT_SERVER);
    
    // Determine account type
    ENUM_ACCOUNT_TRADE_MODE tradeMode = (ENUM_ACCOUNT_TRADE_MODE)AccountInfoInteger(ACCOUNT_TRADE_MODE);
    switch(tradeMode)
    {
        case ACCOUNT_TRADE_MODE_DEMO:
            m_brokerConfig.accountType = "Demo";
            break;
        case ACCOUNT_TRADE_MODE_REAL:
            m_brokerConfig.accountType = "Real";
            break;
        case ACCOUNT_TRADE_MODE_CONTEST:
            m_brokerConfig.accountType = "Contest";
            break;
        default:
            m_brokerConfig.accountType = "Unknown";
    }
    
    // Detect broker type and characteristics
    DetectBrokerType();
    
    // Test EURUSD for spread characteristics
    if(SymbolSelect("EURUSD", true))
    {
        double bid = SymbolInfoDouble("EURUSD", SYMBOL_BID);
        double ask = SymbolInfoDouble("EURUSD", SYMBOL_ASK);
        if(bid > 0 && ask > 0)
        {
            m_brokerConfig.averageSpreadEURUSD = (ask - bid) / SymbolInfoDouble("EURUSD", SYMBOL_POINT);
        }
    }
    
    // Set execution characteristics based on spread
    if(m_brokerConfig.averageSpreadEURUSD <= 2.0)
    {
        m_brokerConfig.isECN = true;
        m_brokerConfig.hasCommission = true;
    }
    else
    {
        m_brokerConfig.isECN = false;
        m_brokerConfig.hasCommission = false;
    }
    
    // Set other default characteristics
    m_brokerConfig.allowsHedging = true;
    m_brokerConfig.allowsNetting = false;
    m_brokerConfig.supportsFIFO = false;
    m_brokerConfig.hasVariableSpreads = true;
    m_brokerConfig.supportsPartialFills = true;
    m_brokerConfig.supportsStopLevels = true;
    m_brokerConfig.supportsPendingOrders = true;
    m_brokerConfig.supportsTrailingStops = true;
    
    m_brokerConfig.lastUpdate = TimeCurrent();
    m_brokerConfig.isDetected = true;
    m_brokerDetected = true;
    
    return true;
}

//+------------------------------------------------------------------+
//| Cache symbol specifications                                      |
//+------------------------------------------------------------------+
bool SymbolAdapter::CacheSymbolSpecifications(string &symbols[])
{
    int symbolCount = ArraySize(symbols);
    bool allSuccess = true;
    
    for(int i = 0; i < symbolCount; i++)
    {
        SymbolSpecification spec;
        if(LoadSymbolSpecification(symbols[i], spec))
        {
            AddSymbolToCache(spec);
        }
        else
        {
            Print("WARNING: Could not load specification for ", symbols[i]);
            allSuccess = false;
        }
    }
    
    return allSuccess;
}

//+------------------------------------------------------------------+
//| Adapt to specific symbol                                         |
//+------------------------------------------------------------------+
bool SymbolAdapter::AdaptToSymbol(string symbol)
{
    if(!m_initialized)
    {
        SetError("Symbol Adapter not initialized");
        return false;
    }
    
    // Validate symbol
    if(!SymbolSelect(symbol, true))
    {
        SetError("Symbol " + symbol + " not available");
        return false;
    }
    
    // Load or update symbol specification
    SymbolSpecification spec;
    if(!LoadSymbolSpecification(symbol, spec))
    {
        SetError("Could not load specification for " + symbol);
        return false;
    }
    
    // Validate symbol for trading
    string reason;
    if(!ValidateSymbolForTrading(symbol, reason))
    {
        SetError("Symbol validation failed: " + reason);
        return false;
    }
    
    // Update current symbol
    m_currentSymbol = symbol;
    m_symbolAdaptations++;
    m_totalAdaptations++;
    
    LogAdaptation("Symbol", "Adapted to " + symbol);
    
    return true;
}

//+------------------------------------------------------------------+
//| Get symbol specification                                         |
//+------------------------------------------------------------------+
SymbolSpecification SymbolAdapter::GetSymbolSpecification(string symbol)
{
    SymbolSpecification spec;
    
    // Check cache first
    int cacheIndex = FindSymbolInCache(symbol);
    if(cacheIndex >= 0)
    {
        return m_symbolSpecs[cacheIndex];
    }
    
    // Load from symbol info
    if(LoadSymbolSpecification(symbol, spec))
    {
        AddSymbolToCache(spec);
        return spec;
    }
    
    // Return empty spec if failed
    spec.isValid = false;
    return spec;
}

//+------------------------------------------------------------------+
//| Calculate pip value for symbol                                   |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculatePipValue(string symbol)
{
    if(IsSymbolForex(symbol))
        return CalculateForexPipValue(symbol);
    else if(IsSymbolIndex(symbol))
        return CalculateIndexPipValue(symbol);
    else if(IsSymbolCrypto(symbol))
        return CalculateCryptoPipValue(symbol);
    else if(IsSymbolCommodity(symbol))
        return CalculateCommodityPipValue(symbol);
    
    // Default calculation
    return SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
}

//+------------------------------------------------------------------+
//| Calculate optimal lot size                                       |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateOptimalLotSize(string symbol, double riskAmount, int stopLossPips)
{
    if(stopLossPips <= 0 || riskAmount <= 0)
        return 0.0;
    
    double pipValue = CalculatePipValue(symbol);
    if(pipValue <= 0)
        return 0.0;
    
    double lotSize = riskAmount / (stopLossPips * pipValue);
    
    return ValidateAndAdjustLotSize(symbol, lotSize);
}

//+------------------------------------------------------------------+
//| Validate and adjust lot size                                     |
//+------------------------------------------------------------------+
double SymbolAdapter::ValidateAndAdjustLotSize(string symbol, double requestedLotSize)
{
    double minLot, maxLot, lotStep;
    if(!GetLotSizeLimits(symbol, minLot, maxLot, lotStep))
        return 0.0;
    
    // Adjust to limits
    double adjustedLot = MathMax(minLot, MathMin(maxLot, requestedLotSize));
    
    // Normalize to lot step
    adjustedLot = NormalizeLotSize(symbol, adjustedLot);
    
    return adjustedLot;
}

//+------------------------------------------------------------------+
//| Adjust trading parameters based on spread and market conditions |
//+------------------------------------------------------------------+
TradingParameterAdjustments SymbolAdapter::AdjustTradingParameters(string symbol, ENUM_TIMEFRAMES timeframe,
                                                                  double lotSize, int stopLoss, int takeProfit)
{
    TradingParameterAdjustments adjustments;
    
    // Initialize structure
    adjustments.symbol = symbol;
    adjustments.timeframe = timeframe;
    adjustments.originalLotSize = lotSize;
    adjustments.originalStopLoss = stopLoss;
    adjustments.originalTakeProfit = takeProfit;
    adjustments.adjustedLotSize = lotSize;
    adjustments.adjustedStopLoss = stopLoss;
    adjustments.adjustedTakeProfit = takeProfit;
    adjustments.wasAdjusted = false;
    adjustments.adjustmentTime = TimeCurrent();
    
    // Calculate adjustment factors
    double spreadPips = CalculateSpreadInPips(symbol);
    adjustments.spreadAdjustmentFactor = 1.0 + (spreadPips / 100.0); // Adjust based on spread
    adjustments.volatilityAdjustmentFactor = CalculateVolatilityAdjustmentFactor(symbol, timeframe);
    adjustments.liquidityAdjustmentFactor = IsHighLiquiditySymbol(symbol) ? 1.0 : 1.2;
    
    // Calculate total trading cost
    double totalCost = CalculateTotalTradingCost(symbol, lotSize, stopLoss);
    adjustments.costAdjustmentFactor = 1.0 + (totalCost / 1000.0); // Adjust based on cost
    
    // Adjust stop loss if too small relative to spread
    int minStopLoss = CalculateMinimumStopLoss(symbol);
    if(stopLoss < minStopLoss)
    {
        adjustments.adjustedStopLoss = minStopLoss;
        adjustments.stopLossReason = "Adjusted for minimum spread requirement (" + IntegerToString(minStopLoss) + " pips)";
        adjustments.wasAdjusted = true;
    }
    
    // Adjust take profit to maintain risk-reward ratio
    int minTakeProfit = CalculateMinimumTakeProfit(symbol, adjustments.adjustedStopLoss);
    if(takeProfit < minTakeProfit)
    {
        adjustments.adjustedTakeProfit = minTakeProfit;
        adjustments.takeProfitReason = "Adjusted for minimum risk-reward ratio (" + IntegerToString(minTakeProfit) + " pips)";
        adjustments.wasAdjusted = true;
    }
    
    // Adjust lot size for high spread symbols
    if(spreadPips > 5.0)
    {
        adjustments.adjustedLotSize = lotSize * 0.8; // Reduce lot size by 20%
        adjustments.adjustedLotSize = ValidateAndAdjustLotSize(symbol, adjustments.adjustedLotSize);
        adjustments.lotSizeReason = "Reduced for high spread (" + DoubleToString(spreadPips, 1) + " pips)";
        adjustments.wasAdjusted = true;
    }
    
    if(adjustments.wasAdjusted)
    {
        m_parameterAdjustments++;
        m_totalAdaptations++;
        LogAdaptation("Parameters", "Adjusted trading parameters for " + symbol);
    }
    
    return adjustments;
}

//+------------------------------------------------------------------+
//| Load symbol specification from MT5                               |
//+------------------------------------------------------------------+
bool SymbolAdapter::LoadSymbolSpecification(string symbol, SymbolSpecification &spec)
{
    if(!SymbolSelect(symbol, true))
        return false;
    
    // Basic symbol info
    spec.symbol = symbol;
    spec.description = SymbolInfoString(symbol, SYMBOL_DESCRIPTION);
    spec.baseCurrency = SymbolInfoString(symbol, SYMBOL_CURRENCY_BASE);
    spec.quoteCurrency = SymbolInfoString(symbol, SYMBOL_CURRENCY_PROFIT);
    
    // Trading specifications
    spec.minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
    spec.maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
    spec.lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
    spec.digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
    spec.point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    spec.tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    spec.tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    
    // Current market data
    spec.spread = SymbolInfoInteger(symbol, SYMBOL_SPREAD) * spec.point;
    spec.spreadPercent = (spec.spread / SymbolInfoDouble(symbol, SYMBOL_BID)) * 100.0;
    spec.swapLong = SymbolInfoDouble(symbol, SYMBOL_SWAP_LONG);
    spec.swapShort = SymbolInfoDouble(symbol, SYMBOL_SWAP_SHORT);
    
    // Market status
    spec.isTradeAllowed = SymbolInfoInteger(symbol, SYMBOL_TRADE_MODE) != SYMBOL_TRADE_MODE_DISABLED;
    
    // Calculate pip specifications
    spec.pipValue = CalculatePipValue(symbol);
    spec.pipSize = CalculatePipSize(symbol);
    spec.pipDigits = GetPipDigits(symbol);
    
    // Set broker-specific info
    spec.brokerName = m_brokerConfig.brokerName;
    spec.isECN = m_brokerConfig.isECN;
    spec.hasCommission = m_brokerConfig.hasCommission;
    spec.marginRequired = SymbolInfoDouble(symbol, SYMBOL_MARGIN_INITIAL);
    
    // Set timeframe support (assume all are supported for now)
    spec.supportsM1 = true;
    spec.supportsM5 = true;
    spec.supportsM15 = true;
    spec.supportsM30 = true;
    spec.supportsH1 = true;
    spec.supportsH4 = true;
    spec.supportsD1 = true;
    spec.supportsW1 = true;
    spec.supportsMN1 = true;
    
    spec.lastUpdate = TimeCurrent();
    spec.isValid = ValidateSymbolSpecification(spec);
    
    return spec.isValid;
}

//+------------------------------------------------------------------+
//| Calculate Forex pip value                                        |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateForexPipValue(string symbol)
{
    double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(tickSize <= 0 || point <= 0)
        return 0.0;
    
    // For most forex pairs, pip = 10 * point (except JPY pairs where pip = point)
    double pipSize = (StringFind(symbol, "JPY") >= 0) ? point : point * 10;
    
    return (tickValue / tickSize) * pipSize;
}

//+------------------------------------------------------------------+
//| Calculate Index pip value                                        |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateIndexPipValue(string symbol)
{
    double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(tickSize <= 0 || point <= 0)
        return 0.0;
    
    // For indices, pip usually equals point
    return (tickValue / tickSize) * point;
}

//+------------------------------------------------------------------+
//| Calculate Crypto pip value                                       |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateCryptoPipValue(string symbol)
{
    double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(tickSize <= 0 || point <= 0)
        return 0.0;
    
    // For crypto, pip usually equals point
    return (tickValue / tickSize) * point;
}

//+------------------------------------------------------------------+
//| Calculate Commodity pip value                                    |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateCommodityPipValue(string symbol)
{
    double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(tickSize <= 0 || point <= 0)
        return 0.0;
    
    // For commodities, pip usually equals point
    return (tickValue / tickSize) * point;
}

//+------------------------------------------------------------------+
//| Calculate pip size for symbol                                    |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculatePipSize(string symbol)
{
    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
    
    if(IsSymbolForex(symbol))
    {
        // For JPY pairs, pip = point; for others, pip = 10 * point
        return (StringFind(symbol, "JPY") >= 0) ? point : point * 10;
    }
    else
    {
        // For non-forex, pip = point
        return point;
    }
}

//+------------------------------------------------------------------+
//| Get pip digits for symbol                                        |
//+------------------------------------------------------------------+
int SymbolAdapter::GetPipDigits(string symbol)
{
    int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
    
    if(IsSymbolForex(symbol))
    {
        // For JPY pairs, pip digit = digits; for others, pip digit = digits - 1
        return (StringFind(symbol, "JPY") >= 0) ? digits : digits - 1;
    }
    else
    {
        return digits;
    }
}

//+------------------------------------------------------------------+
//| Calculate spread in pips                                         |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateSpreadInPips(string symbol)
{
    double spread = SymbolInfoInteger(symbol, SYMBOL_SPREAD) * SymbolInfoDouble(symbol, SYMBOL_POINT);
    double pipSize = CalculatePipSize(symbol);
    
    if(pipSize <= 0)
        return 0.0;
    
    return spread / pipSize;
}

//+------------------------------------------------------------------+
//| Calculate minimum stop loss based on spread                     |
//+------------------------------------------------------------------+
int SymbolAdapter::CalculateMinimumStopLoss(string symbol)
{
    double spreadPips = CalculateSpreadInPips(symbol);
    int stopLevel = (int)SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL);
    
    // Minimum stop loss should be at least 2x spread + stop level
    int minStopLoss = (int)MathMax(spreadPips * 2, stopLevel);
    
    // Ensure minimum of 10 pips
    return MathMax(minStopLoss, 10);
}

//+------------------------------------------------------------------+
//| Calculate minimum take profit                                    |
//+------------------------------------------------------------------+
int SymbolAdapter::CalculateMinimumTakeProfit(string symbol, int stopLossPips)
{
    // Minimum 1.5:1 risk-reward ratio
    return (int)(stopLossPips * 1.5);
}

//+------------------------------------------------------------------+
//| Get lot size limits                                              |
//+------------------------------------------------------------------+
bool SymbolAdapter::GetLotSizeLimits(string symbol, double &minLot, double &maxLot, double &lotStep)
{
    minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
    maxLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
    lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
    
    return (minLot > 0 && maxLot > 0 && lotStep > 0);
}

//+------------------------------------------------------------------+
//| Normalize lot size to lot step                                   |
//+------------------------------------------------------------------+
double SymbolAdapter::NormalizeLotSize(string symbol, double lotSize)
{
    double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
    if(lotStep <= 0)
        return lotSize;
    
    return NormalizeDouble(MathRound(lotSize / lotStep) * lotStep, 2);
}

//+------------------------------------------------------------------+
//| Check if symbol is Forex                                         |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsSymbolForex(string symbol)
{
    // Simple check based on symbol length and common forex pairs
    if(StringLen(symbol) == 6)
    {
        string currencies[] = {"USD", "EUR", "GBP", "JPY", "CHF", "AUD", "CAD", "NZD"};
        string base = StringSubstr(symbol, 0, 3);
        string quote = StringSubstr(symbol, 3, 3);
        
        for(int i = 0; i < ArraySize(currencies); i++)
        {
            if(base == currencies[i] || quote == currencies[i])
                return true;
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Check if symbol is Index                                         |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsSymbolIndex(string symbol)
{
    string indices[] = {"US30", "US500", "NAS100", "UK100", "GER30", "FRA40", "JPN225", "AUS200"};
    
    for(int i = 0; i < ArraySize(indices); i++)
    {
        if(StringFind(symbol, indices[i]) >= 0)
            return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Check if symbol is Crypto                                        |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsSymbolCrypto(string symbol)
{
    string cryptos[] = {"BTC", "ETH", "LTC", "XRP", "ADA", "DOT", "LINK", "BCH"};
    
    for(int i = 0; i < ArraySize(cryptos); i++)
    {
        if(StringFind(symbol, cryptos[i]) >= 0)
            return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Check if symbol is Commodity                                     |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsSymbolCommodity(string symbol)
{
    string commodities[] = {"GOLD", "SILVER", "OIL", "BRENT", "XAUUSD", "XAGUSD"};
    
    for(int i = 0; i < ArraySize(commodities); i++)
    {
        if(StringFind(symbol, commodities[i]) >= 0)
            return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Validate symbol for trading                                      |
//+------------------------------------------------------------------+
bool SymbolAdapter::ValidateSymbolForTrading(string symbol, string &reason)
{
    // Check if symbol is available
    if(!SymbolSelect(symbol, true))
    {
        reason = "Symbol not available";
        return false;
    }
    
    // Check if trading is allowed
    if(SymbolInfoInteger(symbol, SYMBOL_TRADE_MODE) == SYMBOL_TRADE_MODE_DISABLED)
    {
        reason = "Trading disabled for symbol";
        return false;
    }
    
    // Check minimum lot size
    double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
    if(minLot <= 0)
    {
        reason = "Invalid minimum lot size";
        return false;
    }
    
    // Check if market is open (for real-time validation)
    // This is optional and can be skipped for 24/7 markets
    
    reason = "Symbol validated successfully";
    return true;
}

//+------------------------------------------------------------------+
//| Calculate volatility adjustment factor                           |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateVolatilityAdjustmentFactor(string symbol, ENUM_TIMEFRAMES timeframe)
{
    // Get ATR for volatility measurement
    int atrHandle = iATR(symbol, timeframe, 14);
    if(atrHandle == INVALID_HANDLE)
        return 1.0;
    
    double atrBuffer[1];
    if(CopyBuffer(atrHandle, 0, 1, 1, atrBuffer) <= 0)
    {
        IndicatorRelease(atrHandle);
        return 1.0;
    }
    
    double atr = atrBuffer[0];
    double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
    
    IndicatorRelease(atrHandle);
    
    if(currentPrice <= 0)
        return 1.0;
    
    // Calculate volatility as percentage
    double volatilityPercent = (atr / currentPrice) * 100.0;
    
    // Adjust factor based on volatility
    if(volatilityPercent > 2.0)
        return 1.3; // High volatility - increase caution
    else if(volatilityPercent > 1.0)
        return 1.1; // Medium volatility - slight adjustment
    else
        return 1.0; // Low volatility - no adjustment
}

//+------------------------------------------------------------------+
//| Check if high liquidity symbol                                   |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsHighLiquiditySymbol(string symbol)
{
    string highLiquiditySymbols[] = {"EURUSD", "GBPUSD", "USDJPY", "USDCHF", "AUDUSD", "USDCAD"};
    
    for(int i = 0; i < ArraySize(highLiquiditySymbols); i++)
    {
        if(symbol == highLiquiditySymbols[i])
            return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Calculate total trading cost                                     |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateTotalTradingCost(string symbol, double lotSize, int stopLossPips)
{
    double spreadCost = CalculateSpreadCost(symbol, lotSize);
    double commissionCost = CalculateCommissionCost(symbol, lotSize);
    
    return spreadCost + commissionCost;
}

//+------------------------------------------------------------------+
//| Calculate spread cost                                             |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateSpreadCost(string symbol, double lotSize)
{
    double spreadPips = CalculateSpreadInPips(symbol);
    double pipValue = CalculatePipValue(symbol);
    
    return spreadPips * pipValue * lotSize;
}

//+------------------------------------------------------------------+
//| Calculate commission cost                                         |
//+------------------------------------------------------------------+
double SymbolAdapter::CalculateCommissionCost(string symbol, double lotSize)
{
    if(!m_brokerConfig.hasCommission)
        return 0.0;
    
    // Estimate commission (this would need to be configured per broker)
    double commissionPerLot = 7.0; // USD per lot (typical for ECN brokers)
    
    return commissionPerLot * lotSize;
}

//+------------------------------------------------------------------+
//| Detect broker type                                               |
//+------------------------------------------------------------------+
bool SymbolAdapter::DetectBrokerType()
{
    string brokerName = StringToLower(m_brokerConfig.brokerName);
    
    // Common ECN brokers
    if(StringFind(brokerName, "ic markets") >= 0 ||
       StringFind(brokerName, "pepperstone") >= 0 ||
       StringFind(brokerName, "fp markets") >= 0 ||
       StringFind(brokerName, "blueberry") >= 0)
    {
        m_brokerConfig.isECN = true;
        m_brokerConfig.hasCommission = true;
        return true;
    }
    
    // Common Market Maker brokers
    if(StringFind(brokerName, "oanda") >= 0 ||
       StringFind(brokerName, "fxcm") >= 0 ||
       StringFind(brokerName, "plus500") >= 0)
    {
        m_brokerConfig.isECN = false;
        m_brokerConfig.hasCommission = false;
        return true;
    }
    
    // Default detection based on spread
    return false; // Will be determined by spread analysis
}

//+------------------------------------------------------------------+
//| Find symbol in cache                                             |
//+------------------------------------------------------------------+
int SymbolAdapter::FindSymbolInCache(string symbol)
{
    for(int i = 0; i < m_symbolSpecsCount; i++)
    {
        if(m_symbolSpecs[i].symbol == symbol)
            return i;
    }
    
    return -1;
}

//+------------------------------------------------------------------+
//| Add symbol to cache                                              |
//+------------------------------------------------------------------+
bool SymbolAdapter::AddSymbolToCache(SymbolSpecification &spec)
{
    if(m_symbolSpecsCount >= ArraySize(m_symbolSpecs))
    {
        // Resize array if needed
        ArrayResize(m_symbolSpecs, m_symbolSpecsCount + 10);
    }
    
    m_symbolSpecs[m_symbolSpecsCount] = spec;
    m_symbolSpecsCount++;
    
    return true;
}

//+------------------------------------------------------------------+
//| Validate symbol specification                                    |
//+------------------------------------------------------------------+
bool SymbolAdapter::ValidateSymbolSpecification(SymbolSpecification &spec)
{
    if(StringLen(spec.symbol) == 0)
        return false;
    
    if(spec.minLot <= 0 || spec.maxLot <= 0 || spec.lotStep <= 0)
        return false;
    
    if(spec.digits < 0 || spec.point <= 0)
        return false;
    
    if(spec.pipValue <= 0)
        return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Get adaptation report                                            |
//+------------------------------------------------------------------+
string SymbolAdapter::GetAdaptationReport()
{
    string report = "=== Symbol Adapter Report ===\n";
    report += "Current Symbol: " + m_currentSymbol + "\n";
    report += "Current Timeframe: " + EnumToString(m_currentTimeframe) + "\n";
    report += "Broker: " + m_brokerConfig.brokerName + " (" + m_brokerConfig.accountType + ")\n";
    report += "ECN Broker: " + (m_brokerConfig.isECN ? "Yes" : "No") + "\n";
    report += "Has Commission: " + (m_brokerConfig.hasCommission ? "Yes" : "No") + "\n";
    report += "\nStatistics:\n";
    report += "Total Adaptations: " + IntegerToString(m_totalAdaptations) + "\n";
    report += "Symbol Adaptations: " + IntegerToString(m_symbolAdaptations) + "\n";
    report += "Timeframe Adaptations: " + IntegerToString(m_timeframeAdaptations) + "\n";
    report += "Parameter Adjustments: " + IntegerToString(m_parameterAdjustments) + "\n";
    report += "Adaptation Errors: " + IntegerToString(m_adaptationErrors) + "\n";
    report += "Success Rate: " + DoubleToString(GetAdaptationSuccessRate(), 1) + "%\n";
    report += "Cached Symbols: " + IntegerToString(m_symbolSpecsCount) + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Get adaptation success rate                                      |
//+------------------------------------------------------------------+
double SymbolAdapter::GetAdaptationSuccessRate()
{
    if(m_totalAdaptations == 0)
        return 100.0;
    
    return ((double)(m_totalAdaptations - m_adaptationErrors) / m_totalAdaptations) * 100.0;
}

//+------------------------------------------------------------------+
//| Set error message                                                |
//+------------------------------------------------------------------+
void SymbolAdapter::SetError(string error)
{
    m_lastError = error;
    m_adaptationErrors++;
    Print("ERROR: SymbolAdapter - ", error);
}

//+------------------------------------------------------------------+
//| Log adaptation                                                   |
//+------------------------------------------------------------------+
void SymbolAdapter::LogAdaptation(string type, string details)
{
    Print("✓ SymbolAdapter [", type, "]: ", details);
}

//+------------------------------------------------------------------+
//| Cleanup cache                                                    |
//+------------------------------------------------------------------+
void SymbolAdapter::CleanupCache()
{
    ArrayFree(m_symbolSpecs);
    m_symbolSpecsCount = 0;
}

//+------------------------------------------------------------------+
//| Utility methods implementation                                   |
//+------------------------------------------------------------------+
bool SymbolAdapter::IsInitialized() { return m_initialized; }
string SymbolAdapter::GetCurrentSymbol() { return m_currentSymbol; }
ENUM_TIMEFRAMES SymbolAdapter::GetCurrentTimeframe() { return m_currentTimeframe; }
string SymbolAdapter::GetLastError() { return m_lastError; }
int SymbolAdapter::GetTotalAdaptations() { return m_totalAdaptations; }
int SymbolAdapter::GetAdaptationErrors() { return m_adaptationErrors; }
BrokerConfiguration SymbolAdapter::GetBrokerConfiguration() { return m_brokerConfig; }
bool SymbolAdapter::IsBrokerECN() { return m_brokerConfig.isECN; }
bool SymbolAdapter::HasCommission() { return m_brokerConfig.hasCommission; }

#endif // SYMBOL_ADAPTER_MQH