//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                         MultiStrategyManager.mqh |
//|                      Unified Multi-Strategy Trading System v1.0 |
//|           Manages Statistical Arbitrage, Mean Reversion,         |
//|              Momentum, and Trend Following Strategies            |
//+------------------------------------------------------------------+
#ifndef __MULTI_STRATEGY_MANAGER_MQH__
#define __MULTI_STRATEGY_MANAGER_MQH__

#property strict

#include "MarketRegimeDetector.mqh"
#include "Risk.mqh"
#include "TradeManager.mqh"
#include "CorrelationEngine.mqh"
#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>

// Debug logging macro
#define DEBUG_PRINT(condition, message) if(condition) Print(message)

//+------------------------------------------------------------------+
//| Strategy Identification                                          |
//+------------------------------------------------------------------+
enum ENUM_STRATEGY_TYPE
{
    STRATEGY_STATISTICAL_ARBITRAGE = 1,
    STRATEGY_MEAN_REVERSION = 2,
    STRATEGY_MOMENTUM = 3,
    STRATEGY_TREND_FOLLOWING = 4
};

//+------------------------------------------------------------------+
//| Strategy State Structure                                         |
//+------------------------------------------------------------------+
struct StrategyState
{
    ENUM_STRATEGY_TYPE type;
    bool isActive;
    bool isEnabled;
    double currentAllocation;       // 0-1 weight
    double riskBudget;             // Risk allocated to this strategy
    double currentExposure;        // Current position exposure
    double dailyPnL;               // Today's P&L
    double totalPnL;               // Cumulative P&L
    int activePositions;           // Number of active positions
    datetime lastSignalTime;       // Last signal generation time
    double signalStrength;         // Current signal strength (0-1)
    double performanceScore;       // Recent performance score
    
    void Reset()
    {
        isActive = false;
        isEnabled = true;
        currentAllocation = 0.25;
        riskBudget = 0.0;
        currentExposure = 0.0;
        dailyPnL = 0.0;
        totalPnL = 0.0;
        activePositions = 0;
        lastSignalTime = 0;
        signalStrength = 0.0;
        performanceScore = 0.5;
    }
};

//+------------------------------------------------------------------+
//| Trade Signal Structure                                           |
//+------------------------------------------------------------------+
struct MultiStrategySignal
{
    ENUM_STRATEGY_TYPE strategy;
    string symbol;
    int direction;                 // 1=BUY, -1=SELL, 0=CLOSE
    double confidence;             // Signal confidence (0-1)
    double suggestedRisk;          // Suggested risk for this trade
    double entryPrice;             // Suggested entry price
    double stopLoss;               // Suggested stop loss
    double takeProfit;             // Suggested take profit
    string comment;                // Strategy-specific comment
    datetime timestamp;
    int magicNumber;               // Strategy-specific magic number
    
    void Reset()
    {
        strategy = STRATEGY_STATISTICAL_ARBITRAGE;
        symbol = "";
        direction = 0;
        confidence = 0.0;
        suggestedRisk = 0.0;
        entryPrice = 0.0;
        stopLoss = 0.0;
        takeProfit = 0.0;
        comment = "";
        timestamp = 0;
        magicNumber = 0;
    }
};

//+------------------------------------------------------------------+
//| Multi-Strategy Manager Class                                     |
//+------------------------------------------------------------------+
class CMultiStrategyManager
{
private:
    // Core components
    CMarketRegimeDetector* m_regimeDetector;
    CRiskManager* m_riskManager;
    CTradeManager* m_tradeManagers[4]; // One per strategy
    
    // Strategy management
    StrategyState m_strategies[4];
    StrategyAllocation m_currentAllocation;
    
    // Configuration
    string m_symbols[];
    ENUM_TIMEFRAMES m_timeframes[];
    double m_totalRiskPercent;
    int m_baseMagicNumber;
    int m_maxPositionsPerStrategy;
    bool m_enableLogging;
    
    // Performance tracking
    double m_totalEquity;
    double m_dailyPnL;
    double m_maxDrawdown;
    double m_totalReturn;
    datetime m_lastUpdateTime;
    
    // Signal generation methods
    MultiStrategySignal GenerateStatisticalArbitrageSignal();
    MultiStrategySignal GenerateMeanReversionSignal();
    MultiStrategySignal GenerateMomentumSignal();
    MultiStrategySignal GenerateTrendFollowingSignal();
    
    // Strategy-specific logic
    bool IsStatisticalArbitrageConditionsMet();
    bool IsMeanReversionConditionsMet();
    bool IsMomentumConditionsMet();
    bool IsTrendFollowingConditionsMet();
    
    // Risk and position management
    bool ValidateSignal(MultiStrategySignal &signal);
    double CalculatePositionSize(MultiStrategySignal &signal);
    bool ExecuteSignal(MultiStrategySignal &signal);
    
    // Performance monitoring
    void UpdateStrategyPerformance();
    void UpdateAllocationBasedOnPerformance();
    
    // Position management helpers
    int CountOpenPositionsByMagic(int magicNumber);
    bool HasDuplicateOrder(int magicNumber, string symbol, int direction);
    double CalculateATRDistance(string symbol, double multiplier);
    
public:
    CMultiStrategyManager();
    ~CMultiStrategyManager();
    
    // Initialization
    bool Initialize(string &symbols[], ENUM_TIMEFRAMES &timeframes[], 
                   double riskPercent = 2.0, int baseMagic = 100000, int maxPositions = 1, bool enableLogging = true);
    
    // Main execution methods
    bool UpdateMarketAnalysis();
    bool GenerateAndExecuteSignals();
    bool ManageExistingPositions();
    
    // Strategy control
    void EnableStrategy(ENUM_STRATEGY_TYPE strategy, bool enable = true);
    void SetStrategyAllocation(ENUM_STRATEGY_TYPE strategy, double allocation);
    StrategyState GetStrategyState(ENUM_STRATEGY_TYPE strategy);
    
    // Performance and monitoring
    double GetTotalPnL();
    double GetStrategyPnL(ENUM_STRATEGY_TYPE strategy);
    double GetCurrentDrawdown();
    void PrintPerformanceReport();
    
    // Utility methods
    string StrategyTypeToString(ENUM_STRATEGY_TYPE type);
    bool IsMarketOpen();
    void LogSystemStatus();
    void ValidateRiskIntegrity();
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CMultiStrategyManager::CMultiStrategyManager()
{
    m_regimeDetector = NULL;
    m_riskManager = NULL;
    
    for(int i = 0; i < 4; i++)
    {
        m_tradeManagers[i] = NULL;
        m_strategies[i].Reset();
        m_strategies[i].type = (ENUM_STRATEGY_TYPE)(i + 1);
    }
    
    m_totalRiskPercent = 2.0;
    m_baseMagicNumber = 100000;
    m_totalEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    m_dailyPnL = 0.0;
    m_maxDrawdown = 0.0;
    m_totalReturn = 0.0;
    m_lastUpdateTime = 0;
    
    m_currentAllocation.Reset();
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CMultiStrategyManager::~CMultiStrategyManager()
{
    if(m_regimeDetector != NULL)
        delete m_regimeDetector;
    
    if(m_riskManager != NULL)
        delete m_riskManager;
    
    for(int i = 0; i < 4; i++)
    {
        if(m_tradeManagers[i] != NULL)
            delete m_tradeManagers[i];
    }
}

//+------------------------------------------------------------------+
//| Initialize the multi-strategy system                             |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::Initialize(string &symbols[], ENUM_TIMEFRAMES &timeframes[], 
                                      double riskPercent, int baseMagic, int maxPositions, bool enableLogging)
{
    Print("Initializing Multi-Strategy Trading System...");
    
    // Store configuration
    ArrayResize(m_symbols, ArraySize(symbols));
    ArrayResize(m_timeframes, ArraySize(timeframes));
    
    for(int i = 0; i < ArraySize(symbols); i++)
        m_symbols[i] = symbols[i];
        
    for(int i = 0; i < ArraySize(timeframes); i++)
        m_timeframes[i] = timeframes[i];
    
    m_totalRiskPercent = riskPercent;
    m_baseMagicNumber = baseMagic;
    m_maxPositionsPerStrategy = maxPositions;
    m_enableLogging = enableLogging;
    
    // Initialize market regime detector
    m_regimeDetector = new CMarketRegimeDetector();
    if(!m_regimeDetector.Initialize(symbols, timeframes))
    {
        Print("ERROR: Failed to initialize Market Regime Detector");
        return false;
    }
    
    // Initialize risk manager
    m_riskManager = new CRiskManager(riskPercent / 4.0); // Divide risk among strategies
    
    // Initialize trade managers for each strategy
    for(int i = 0; i < 4; i++)
    {
        int magicNumber = m_baseMagicNumber + (i + 1) * 1000;
        m_tradeManagers[i] = new CTradeManager(magicNumber);
        
        if(m_tradeManagers[i] == NULL)
        {
            Print("ERROR: Failed to initialize Trade Manager for strategy ", i + 1);
            return false;
        }
        
        m_strategies[i].isEnabled = true;
        m_strategies[i].isActive = false;
    }
    
    Print("Multi-Strategy System initialized successfully");
    Print("- Symbols: ", ArraySize(m_symbols));
    Print("- Timeframes: ", ArraySize(m_timeframes));
    Print("- Total Risk: ", DoubleToString(m_totalRiskPercent, 2), "%");
    Print("- Base Magic Number: ", m_baseMagicNumber);
    
    return true;
}

//+------------------------------------------------------------------+
//| Update market analysis and regime detection                      |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::UpdateMarketAnalysis()
{
    if(m_regimeDetector == NULL) return false;
    
    // Update regime analysis
    if(!m_regimeDetector.UpdateRegimeAnalysis())
    {
        Print("WARNING: Failed to update market regime analysis");
        return false;
    }
    
    // Get new allocation based on current regime
    StrategyAllocation newAllocation = m_regimeDetector.CalculateOptimalAllocation();
    
    // Check if allocation has changed significantly
    bool allocationChanged = (MathAbs(newAllocation.statisticalArbitrageWeight - m_currentAllocation.statisticalArbitrageWeight) > 0.1 ||
                             MathAbs(newAllocation.meanReversionWeight - m_currentAllocation.meanReversionWeight) > 0.1 ||
                             MathAbs(newAllocation.momentumWeight - m_currentAllocation.momentumWeight) > 0.1 ||
                             MathAbs(newAllocation.trendFollowingWeight - m_currentAllocation.trendFollowingWeight) > 0.1);
    
    if(allocationChanged)
    {
        Print("Strategy allocation updated based on regime change");
        m_currentAllocation = newAllocation;
        
        // Update individual strategy allocations
        m_strategies[0].currentAllocation = m_currentAllocation.statisticalArbitrageWeight;
        m_strategies[1].currentAllocation = m_currentAllocation.meanReversionWeight;
        m_strategies[2].currentAllocation = m_currentAllocation.momentumWeight;
        m_strategies[3].currentAllocation = m_currentAllocation.trendFollowingWeight;
        
        // Update risk budgets
        double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
        for(int i = 0; i < 4; i++)
        {
            // Fixed formula: allocation × total_risk_percent × account_equity / 100
            m_strategies[i].riskBudget = m_strategies[i].currentAllocation * 
                                        m_totalRiskPercent / 100.0 * accountEquity;
            
            Print("DEBUG: Updated risk budget for strategy ", i, ": $", 
                  DoubleToString(m_strategies[i].riskBudget, 2),
                  " (", DoubleToString(m_strategies[i].currentAllocation * 100, 1), "% of ", 
                  DoubleToString(m_totalRiskPercent, 2), "%)");
        }
    }
    
    m_lastUpdateTime = TimeCurrent();
    return true;
}

//+------------------------------------------------------------------+
//| Generate and execute trading signals                             |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::GenerateAndExecuteSignals()
{
    if(!IsMarketOpen()) 
    {
        Print("DEBUG: Market is closed, skipping signal generation");
        return true; // Skip if market is closed
    }
    
    if(m_enableLogging) Print("DEBUG: Generating signals for enabled strategies...");
    
    MultiStrategySignal signals[4];
    int validSignals = 0;
    
    // Generate signals from each strategy with debugging
    if(m_strategies[0].isEnabled && m_strategies[0].currentAllocation > 0.05)
    {
        int openPositions = CountOpenPositionsByMagic(m_baseMagicNumber + 1000);
        Print("DEBUG: StatArb has ", openPositions, " open positions (max: ", m_maxPositionsPerStrategy, ")");
        
        if(m_enableLogging) Print("DEBUG: Generating Statistical Arbitrage signal...");
        signals[0] = GenerateStatisticalArbitrageSignal();
        if(m_enableLogging) Print("DEBUG: StatArb signal confidence: ", DoubleToString(signals[0].confidence, 3));
        
        // Check for duplicate order and position limit
        if(signals[0].confidence > 0.3)
        {
            if(openPositions >= m_maxPositionsPerStrategy)
            {
                Print("DEBUG: StatArb skipped - max positions reached (", openPositions, "/", m_maxPositionsPerStrategy, ")");
                signals[0].confidence = 0.0; // Invalidate signal
            }
            else if(HasDuplicateOrder(m_baseMagicNumber + 1000, signals[0].symbol, signals[0].direction))
            {
                Print("DEBUG: StatArb skipped - duplicate order exists for ", signals[0].symbol);
                signals[0].confidence = 0.0; // Invalidate signal
            }
            else
            {
                validSignals++;
            }
        }
    }
    
    if(m_strategies[1].isEnabled && m_strategies[1].currentAllocation > 0.05)
    {
        int openPositions = CountOpenPositionsByMagic(m_baseMagicNumber + 2000);
        Print("DEBUG: MeanRev has ", openPositions, " open positions (max: ", m_maxPositionsPerStrategy, ")");
        
        if(m_enableLogging) Print("DEBUG: Generating Mean Reversion signal...");
        signals[1] = GenerateMeanReversionSignal();
        if(m_enableLogging) Print("DEBUG: MeanRev signal confidence: ", DoubleToString(signals[1].confidence, 3));
        
        // Check for duplicate order and position limit
        if(signals[1].confidence > 0.3)
        {
            if(openPositions >= m_maxPositionsPerStrategy)
            {
                Print("DEBUG: MeanRev skipped - max positions reached (", openPositions, "/", m_maxPositionsPerStrategy, ")");
                signals[1].confidence = 0.0; // Invalidate signal
            }
            else if(HasDuplicateOrder(m_baseMagicNumber + 2000, signals[1].symbol, signals[1].direction))
            {
                Print("DEBUG: MeanRev skipped - duplicate order exists for ", signals[1].symbol);
                signals[1].confidence = 0.0; // Invalidate signal
            }
            else
            {
                validSignals++;
            }
        }
    }
    
    if(m_strategies[2].isEnabled && m_strategies[2].currentAllocation > 0.05)
    {
        int openPositions = CountOpenPositionsByMagic(m_baseMagicNumber + 3000);
        Print("DEBUG: Momentum has ", openPositions, " open positions (max: ", m_maxPositionsPerStrategy, ")");
        
        if(m_enableLogging) Print("DEBUG: Generating Momentum signal...");
        signals[2] = GenerateMomentumSignal();
        if(m_enableLogging) Print("DEBUG: Momentum signal confidence: ", DoubleToString(signals[2].confidence, 3));
        
        // Check for duplicate order and position limit
        if(signals[2].confidence > 0.3)
        {
            if(openPositions >= m_maxPositionsPerStrategy)
            {
                Print("DEBUG: Momentum skipped - max positions reached (", openPositions, "/", m_maxPositionsPerStrategy, ")");
                signals[2].confidence = 0.0; // Invalidate signal
            }
            else if(HasDuplicateOrder(m_baseMagicNumber + 3000, signals[2].symbol, signals[2].direction))
            {
                Print("DEBUG: Momentum skipped - duplicate order exists for ", signals[2].symbol);
                signals[2].confidence = 0.0; // Invalidate signal
            }
            else
            {
                validSignals++;
            }
        }
    }
    
    if(m_strategies[3].isEnabled && m_strategies[3].currentAllocation > 0.05)
    {
        int openPositions = CountOpenPositionsByMagic(m_baseMagicNumber + 4000);
        Print("DEBUG: TrendFollow has ", openPositions, " open positions (max: ", m_maxPositionsPerStrategy, ")");
        
        if(m_enableLogging) Print("DEBUG: Generating Trend Following signal...");
        signals[3] = GenerateTrendFollowingSignal();
        if(m_enableLogging) Print("DEBUG: TrendFollow signal confidence: ", DoubleToString(signals[3].confidence, 3));
        
        // Check for duplicate order and position limit
        if(signals[3].confidence > 0.3)
        {
            if(openPositions >= m_maxPositionsPerStrategy)
            {
                Print("DEBUG: TrendFollow skipped - max positions reached (", openPositions, "/", m_maxPositionsPerStrategy, ")");
                signals[3].confidence = 0.0; // Invalidate signal
            }
            else if(HasDuplicateOrder(m_baseMagicNumber + 4000, signals[3].symbol, signals[3].direction))
            {
                Print("DEBUG: TrendFollow skipped - duplicate order exists for ", signals[3].symbol);
                signals[3].confidence = 0.0; // Invalidate signal
            }
            else
            {
                validSignals++;
            }
        }
    }
    
    Print("DEBUG: Found ", validSignals, " valid signals");
    
    // Execute valid signals
    int executedSignals = 0;
    for(int i = 0; i < 4; i++)
    {
        if(signals[i].confidence > 0.3)
        {
            Print("DEBUG: Validating signal for strategy ", i + 1, " with confidence ", DoubleToString(signals[i].confidence, 3));
            if(ValidateSignal(signals[i]))
            {
                Print("DEBUG: Signal validated, attempting execution...");
                if(ExecuteSignal(signals[i]))
                {
                    executedSignals++;
                    m_strategies[i].lastSignalTime = TimeCurrent();
                    m_strategies[i].signalStrength = signals[i].confidence;
                    Print("DEBUG: Signal executed successfully!");
                }
                else
                {
                    Print("DEBUG: Signal execution failed");
                }
            }
            else
            {
                Print("DEBUG: Signal validation failed");
            }
        }
    }
    
    if(executedSignals > 0)
    {
        Print("Executed ", executedSignals, " signals out of ", validSignals, " valid signals");
    }
    else
    {
        Print("DEBUG: No signals executed. Valid signals: ", validSignals);
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Statistical Arbitrage Signal Generation                          |
//+------------------------------------------------------------------+
MultiStrategySignal CMultiStrategyManager::GenerateStatisticalArbitrageSignal()
{
    MultiStrategySignal signal;
    signal.Reset();
    signal.strategy = STRATEGY_STATISTICAL_ARBITRAGE;
    signal.magicNumber = m_baseMagicNumber + 1000;
    
    if(ArraySize(m_symbols) < 2) return signal;
    
    // Use correlation analysis to find arbitrage opportunities
    MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
    
    // Only generate signals during stable or breakdown correlation regimes
    if(regime.correlationRegime == CORR_UNSTABLE)
    {
        signal.confidence = 0.1; // Low confidence during unstable correlations
        return signal;
    }
    
    // Simplified correlation-based signal
    string symbol1 = m_symbols[0];
    string symbol2 = ArraySize(m_symbols) > 1 ? m_symbols[1] : m_symbols[0];
    
    double price1 = SymbolInfoDouble(symbol1, SYMBOL_BID);
    double price2 = SymbolInfoDouble(symbol2, SYMBOL_BID);
    
    // Calculate price ratio and deviation from mean
    static double priceRatioHistory[20];
    static int historyIndex = 0;
    
    double currentRatio = price1 / price2;
    priceRatioHistory[historyIndex % 20] = currentRatio;
    historyIndex++;
    
    if(historyIndex > 20)
    {
        // Calculate mean and standard deviation
        double sum = 0, sumSq = 0;
        for(int i = 0; i < 20; i++)
        {
            sum += priceRatioHistory[i];
            sumSq += priceRatioHistory[i] * priceRatioHistory[i];
        }
        
        double mean = sum / 20.0;
        double stdDev = MathSqrt(sumSq / 20.0 - mean * mean);
        
        double zScore = (currentRatio - mean) / stdDev;
        
        // Generate signal based on z-score
        if(MathAbs(zScore) > 1.5)
        {
            signal.symbol = symbol1;
            signal.direction = zScore > 0 ? -1 : 1; // Mean reversion
            signal.confidence = MathMin(MathAbs(zScore) / 3.0, 0.9);
            signal.entryPrice = price1;
            signal.comment = "StatArb: Z-Score=" + DoubleToString(zScore, 2);
        }
    }
    
    return signal;
}

//+------------------------------------------------------------------+
//| Mean Reversion Signal Generation                                 |
//+------------------------------------------------------------------+
MultiStrategySignal CMultiStrategyManager::GenerateMeanReversionSignal()
{
    MultiStrategySignal bestSignal;
    bestSignal.Reset();
    bestSignal.strategy = STRATEGY_MEAN_REVERSION;
    bestSignal.magicNumber = m_baseMagicNumber + 2000;
    
    if(ArraySize(m_symbols) == 0) 
    {
        Print("DEBUG: No symbols available for Mean Reversion");
        return bestSignal;
    }
    
    MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
    Print("DEBUG: MeanRev - Regime: ", (int)regime.regime);
    
    // Mean reversion works best in ranging markets - but let's be less restrictive for testing
    if(regime.regime != REGIME_RANGING && regime.regime != REGIME_VOLATILE)
    {
        Print("DEBUG: MeanRev - Regime not suitable: ", (int)regime.regime);
        bestSignal.confidence = 0.1;
        return bestSignal;
    }
    
    // Scan all symbols for the best mean reversion opportunity
    double bestConfidence = 0.0;
    
    for(int i = 0; i < ArraySize(m_symbols); i++)
    {
        string symbol = m_symbols[i];
        if(m_enableLogging) Print("DEBUG: MeanRev - Scanning symbol: ", symbol);
        
        // Use RSI for mean reversion
        double rsi = CRsiIndicators::CalculateRSI(symbol, PERIOD_H1, 14);
        
        if(rsi <= 0)
        {
            Print("DEBUG: MeanRev - RSI calculation failed for ", symbol);
            continue;
        }
        
        double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
        double confidence = 0.0;
        int direction = 0;
        string comment = "";
        
        // Calculate confidence based on RSI extremes
        if(rsi > 70)
        {
            direction = -1; // SELL
            confidence = MathMin((rsi - 70) / 30.0 + 0.4, 0.9);
            comment = "MeanRev: " + symbol + " RSI_Overbought=" + DoubleToString(rsi, 1);
        }
        else if(rsi < 30)
        {
            direction = 1; // BUY
            confidence = MathMin((30 - rsi) / 30.0 + 0.4, 0.9);
            comment = "MeanRev: " + symbol + " RSI_Oversold=" + DoubleToString(rsi, 1);
        }
        else if(rsi > 60)
        {
            direction = -1;
            confidence = 0.35;
            comment = "MeanRev: " + symbol + " RSI_High=" + DoubleToString(rsi, 1);
        }
        else if(rsi < 40)
        {
            direction = 1;
            confidence = 0.35;
            comment = "MeanRev: " + symbol + " RSI_Low=" + DoubleToString(rsi, 1);
        }
        
        if(m_enableLogging) 
        {
            Print("DEBUG: MeanRev - ", symbol, " RSI: ", DoubleToString(rsi, 2), 
                  ", Confidence: ", DoubleToString(confidence, 3));
        }
        
        // Keep the best signal
        if(confidence > bestConfidence)
        {
            bestConfidence = confidence;
            bestSignal.symbol = symbol;
            bestSignal.direction = direction;
            bestSignal.confidence = confidence;
            bestSignal.entryPrice = currentPrice;
            bestSignal.comment = comment;
        }
    }
    
    if(bestConfidence > 0)
    {
        Print("DEBUG: MeanRev - Best signal: ", bestSignal.symbol, 
              " Direction: ", bestSignal.direction > 0 ? "BUY" : "SELL",
              " Confidence: ", DoubleToString(bestSignal.confidence, 3));
    }
    else
    {
        Print("DEBUG: MeanRev - No suitable signals found");
    }
    
    return bestSignal;
}

//+------------------------------------------------------------------+
//| Momentum Signal Generation                                       |
//+------------------------------------------------------------------+
MultiStrategySignal CMultiStrategyManager::GenerateMomentumSignal()
{
    MultiStrategySignal signal;
    signal.Reset();
    signal.strategy = STRATEGY_MOMENTUM;
    signal.magicNumber = m_baseMagicNumber + 3000;
    
    if(ArraySize(m_symbols) == 0) return signal;
    
    string symbol = m_symbols[0];
    MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
    
    // Momentum works best in trending or breakout markets
    if(regime.regime == REGIME_RANGING)
    {
        signal.confidence = 0.1;
        return signal;
    }
    
    // Use MACD and price momentum
    double macdMain[], macdSignal[];
    ArraySetAsSeries(macdMain, true);
    ArraySetAsSeries(macdSignal, true);
    
    int macdHandle = iMACD(symbol, PERIOD_H1, 12, 26, 9, PRICE_CLOSE);
    
    if(macdHandle != INVALID_HANDLE &&
       CopyBuffer(macdHandle, 0, 0, 2, macdMain) > 0 &&
       CopyBuffer(macdHandle, 1, 0, 2, macdSignal) > 0)
    {
        double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
        
        // MACD crossover signals
        bool bullishCrossover = (macdMain[0] > macdSignal[0] && macdMain[1] <= macdSignal[1]);
        bool bearishCrossover = (macdMain[0] < macdSignal[0] && macdMain[1] >= macdSignal[1]);
        
        if(bullishCrossover && regime.trendDirection >= 0)
        {
            signal.symbol = symbol;
            signal.direction = 1; // BUY
            signal.confidence = MathMin(regime.trendStrength / 100.0 + 0.4, 0.9);
            signal.entryPrice = currentPrice;
            signal.comment = "Momentum: MACD Bullish Cross";
        }
        else if(bearishCrossover && regime.trendDirection <= 0)
        {
            signal.symbol = symbol;
            signal.direction = -1; // SELL
            signal.confidence = MathMin(regime.trendStrength / 100.0 + 0.4, 0.9);
            signal.entryPrice = currentPrice;
            signal.comment = "Momentum: MACD Bearish Cross";
        }
    }
    
    return signal;
}

//+------------------------------------------------------------------+
//| Trend Following Signal Generation                                |
//+------------------------------------------------------------------+
MultiStrategySignal CMultiStrategyManager::GenerateTrendFollowingSignal()
{
    MultiStrategySignal bestSignal;
    bestSignal.Reset();
    bestSignal.strategy = STRATEGY_TREND_FOLLOWING;
    bestSignal.magicNumber = m_baseMagicNumber + 4000;
    
    if(ArraySize(m_symbols) == 0) 
    {
        Print("DEBUG: No symbols available for Trend Following");
        return bestSignal;
    }
    
    MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
    Print("DEBUG: TrendFollow - Regime: ", (int)regime.regime, ", TrendDir: ", regime.trendDirection);
    
    // Scan all symbols for the best trend following opportunity
    double bestConfidence = 0.0;
    
    for(int i = 0; i < ArraySize(m_symbols); i++)
    {
        string symbol = m_symbols[i];
        if(m_enableLogging) Print("DEBUG: TrendFollow - Scanning symbol: ", symbol);
        
        double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
        
        // Simplified trend following using price vs moving average
        double ma20[];
        ArraySetAsSeries(ma20, true);
        
        int ma20Handle = iMA(symbol, PERIOD_H1, 20, 0, MODE_SMA, PRICE_CLOSE);
        
        if(ma20Handle != INVALID_HANDLE && CopyBuffer(ma20Handle, 0, 0, 1, ma20) > 0)
        {
            double priceVsMa = (currentPrice - ma20[0]) / ma20[0] * 10000; // In pips
            
            double confidence = 0.0;
            int direction = 0;
            string comment = "";
            
            // Generate signals based on price position relative to MA
            if(currentPrice > ma20[0] && priceVsMa > 5) // Price significantly above MA
            {
                direction = 1; // BUY
                confidence = MathMin(MathAbs(priceVsMa) / 50.0 + 0.4, 0.9);
                comment = "TrendFollow: " + symbol + " Price_Above_MA20=" + DoubleToString(priceVsMa, 1) + "pips";
            }
            else if(currentPrice < ma20[0] && priceVsMa < -5) // Price significantly below MA
            {
                direction = -1; // SELL
                confidence = MathMin(MathAbs(priceVsMa) / 50.0 + 0.4, 0.9);
                comment = "TrendFollow: " + symbol + " Price_Below_MA20=" + DoubleToString(priceVsMa, 1) + "pips";
            }
            
            if(m_enableLogging)
            {
                Print("DEBUG: TrendFollow - ", symbol, " Price vs MA20: ", DoubleToString(priceVsMa, 1), 
                      " pips, Confidence: ", DoubleToString(confidence, 3));
            }
            
            // Keep the best signal
            if(confidence > bestConfidence)
            {
                bestConfidence = confidence;
                bestSignal.symbol = symbol;
                bestSignal.direction = direction;
                bestSignal.confidence = confidence;
                bestSignal.entryPrice = currentPrice;
                bestSignal.comment = comment;
            }
        }
        else
        {
            Print("DEBUG: TrendFollow - Failed to get MA20 data for ", symbol);
        }
    }
    
    if(bestConfidence > 0)
    {
        Print("DEBUG: TrendFollow - Best signal: ", bestSignal.symbol, 
              " Direction: ", bestSignal.direction > 0 ? "BUY" : "SELL",
              " Confidence: ", DoubleToString(bestSignal.confidence, 3));
    }
    else
    {
        Print("DEBUG: TrendFollow - No suitable signals found");
    }
    
    return bestSignal;
}

//+------------------------------------------------------------------+
//| Validate signal before execution                                 |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::ValidateSignal(MultiStrategySignal &signal)
{
    Print("DEBUG: Validating signal - Confidence: ", DoubleToString(signal.confidence, 3), 
          ", Direction: ", signal.direction, ", Symbol: ", signal.symbol);
    
    if(signal.confidence < 0.3) 
    {
        Print("DEBUG: Signal rejected - Low confidence: ", DoubleToString(signal.confidence, 3));
        return false;
    }
    
    if(signal.direction == 0) 
    {
        Print("DEBUG: Signal rejected - No direction");
        return false;
    }
    
    if(signal.symbol == "") 
    {
        Print("DEBUG: Signal rejected - No symbol");
        return false;
    }
    
    // Check if strategy has available risk budget
    int strategyIndex = (int)signal.strategy - 1;
    if(strategyIndex < 0 || strategyIndex >= 4) 
    {
        Print("DEBUG: Signal rejected - Invalid strategy index: ", strategyIndex);
        return false;
    }
    
    Print("DEBUG: Strategy ", strategyIndex, " - Current exposure: ", DoubleToString(m_strategies[strategyIndex].currentExposure, 2),
          ", Risk budget: ", DoubleToString(m_strategies[strategyIndex].riskBudget, 2));
    
    // For testing, make risk budget more generous
    if(m_strategies[strategyIndex].riskBudget <= 0)
    {
        // Set a default risk budget if not set
        double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
        m_strategies[strategyIndex].riskBudget = m_strategies[strategyIndex].currentAllocation * 
                                                m_totalRiskPercent / 100.0 * accountEquity;
        Print("DEBUG: Set default risk budget: ", DoubleToString(m_strategies[strategyIndex].riskBudget, 2));
    }
    
    if(m_strategies[strategyIndex].currentExposure >= m_strategies[strategyIndex].riskBudget)
    {
        Print("DEBUG: Signal rejected: Strategy ", StrategyTypeToString(signal.strategy), " at risk limit");
        Print("DEBUG: Current exposure: ", DoubleToString(m_strategies[strategyIndex].currentExposure, 2));
        Print("DEBUG: Risk budget: ", DoubleToString(m_strategies[strategyIndex].riskBudget, 2));
        return false;
    }
    
    Print("DEBUG: Signal validation passed");
    return true;
}

//+------------------------------------------------------------------+
//| Execute validated signal                                         |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::ExecuteSignal(MultiStrategySignal &signal)
{
    int strategyIndex = (int)signal.strategy - 1;
    if(strategyIndex < 0 || strategyIndex >= 4) 
    {
        Print("DEBUG: Invalid strategy index in ExecuteSignal: ", strategyIndex);
        return false;
    }
    
    // Calculate position size
    double positionSize = CalculatePositionSize(signal);
    Print("DEBUG: Calculated position size: ", DoubleToString(positionSize, 2));
    
    if(positionSize <= 0) 
    {
        Print("DEBUG: Invalid position size: ", DoubleToString(positionSize, 2));
        return false;
    }
    
    // Use MQL5 CTrade class for actual execution
    CTrade trade;
    trade.SetExpertMagicNumber(signal.magicNumber);
    trade.SetDeviationInPoints(10);
    
    bool result = false;
    
    // Calculate ATR-based SL and TP distances
    double slDistance = CalculateATRDistance(signal.symbol, 2.0); // 2x ATR for SL
    double tpDistance = CalculateATRDistance(signal.symbol, 3.0); // 3x ATR for TP
    
    if(slDistance <= 0 || tpDistance <= 0)
    {
        Print("ERROR: Invalid ATR calculation for ", signal.symbol);
        return false;
    }
    
    double sl = 0, tp = 0;
    
    if(signal.direction > 0) // BUY
    {
        double askPrice = SymbolInfoDouble(signal.symbol, SYMBOL_ASK);
        sl = askPrice - slDistance;
        tp = askPrice + tpDistance;
        result = trade.Buy(positionSize, signal.symbol, askPrice, sl, tp, signal.comment);
    }
    else // SELL
    {
        double bidPrice = SymbolInfoDouble(signal.symbol, SYMBOL_BID);
        sl = bidPrice + slDistance;
        tp = bidPrice - tpDistance;
        result = trade.Sell(positionSize, signal.symbol, bidPrice, sl, tp, signal.comment);
    }
    
    if(result)
    {
        Print("TRADE EXECUTED: ", StrategyTypeToString(signal.strategy), 
              " ", signal.symbol, " ", signal.direction > 0 ? "BUY" : "SELL",
              " Size: ", DoubleToString(positionSize, 2),
              " Price: ", DoubleToString(signal.entryPrice, 5),
              " Confidence: ", DoubleToString(signal.confidence, 3));
        
        // Update strategy state
        m_strategies[strategyIndex].isActive = true;
        m_strategies[strategyIndex].activePositions++;
        m_strategies[strategyIndex].currentExposure += positionSize * signal.entryPrice;
        
        return true;
    }
    else
    {
        Print("TRADE FAILED: ", StrategyTypeToString(signal.strategy), 
              " Error: ", trade.ResultRetcode(), " - ", trade.ResultRetcodeDescription());
        return false;
    }
}

//+------------------------------------------------------------------+
//| Calculate position size based on risk management                 |
//+------------------------------------------------------------------+
double CMultiStrategyManager::CalculatePositionSize(MultiStrategySignal &signal)
{
    int strategyIndex = (int)signal.strategy - 1;
    if(strategyIndex < 0 || strategyIndex >= 4) 
    {
        Print("DEBUG: Invalid strategy index in CalculatePositionSize: ", strategyIndex);
        return 0.0;
    }
    
    double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    Print("DEBUG: Account Equity: $", DoubleToString(accountEquity, 2));
    
    // Calculate risk per trade based on total risk and strategy allocation
    double strategyRiskPercent = m_strategies[strategyIndex].currentAllocation * m_totalRiskPercent;
    double riskAmountPerTrade = accountEquity * strategyRiskPercent / 100.0;
    
    Print("DEBUG: Strategy allocation: ", DoubleToString(m_strategies[strategyIndex].currentAllocation * 100, 1), "%");
    Print("DEBUG: Total risk percent: ", DoubleToString(m_totalRiskPercent, 2), "%");
    Print("DEBUG: Strategy risk percent: ", DoubleToString(strategyRiskPercent, 2), "%");
    Print("DEBUG: Risk amount per trade: $", DoubleToString(riskAmountPerTrade, 2));
    
    // Apply confidence multiplier (but don't make it too small)
    double adjustedRisk = riskAmountPerTrade * MathMax(signal.confidence, 0.5); // Min 50% of risk
    Print("DEBUG: Adjusted risk (with confidence): $", DoubleToString(adjustedRisk, 2));
    
    // Calculate ATR-based stop loss distance
    double atrDistance = CalculateATRDistance(signal.symbol, 2.0); // 2x ATR
    if(atrDistance <= 0)
    {
        Print("ERROR: Invalid ATR for position sizing, using fallback");
        atrDistance = 50.0 * SymbolInfoDouble(signal.symbol, SYMBOL_POINT) * 10; // Fallback to 50 pips
    }
    
    // Convert ATR distance to pips for position sizing calculation
    double point = SymbolInfoDouble(signal.symbol, SYMBOL_POINT);
    double stopLossDistance = atrDistance / (point * 10); // Convert to pips
    
    // Get symbol specifications

    double tickValue = SymbolInfoDouble(signal.symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(signal.symbol, SYMBOL_TRADE_TICK_SIZE);
    
    Print("DEBUG: Point: ", DoubleToString(point, 8));
    Print("DEBUG: Tick Value: $", DoubleToString(tickValue, 2));
    Print("DEBUG: Tick Size: ", DoubleToString(tickSize, 8));
    
    // Calculate pip value for 1 lot
    double pipValue = 0;
    if(tickSize > 0)
    {
        // For most forex pairs, 1 pip = 10 points
        double pipsInTick = tickSize / point;
        if(pipsInTick >= 10) // This is likely a pip
            pipValue = tickValue;
        else // This is likely a point, so 1 pip = 10 points
            pipValue = tickValue * 10;
    }
    
    if(pipValue <= 0) pipValue = 1.0; // Fallback value
    
    Print("DEBUG: Pip value for 1 lot: $", DoubleToString(pipValue, 2));
    
    // Calculate position size: Risk Amount / (Stop Loss Distance * Pip Value)
    double positionSize = adjustedRisk / (stopLossDistance * pipValue);
    Print("DEBUG: Calculated position size: ", DoubleToString(positionSize, 3));
    
    // Apply broker limits
    double minSize = SymbolInfoDouble(signal.symbol, SYMBOL_VOLUME_MIN);
    double maxSize = SymbolInfoDouble(signal.symbol, SYMBOL_VOLUME_MAX);
    double stepSize = SymbolInfoDouble(signal.symbol, SYMBOL_VOLUME_STEP);
    
    if(minSize <= 0) minSize = 0.01;
    if(maxSize <= 0) maxSize = 100.0;
    if(stepSize <= 0) stepSize = 0.01;
    
    Print("DEBUG: Broker limits - Min: ", DoubleToString(minSize, 2), 
          ", Max: ", DoubleToString(maxSize, 2), 
          ", Step: ", DoubleToString(stepSize, 2));
    
    // Round to step size
    positionSize = MathRound(positionSize / stepSize) * stepSize;
    
    // Apply limits
    positionSize = MathMax(minSize, MathMin(maxSize, positionSize));
    
    // Final safety check - ensure reasonable size for account
    double maxReasonableSize = accountEquity / 1000.0; // Max 1 lot per $1000
    positionSize = MathMin(positionSize, maxReasonableSize);
    
    Print("DEBUG: Final position size: ", DoubleToString(positionSize, 2));
    Print("DEBUG: Expected risk: $", DoubleToString(positionSize * stopLossDistance * pipValue, 2));
    
    return positionSize;
}

//+------------------------------------------------------------------+
//| Utility methods                                                  |
//+------------------------------------------------------------------+
string CMultiStrategyManager::StrategyTypeToString(ENUM_STRATEGY_TYPE type)
{
    switch(type)
    {
        case STRATEGY_STATISTICAL_ARBITRAGE: return "StatArb";
        case STRATEGY_MEAN_REVERSION: return "MeanRev";
        case STRATEGY_MOMENTUM: return "Momentum";
        case STRATEGY_TREND_FOLLOWING: return "TrendFollow";
        default: return "Unknown";
    }
}

bool CMultiStrategyManager::IsMarketOpen()
{
    // Simplified market hours check
    MqlDateTime dt;
    TimeToStruct(TimeCurrent(), dt);
    
    // Skip weekends
    if(dt.day_of_week == 0 || dt.day_of_week == 6) return false;
    
    // Basic trading hours (can be enhanced)
    return (dt.hour >= 1 && dt.hour <= 23);
}

void CMultiStrategyManager::LogSystemStatus()
{
    Print("=== MULTI-STRATEGY SYSTEM STATUS ===");
    
    MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
    Print("Market Regime: ", m_regimeDetector.RegimeToString(regime.regime));
    Print("Regime Confidence: ", DoubleToString(regime.regimeConfidence, 3));
    Print("Trend Direction: ", regime.trendDirection, " | Trend Strength: ", DoubleToString(regime.trendStrength, 1));
    Print("Volatility Regime: ", (int)regime.volatilityRegime, " | Vol Percentile: ", DoubleToString(regime.volatilityPercentile, 1));
    
    Print("Strategy Status:");
    for(int i = 0; i < 4; i++)
    {
        string status = "DISABLED";
        if(m_strategies[i].isEnabled)
        {
            if(m_strategies[i].currentAllocation > 0.05)
            {
                if(m_strategies[i].activePositions > 0)
                    status = "TRADING";
                else
                    status = "READY";
            }
            else
            {
                status = "NO_ALLOCATION";
            }
        }
        
        Print("- ", StrategyTypeToString(m_strategies[i].type), ": ", 
              DoubleToString(m_strategies[i].currentAllocation * 100, 1), "% | ",
              status, " | Positions: ", m_strategies[i].activePositions,
              " | P&L: $", DoubleToString(m_strategies[i].totalPnL, 2));
    }
    
    Print("Total P&L: $", DoubleToString(GetTotalPnL(), 2));
    Print("Account Equity: $", DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY), 2));
    Print("=====================================");
}

//+------------------------------------------------------------------+
//| Enable or disable a specific strategy                            |
//+------------------------------------------------------------------+
void CMultiStrategyManager::EnableStrategy(ENUM_STRATEGY_TYPE strategy, bool enable)
{
    int strategyIndex = (int)strategy - 1;
    if(strategyIndex >= 0 && strategyIndex < 4)
    {
        m_strategies[strategyIndex].isEnabled = enable;
        Print("Strategy ", StrategyTypeToString(strategy), " ", enable ? "ENABLED" : "DISABLED");
    }
}

//+------------------------------------------------------------------+
//| Set allocation for a specific strategy                           |
//+------------------------------------------------------------------+
void CMultiStrategyManager::SetStrategyAllocation(ENUM_STRATEGY_TYPE strategy, double allocation)
{
    int strategyIndex = (int)strategy - 1;
    if(strategyIndex >= 0 && strategyIndex < 4)
    {
        m_strategies[strategyIndex].currentAllocation = MathMax(0.0, MathMin(1.0, allocation));
        double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
        m_strategies[strategyIndex].riskBudget = m_strategies[strategyIndex].currentAllocation * 
                                                m_totalRiskPercent / 100.0 * accountEquity;
        Print("Strategy ", StrategyTypeToString(strategy), " allocation set to ", 
              DoubleToString(allocation * 100, 1), "%");
    }
}

//+------------------------------------------------------------------+
//| Get state of a specific strategy                                 |
//+------------------------------------------------------------------+
StrategyState CMultiStrategyManager::GetStrategyState(ENUM_STRATEGY_TYPE strategy)
{
    int strategyIndex = (int)strategy - 1;
    if(strategyIndex >= 0 && strategyIndex < 4)
    {
        return m_strategies[strategyIndex];
    }
    
    StrategyState emptyState;
    emptyState.Reset();
    return emptyState;
}

double CMultiStrategyManager::GetTotalPnL()
{
    double totalPnL = 0.0;
    for(int i = 0; i < 4; i++)
    {
        totalPnL += m_strategies[i].totalPnL;
    }
    return totalPnL;
}

//+------------------------------------------------------------------+
//| Get P&L for specific strategy                                    |
//+------------------------------------------------------------------+
double CMultiStrategyManager::GetStrategyPnL(ENUM_STRATEGY_TYPE strategy)
{
    int strategyIndex = (int)strategy - 1;
    if(strategyIndex >= 0 && strategyIndex < 4)
    {
        return m_strategies[strategyIndex].totalPnL;
    }
    return 0.0;
}

//+------------------------------------------------------------------+
//| Get current drawdown                                             |
//+------------------------------------------------------------------+
double CMultiStrategyManager::GetCurrentDrawdown()
{
    // This would typically be calculated based on peak equity vs current equity
    // For now, return a placeholder value
    return 0.0;
}

//+------------------------------------------------------------------+
//| Manage existing positions                                        |
//+------------------------------------------------------------------+
bool CMultiStrategyManager::ManageExistingPositions()
{
    // Update position counts and P&L for each strategy
    for(int i = 0; i < 4; i++)
    {
        int magicNumber = m_baseMagicNumber + (i + 1) * 1000;
        int positionCount = CountOpenPositionsByMagic(magicNumber);
        
        m_strategies[i].activePositions = positionCount;
        
        // Calculate current P&L for this strategy
        double strategyPnL = 0.0;
        for(int j = 0; j < PositionsTotal(); j++)
        {
            ulong ticket = PositionGetTicket(j);
            if(ticket > 0 && PositionSelectByTicket(ticket))
            {
                if(PositionGetInteger(POSITION_MAGIC) == magicNumber)
                {
                    strategyPnL += PositionGetDouble(POSITION_PROFIT);
                }
            }
        }
        
        // Update strategy P&L (this is current unrealized P&L)
        m_strategies[i].dailyPnL = strategyPnL;
        
        // Update strategy active status
        m_strategies[i].isActive = (positionCount > 0);
        
        Print("DEBUG: Strategy ", StrategyTypeToString(m_strategies[i].type), 
              " - Positions: ", positionCount, ", P&L: $", DoubleToString(strategyPnL, 2));
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Print detailed performance report                                |
//+------------------------------------------------------------------+
void CMultiStrategyManager::PrintPerformanceReport()
{
    Print("=== DETAILED PERFORMANCE REPORT ===");
    
    double totalPnL = GetTotalPnL();
    Print("Total System P&L: $", DoubleToString(totalPnL, 2));
    
    Print("Individual Strategy Performance:");
    for(int i = 0; i < 4; i++)
    {
        Print("- ", StrategyTypeToString(m_strategies[i].type), ":");
        Print("  P&L: $", DoubleToString(m_strategies[i].totalPnL, 2));
        Print("  Daily P&L: $", DoubleToString(m_strategies[i].dailyPnL, 2));
        Print("  Allocation: ", DoubleToString(m_strategies[i].currentAllocation * 100, 1), "%");
        Print("  Active Positions: ", m_strategies[i].activePositions);
        Print("  Enabled: ", m_strategies[i].isEnabled ? "Yes" : "No");
        Print("  Performance Score: ", DoubleToString(m_strategies[i].performanceScore, 3));
    }
    
    if(m_regimeDetector != NULL)
    {
        MarketRegimeData regime = m_regimeDetector.GetCurrentRegime();
        Print("Current Market Regime: ", m_regimeDetector.RegimeToString(regime.regime));
        Print("Regime Confidence: ", DoubleToString(regime.regimeConfidence, 3));
    }
    
    Print("===================================");
}


#endif // __MULTI_STRATEGY_MANAGER_MQH__//
//+------------------------------------------------------------------+
//| Count open positions by magic number                             |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Calculate ATR-based distance in price units                     |
//+------------------------------------------------------------------+
double CMultiStrategyManager::CalculateATRDistance(string symbol, double multiplier)
{
    double atrArray[];
    ArraySetAsSeries(atrArray, true);
    
    // Use H1 timeframe and 14 period for ATR (can be made configurable)
    int atrHandle = iATR(symbol, PERIOD_H1, 14);
    if(atrHandle == INVALID_HANDLE)
    {
        Print("ERROR: Failed to create ATR handle for ", symbol);
        return 0.0;
    }
    
    if(CopyBuffer(atrHandle, 0, 0, 1, atrArray) <= 0)
    {
        Print("ERROR: Failed to copy ATR buffer for ", symbol);
        return 0.0;
    }
    
    double atrValue = atrArray[0];
    double distance = atrValue * multiplier;
    
    if(m_enableLogging)
    {
        Print("DEBUG: ATR(14) for ", symbol, ": ", DoubleToString(atrValue, 5),
              " | Multiplier: ", DoubleToString(multiplier, 2),
              " | Distance: ", DoubleToString(distance, 5));
    }
    
    return distance;
}

int CMultiStrategyManager::CountOpenPositionsByMagic(int magicNumber)
{
    int count = 0;
    for(int i = 0; i < PositionsTotal(); i++)
    {
        ulong ticket = PositionGetTicket(i);
        if(ticket > 0 && PositionSelectByTicket(ticket))
        {
            if(PositionGetInteger(POSITION_MAGIC) == magicNumber)
            {
                count++;
            }
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| Validate risk calculation integrity                              |
//+------------------------------------------------------------------+
void CMultiStrategyManager::ValidateRiskIntegrity()
{
    Print("=== RISK INTEGRITY VALIDATION ===");
    
    double accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    double totalRiskAmount = accountEquity * m_totalRiskPercent / 100.0;
    double allocatedRisk = 0.0;
    
    Print("Account Equity: $", DoubleToString(accountEquity, 2));
    Print("Total Risk Percent: ", DoubleToString(m_totalRiskPercent, 2), "%");
    Print("Total Risk Amount: $", DoubleToString(totalRiskAmount, 2));
    
    for(int i = 0; i < 4; i++)
    {
        double expectedRisk = m_strategies[i].currentAllocation * totalRiskAmount;
        allocatedRisk += m_strategies[i].riskBudget;
        
        Print("Strategy ", StrategyTypeToString(m_strategies[i].type), ":");
        Print("  Allocation: ", DoubleToString(m_strategies[i].currentAllocation * 100, 1), "%");
        Print("  Expected Risk: $", DoubleToString(expectedRisk, 2));
        Print("  Actual Risk Budget: $", DoubleToString(m_strategies[i].riskBudget, 2));
        Print("  Match: ", MathAbs(expectedRisk - m_strategies[i].riskBudget) < 0.01 ? "✓" : "✗");
    }
    
    Print("Total Allocated Risk: $", DoubleToString(allocatedRisk, 2));
    Print("Risk Allocation Match: ", MathAbs(totalRiskAmount - allocatedRisk) < 0.01 ? "✓" : "✗");
    
    if(MathAbs(totalRiskAmount - allocatedRisk) > 0.01)
    {
        Print("WARNING: Risk allocation mismatch detected!");
        Print("Expected: $", DoubleToString(totalRiskAmount, 2));
        Print("Actual: $", DoubleToString(allocatedRisk, 2));
        Print("Difference: $", DoubleToString(totalRiskAmount - allocatedRisk, 2));
    }
    
    Print("================================");
}

//+------------------------------------------------------------------+
//| Check if duplicate order exists (same strategy, symbol, direction)|
//+------------------------------------------------------------------+
bool CMultiStrategyManager::HasDuplicateOrder(int magicNumber, string symbol, int direction)
{
    for(int i = 0; i < PositionsTotal(); i++)
    {
        ulong ticket = PositionGetTicket(i);
        if(ticket > 0 && PositionSelectByTicket(ticket))
        {
            if(PositionGetInteger(POSITION_MAGIC) == magicNumber)
            {
                string posSymbol = PositionGetString(POSITION_SYMBOL);
                ENUM_POSITION_TYPE posType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
                
                // Check if same symbol and direction
                if(posSymbol == symbol)
                {
                    if((direction > 0 && posType == POSITION_TYPE_BUY) ||
                       (direction < 0 && posType == POSITION_TYPE_SELL))
                    {
                        Print("DEBUG: Duplicate order found - Strategy: ", magicNumber, 
                              ", Symbol: ", symbol, ", Direction: ", direction > 0 ? "BUY" : "SELL");
                        return true;
                    }
                }
            }
        }
    }
    return false;
}