//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                            DecisionValidator.mqh |
//|                     Advanced AI Decision Validation System      |
//+------------------------------------------------------------------+

#ifndef DECISION_VALIDATOR_MQH
#define DECISION_VALIDATOR_MQH

#include "ErrorHandler.mqh"

//--- AI Decision structure
struct AIDecision
{
    string action;          // BUY, SELL, HOLD
    double lotSize;         // Position size
    int stopLossPips;       // Stop loss in pips
    int takeProfitPips;     // Take profit in pips
    string reasoning;       // AI explanation
    string sourceTimeframe; // Source timeframe
    double confidence;      // Confidence level (0.0-1.0)
    datetime timestamp;     // Decision timestamp
    bool isValid;          // Validation status
};

//--- Decision quality metrics
struct DecisionQualityMetrics
{
    double confidenceScore;      // AI confidence level (0.0-1.0)
    double marketConditionScore; // Market condition suitability (0.0-1.0)
    double technicalScore;       // Technical analysis score (0.0-1.0)
    double riskScore;           // Risk assessment score (0.0-1.0)
    double overallQuality;      // Combined quality score (0.0-1.0)
    string qualityRating;       // EXCELLENT, GOOD, FAIR, POOR
    bool shouldExecute;         // Final execution recommendation
    string validationNotes;     // Detailed validation notes
};

//--- Market condition assessment
struct MarketConditionAssessment
{
    double spreadScore;         // Spread quality (0.0-1.0)
    double volatilityScore;     // Volatility suitability (0.0-1.0)
    double liquidityScore;      // Liquidity assessment (0.0-1.0)
    double trendStrength;       // Trend strength (0.0-1.0)
    double marketRegimeScore;   // Market regime suitability (0.0-1.0)
    string marketCondition;     // EXCELLENT, GOOD, FAIR, POOR
    bool isTradeable;          // Whether conditions support trading
    string conditionNotes;     // Detailed condition notes
};

//--- Decision history entry
struct DecisionHistoryEntry
{
    datetime timestamp;
    string symbol;
    string action;
    double lotSize;
    int stopLossPips;
    int takeProfitPips;
    double confidence;
    double qualityScore;
    string sourceTimeframe;
    string reasoning;
    bool wasExecuted;
    double executionPrice;
    double finalPL;
    string outcome;            // SUCCESS, FAILURE, PENDING
    DecisionQualityMetrics metrics;
    MarketConditionAssessment conditions;
};

//--- Decision analysis results
struct DecisionAnalysisResults
{
    int totalDecisions;
    int executedDecisions;
    int successfulDecisions;
    double averageQuality;
    double averageConfidence;
    double successRate;
    double averagePL;
    double bestQualityScore;
    double worstQualityScore;
    string performanceSummary;
};

//+------------------------------------------------------------------+
//| Advanced Decision Validator Class                               |
//+------------------------------------------------------------------+
class DecisionValidator
{
private:
    bool m_initialized;
    ErrorHandler* m_errorHandler;
    
    // Configuration parameters
    double m_minConfidenceThreshold;
    double m_minQualityThreshold;
    double m_maxSpreadPips;
    double m_minVolatilityATR;
    double m_maxVolatilityATR;
    
    // Decision history
    DecisionHistoryEntry m_decisionHistory[];
    int m_maxHistorySize;
    int m_currentHistoryIndex;
    
    // Performance tracking
    int m_totalValidations;
    int m_approvedDecisions;
    int m_rejectedDecisions;
    double m_averageQualityScore;
    
    // Market condition thresholds
    double m_excellentSpreadThreshold;
    double m_goodSpreadThreshold;
    double m_fairSpreadThreshold;
    double m_minLiquidityVolume;
    double m_optimalVolatilityRange[2];
    
public:
    DecisionValidator();
    ~DecisionValidator();
    
    // Initialization and configuration
    bool Initialize(ErrorHandler* errorHandler = NULL);
    void Shutdown();
    void ConfigureThresholds(double minConfidence, double minQuality, double maxSpread,
                           double minVol, double maxVol);
    
    // Main validation methods
    bool ValidateDecision(AIDecision &decision, string symbol, DecisionQualityMetrics &metrics);
    bool AssessMarketConditions(string symbol, MarketConditionAssessment &assessment);
    double CalculateConfidenceScore(AIDecision &decision);
    double CalculateQualityScore(AIDecision &decision, MarketConditionAssessment &conditions);
    
    // Market condition analysis
    double AnalyzeSpreadConditions(string symbol);
    double AnalyzeVolatilityConditions(string symbol);
    double AnalyzeLiquidityConditions(string symbol);
    double AnalyzeTrendStrength(string symbol);
    double AnalyzeMarketRegime(string symbol);
    
    // Decision scoring and filtering
    bool ShouldExecuteDecision(DecisionQualityMetrics &metrics);
    string GetQualityRating(double qualityScore);
    string GetConditionRating(double conditionScore);
    
    // History tracking and analysis
    void RecordDecision(AIDecision &decision, string symbol, DecisionQualityMetrics &metrics,
                       MarketConditionAssessment &conditions);
    void UpdateDecisionOutcome(int historyIndex, bool wasExecuted, double executionPrice,
                              double finalPL, string outcome);
    DecisionAnalysisResults AnalyzeDecisionHistory();
    
    // Performance analysis
    double GetValidationSuccessRate();
    double GetAverageDecisionQuality();
    string GetPerformanceSummary();
    void GetRecentDecisions(DecisionHistoryEntry &decisions[], int count = 10);
    
    // Utility methods
    bool IsInitialized();
    void ResetStatistics();
    void PrintValidationReport();
    
private:
    // Internal calculation methods
    double CalculateTechnicalScore(AIDecision &decision, string symbol);
    double CalculateRiskScore(AIDecision &decision);
    double NormalizeScore(double value, double min, double max);
    double GetATRValue(string symbol, ENUM_TIMEFRAMES timeframe = PERIOD_H1);
    double GetVolumeRatio(string symbol, ENUM_TIMEFRAMES timeframe = PERIOD_H1);
    bool IsMarketSession(string symbol);
    
    // History management
    void AddToHistory(DecisionHistoryEntry &entry);
    int FindHistoryEntry(datetime timestamp, string symbol);
    void CleanupOldHistory();
    
    // Validation helpers
    string GenerateValidationNotes(AIDecision &decision, MarketConditionAssessment &conditions);
    string GenerateConditionNotes(MarketConditionAssessment &conditions);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
DecisionValidator::DecisionValidator()
{
    m_initialized = false;
    m_errorHandler = NULL;
    
    // Default configuration
    m_minConfidenceThreshold = 0.6;
    m_minQualityThreshold = 0.7;
    m_maxSpreadPips = 3.0;
    m_minVolatilityATR = 0.0005;
    m_maxVolatilityATR = 0.0050;
    
    // History configuration
    m_maxHistorySize = 1000;
    m_currentHistoryIndex = 0;
    ArrayResize(m_decisionHistory, m_maxHistorySize);
    
    // Performance tracking
    m_totalValidations = 0;
    m_approvedDecisions = 0;
    m_rejectedDecisions = 0;
    m_averageQualityScore = 0.0;
    
    // Market condition thresholds
    m_excellentSpreadThreshold = 1.0;
    m_goodSpreadThreshold = 2.0;
    m_fairSpreadThreshold = 3.0;
    m_minLiquidityVolume = 100;
    m_optimalVolatilityRange[0] = 0.0010;
    m_optimalVolatilityRange[1] = 0.0030;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
DecisionValidator::~DecisionValidator()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize decision validator                                    |
//+------------------------------------------------------------------+
bool DecisionValidator::Initialize(ErrorHandler* errorHandler = NULL)
{
    m_errorHandler = errorHandler;
    m_initialized = true;
    
    Print("✓ DecisionValidator initialized");
    Print("  - Min Confidence Threshold: ", DoubleToString(m_minConfidenceThreshold, 2));
    Print("  - Min Quality Threshold: ", DoubleToString(m_minQualityThreshold, 2));
    Print("  - Max Spread: ", DoubleToString(m_maxSpreadPips, 1), " pips");
    Print("  - Volatility Range: ", DoubleToString(m_minVolatilityATR, 4), " - ", DoubleToString(m_maxVolatilityATR, 4));
    Print("  - History Size: ", m_maxHistorySize, " entries");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown decision validator                                      |
//+------------------------------------------------------------------+
void DecisionValidator::Shutdown()
{
    if(!m_initialized) return;
    
    Print("DecisionValidator shutting down...");
    PrintValidationReport();
    
    ArrayFree(m_decisionHistory);
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Configure validation thresholds                                 |
//+------------------------------------------------------------------+
void DecisionValidator::ConfigureThresholds(double minConfidence, double minQuality, double maxSpread,
                                          double minVol, double maxVol)
{
    m_minConfidenceThreshold = minConfidence;
    m_minQualityThreshold = minQuality;
    m_maxSpreadPips = maxSpread;
    m_minVolatilityATR = minVol;
    m_maxVolatilityATR = maxVol;
    
    Print("Validation thresholds updated:");
    Print("  - Min Confidence: ", DoubleToString(minConfidence, 2));
    Print("  - Min Quality: ", DoubleToString(minQuality, 2));
    Print("  - Max Spread: ", DoubleToString(maxSpread, 1), " pips");
    Print("  - Volatility Range: ", DoubleToString(minVol, 4), " - ", DoubleToString(maxVol, 4));
}

//+------------------------------------------------------------------+
//| Main decision validation method                                  |
//+------------------------------------------------------------------+
bool DecisionValidator::ValidateDecision(AIDecision &decision, string symbol, DecisionQualityMetrics &metrics)
{
    if(!m_initialized)
    {
        Print("ERROR: DecisionValidator not initialized");
        return false;
    }
    
    m_totalValidations++;
    
    // Assess market conditions
    MarketConditionAssessment conditions;
    if(!AssessMarketConditions(symbol, conditions))
    {
        if(m_errorHandler != NULL)
            m_errorHandler.HandleSystemError("Failed to assess market conditions", symbol);
        return false;
    }
    
    // Calculate confidence score
    metrics.confidenceScore = CalculateConfidenceScore(decision);
    
    // Calculate market condition score
    metrics.marketConditionScore = (conditions.spreadScore + conditions.volatilityScore + 
                                   conditions.liquidityScore + conditions.marketRegimeScore) / 4.0;
    
    // Calculate technical score
    metrics.technicalScore = CalculateTechnicalScore(decision, symbol);
    
    // Calculate risk score
    metrics.riskScore = CalculateRiskScore(decision);
    
    // Calculate overall quality score
    metrics.overallQuality = CalculateQualityScore(decision, conditions);
    
    // Determine quality rating
    metrics.qualityRating = GetQualityRating(metrics.overallQuality);
    
    // Make execution recommendation
    metrics.shouldExecute = ShouldExecuteDecision(metrics);
    
    // Generate validation notes
    metrics.validationNotes = GenerateValidationNotes(decision, conditions);
    
    // Record decision in history
    RecordDecision(decision, symbol, metrics, conditions);
    
    // Update statistics
    if(metrics.shouldExecute)
        m_approvedDecisions++;
    else
        m_rejectedDecisions++;
    
    m_averageQualityScore = (m_averageQualityScore * (m_totalValidations - 1) + metrics.overallQuality) / m_totalValidations;
    
    Print("🔍 Decision Validation Results:");
    Print("  - Overall Quality: ", DoubleToString(metrics.overallQuality, 3), " (", metrics.qualityRating, ")");
    Print("  - Confidence: ", DoubleToString(metrics.confidenceScore, 3));
    Print("  - Market Conditions: ", DoubleToString(metrics.marketConditionScore, 3));
    Print("  - Technical Score: ", DoubleToString(metrics.technicalScore, 3));
    Print("  - Risk Score: ", DoubleToString(metrics.riskScore, 3));
    Print("  - Execution Recommended: ", metrics.shouldExecute ? "YES" : "NO");
    
    return metrics.shouldExecute;
}

//+------------------------------------------------------------------+
//| Assess market conditions                                         |
//+------------------------------------------------------------------+
bool DecisionValidator::AssessMarketConditions(string symbol, MarketConditionAssessment &assessment)
{
    // Analyze spread conditions
    assessment.spreadScore = AnalyzeSpreadConditions(symbol);
    
    // Analyze volatility conditions
    assessment.volatilityScore = AnalyzeVolatilityConditions(symbol);
    
    // Analyze liquidity conditions
    assessment.liquidityScore = AnalyzeLiquidityConditions(symbol);
    
    // Analyze trend strength
    assessment.trendStrength = AnalyzeTrendStrength(symbol);
    
    // Analyze market regime
    assessment.marketRegimeScore = AnalyzeMarketRegime(symbol);
    
    // Calculate overall market condition score
    double overallScore = (assessment.spreadScore + assessment.volatilityScore + 
                          assessment.liquidityScore + assessment.marketRegimeScore) / 4.0;
    
    // Determine market condition rating
    assessment.marketCondition = GetConditionRating(overallScore);
    
    // Determine if market is tradeable
    assessment.isTradeable = (overallScore >= 0.6 && assessment.spreadScore >= 0.5);
    
    // Generate condition notes
    assessment.conditionNotes = GenerateConditionNotes(assessment);
    
    return true;
}

//+------------------------------------------------------------------+
//| Calculate confidence score                                       |
//+------------------------------------------------------------------+
double DecisionValidator::CalculateConfidenceScore(AIDecision &decision)
{
    double score = decision.confidence;
    
    // Adjust based on reasoning quality
    if(StringLen(decision.reasoning) > 50)
        score += 0.1;
    
    // Adjust based on action type (HOLD is safer)
    if(decision.action == "HOLD")
        score += 0.05;
    else if(decision.action == "BUY" || decision.action == "SELL")
        score += 0.0; // No adjustment for trading actions
    
    // Adjust based on risk-reward ratio
    if(decision.stopLossPips > 0)
    {
        double rrRatio = (double)decision.takeProfitPips / decision.stopLossPips;
        if(rrRatio >= 2.0)
            score += 0.1;
        else if(rrRatio >= 1.5)
            score += 0.05;
    }
    
    return MathMin(1.0, MathMax(0.0, score));
}

//+------------------------------------------------------------------+
//| Calculate overall quality score                                 |
//+------------------------------------------------------------------+
double DecisionValidator::CalculateQualityScore(AIDecision &decision, MarketConditionAssessment &conditions)
{
    // Weighted combination of all scores
    double confidenceWeight = 0.25;
    double marketWeight = 0.35;
    double technicalWeight = 0.25;
    double riskWeight = 0.15;
    
    double qualityScore = (CalculateConfidenceScore(decision) * confidenceWeight) +
                         (conditions.spreadScore * 0.4 + conditions.volatilityScore * 0.3 + 
                          conditions.liquidityScore * 0.3) * marketWeight +
                         (CalculateTechnicalScore(decision, conditions.marketCondition) * technicalWeight) +
                         (CalculateRiskScore(decision) * riskWeight);
    
    return MathMin(1.0, MathMax(0.0, qualityScore));
}

//+------------------------------------------------------------------+
//| Analyze spread conditions                                        |
//+------------------------------------------------------------------+
double DecisionValidator::AnalyzeSpreadConditions(string symbol)
{
    double ask = SymbolInfoDouble(symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(symbol, SYMBOL_BID);
    double spread = ask - bid;
    
    // Convert to pips
    int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
    double pipValue = (digits == 5 || digits == 3) ? 0.0001 : 0.01;
    if(digits == 3 || digits == 5) pipValue *= 10;
    
    double spreadPips = spread / pipValue;
    
    // Score based on spread quality
    if(spreadPips <= m_excellentSpreadThreshold)
        return 1.0;
    else if(spreadPips <= m_goodSpreadThreshold)
        return 0.8;
    else if(spreadPips <= m_fairSpreadThreshold)
        return 0.6;
    else if(spreadPips <= m_maxSpreadPips)
        return 0.4;
    else
        return 0.2;
}

//+------------------------------------------------------------------+
//| Analyze volatility conditions                                   |
//+------------------------------------------------------------------+
double DecisionValidator::AnalyzeVolatilityConditions(string symbol)
{
    double atr = GetATRValue(symbol, PERIOD_H1);
    
    if(atr <= 0) return 0.5; // Default if ATR unavailable
    
    // Score based on optimal volatility range
    if(atr >= m_optimalVolatilityRange[0] && atr <= m_optimalVolatilityRange[1])
        return 1.0;
    else if(atr >= m_minVolatilityATR && atr <= m_maxVolatilityATR)
        return 0.7;
    else if(atr < m_minVolatilityATR)
        return 0.4; // Too low volatility
    else
        return 0.3; // Too high volatility
}

//+------------------------------------------------------------------+
//| Analyze liquidity conditions                                    |
//+------------------------------------------------------------------+
double DecisionValidator::AnalyzeLiquidityConditions(string symbol)
{
    // Check if market session is active
    if(!IsMarketSession(symbol))
        return 0.3;
    
    // Get volume ratio
    double volumeRatio = GetVolumeRatio(symbol, PERIOD_M15);
    
    if(volumeRatio >= 1.5)
        return 1.0; // High liquidity
    else if(volumeRatio >= 1.0)
        return 0.8; // Good liquidity
    else if(volumeRatio >= 0.7)
        return 0.6; // Fair liquidity
    else
        return 0.4; // Low liquidity
}

//+------------------------------------------------------------------+
//| Analyze trend strength                                          |
//+------------------------------------------------------------------+
double DecisionValidator::AnalyzeTrendStrength(string symbol)
{
    // Simple trend strength based on EMA alignment
    int ema20_handle = iMA(symbol, PERIOD_H1, 20, 0, MODE_EMA, PRICE_CLOSE);
    int ema50_handle = iMA(symbol, PERIOD_H1, 50, 0, MODE_EMA, PRICE_CLOSE);
    int ema100_handle = iMA(symbol, PERIOD_H1, 100, 0, MODE_EMA, PRICE_CLOSE);
    
    double ema20_buffer[1], ema50_buffer[1], ema100_buffer[1];
    if(CopyBuffer(ema20_handle, 0, 0, 1, ema20_buffer) <= 0 ||
       CopyBuffer(ema50_handle, 0, 0, 1, ema50_buffer) <= 0 ||
       CopyBuffer(ema100_handle, 0, 0, 1, ema100_buffer) <= 0) return 0.5;
    
    double ema20 = ema20_buffer[0];
    double ema50 = ema50_buffer[0];
    double ema100 = ema100_buffer[0];
    double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
    
    if(ema20 <= 0 || ema50 <= 0 || ema100 <= 0) return 0.5;
    
    // Check for strong uptrend
    if(currentPrice > ema20 && ema20 > ema50 && ema50 > ema100)
        return 1.0;
    
    // Check for strong downtrend
    if(currentPrice < ema20 && ema20 < ema50 && ema50 < ema100)
        return 1.0;
    
    // Check for weak trend
    if((currentPrice > ema20 && ema20 > ema50) || (currentPrice < ema20 && ema20 < ema50))
        return 0.7;
    
    // Sideways/choppy market
    return 0.4;
}

//+------------------------------------------------------------------+
//| Analyze market regime                                           |
//+------------------------------------------------------------------+
double DecisionValidator::AnalyzeMarketRegime(string symbol)
{
    // Combine trend strength and volatility for regime analysis
    double trendStrength = AnalyzeTrendStrength(symbol);
    double volatilityScore = AnalyzeVolatilityConditions(symbol);
    
    // Trending market with good volatility is ideal
    if(trendStrength >= 0.8 && volatilityScore >= 0.7)
        return 1.0;
    
    // Moderate trend with acceptable volatility
    if(trendStrength >= 0.6 && volatilityScore >= 0.6)
        return 0.8;
    
    // Weak trend or poor volatility
    if(trendStrength >= 0.4 || volatilityScore >= 0.5)
        return 0.6;
    
    // Poor market regime
    return 0.3;
}

//+------------------------------------------------------------------+
//| Calculate technical score                                        |
//+------------------------------------------------------------------+
double DecisionValidator::CalculateTechnicalScore(AIDecision &decision, string symbol)
{
    double score = 0.5; // Base score
    
    // Analyze RSI conditions
    int rsi_handle = iRSI(symbol, PERIOD_H1, 14, PRICE_CLOSE);
    double rsi_buffer[1];
    if(CopyBuffer(rsi_handle, 0, 0, 1, rsi_buffer) <= 0) return 0.5;
    double rsi = rsi_buffer[0];
    if(rsi > 0)
    {
        if(decision.action == "BUY" && rsi < 40)
            score += 0.2; // Good buy signal in oversold
        else if(decision.action == "SELL" && rsi > 60)
            score += 0.2; // Good sell signal in overbought
        else if(decision.action == "HOLD" && rsi >= 40 && rsi <= 60)
            score += 0.1; // Good hold in neutral zone
    }
    
    // Analyze MACD conditions
    int macd_handle = iMACD(symbol, PERIOD_H1, 12, 26, 9, PRICE_CLOSE);
    double macd_main_buffer[1], macd_signal_buffer[1];
    
    if(CopyBuffer(macd_handle, 0, 0, 1, macd_main_buffer) <= 0 ||
       CopyBuffer(macd_handle, 1, 0, 1, macd_signal_buffer) <= 0) return 0.5;
    
    double macdMain = macd_main_buffer[0];
    double macdSignal = macd_signal_buffer[0];
    
    if(macdMain != 0 && macdSignal != 0)
    {
        if(decision.action == "BUY" && macdMain > macdSignal)
            score += 0.15;
        else if(decision.action == "SELL" && macdMain < macdSignal)
            score += 0.15;
    }
    
    // Analyze support/resistance levels
    double currentPrice = SymbolInfoDouble(symbol, SYMBOL_BID);
    
    // Get 24-hour high and low using proper MQL5 syntax
    double high_buffer[24], low_buffer[24];
    if(CopyHigh(symbol, PERIOD_H1, 0, 24, high_buffer) <= 0 ||
       CopyLow(symbol, PERIOD_H1, 0, 24, low_buffer) <= 0) return 0.5;
    
    double high24h = high_buffer[ArrayMaximum(high_buffer)];
    double low24h = low_buffer[ArrayMinimum(low_buffer)];
    
    if(high24h > 0 && low24h > 0)
    {
        double range = high24h - low24h;
        double position = (currentPrice - low24h) / range;
        
        if(decision.action == "BUY" && position < 0.3)
            score += 0.15; // Buy near support
        else if(decision.action == "SELL" && position > 0.7)
            score += 0.15; // Sell near resistance
    }
    
    return MathMin(1.0, MathMax(0.0, score));
}

//+------------------------------------------------------------------+
//| Calculate risk score                                            |
//+------------------------------------------------------------------+
double DecisionValidator::CalculateRiskScore(AIDecision &decision)
{
    double score = 0.5; // Base score
    
    // Evaluate risk-reward ratio
    if(decision.stopLossPips > 0)
    {
        double rrRatio = (double)decision.takeProfitPips / decision.stopLossPips;
        if(rrRatio >= 3.0)
            score += 0.3;
        else if(rrRatio >= 2.0)
            score += 0.2;
        else if(rrRatio >= 1.5)
            score += 0.1;
        else if(rrRatio < 1.0)
            score -= 0.2;
    }
    
    // Evaluate position size
    if(decision.lotSize <= 0.01)
        score += 0.1; // Conservative size
    else if(decision.lotSize <= 0.05)
        score += 0.05;
    else if(decision.lotSize > 0.1)
        score -= 0.1; // Aggressive size
    
    // Evaluate stop loss size
    if(decision.stopLossPips >= 20 && decision.stopLossPips <= 50)
        score += 0.1; // Reasonable stop loss
    else if(decision.stopLossPips < 15)
        score -= 0.1; // Too tight
    else if(decision.stopLossPips > 80)
        score -= 0.1; // Too wide
    
    return MathMin(1.0, MathMax(0.0, score));
}

//+------------------------------------------------------------------+
//| Determine if decision should be executed                        |
//+------------------------------------------------------------------+
bool DecisionValidator::ShouldExecuteDecision(DecisionQualityMetrics &metrics)
{
    // Must meet minimum thresholds
    if(metrics.confidenceScore < m_minConfidenceThreshold)
        return false;
    
    if(metrics.overallQuality < m_minQualityThreshold)
        return false;
    
    // Additional checks for trading actions
    if(metrics.marketConditionScore < 0.5)
        return false;
    
    if(metrics.riskScore < 0.4)
        return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Get quality rating string                                       |
//+------------------------------------------------------------------+
string DecisionValidator::GetQualityRating(double qualityScore)
{
    if(qualityScore >= 0.9) return "EXCELLENT";
    else if(qualityScore >= 0.75) return "GOOD";
    else if(qualityScore >= 0.6) return "FAIR";
    else return "POOR";
}

//+------------------------------------------------------------------+
//| Get condition rating string                                     |
//+------------------------------------------------------------------+
string DecisionValidator::GetConditionRating(double conditionScore)
{
    if(conditionScore >= 0.85) return "EXCELLENT";
    else if(conditionScore >= 0.7) return "GOOD";
    else if(conditionScore >= 0.55) return "FAIR";
    else return "POOR";
}

//+------------------------------------------------------------------+
//| Record decision in history                                      |
//+------------------------------------------------------------------+
void DecisionValidator::RecordDecision(AIDecision &decision, string symbol, DecisionQualityMetrics &metrics,
                                     MarketConditionAssessment &conditions)
{
    DecisionHistoryEntry entry;
    
    entry.timestamp = TimeCurrent();
    entry.symbol = symbol;
    entry.action = decision.action;
    entry.lotSize = decision.lotSize;
    entry.stopLossPips = decision.stopLossPips;
    entry.takeProfitPips = decision.takeProfitPips;
    entry.confidence = decision.confidence;
    entry.qualityScore = metrics.overallQuality;
    entry.sourceTimeframe = decision.sourceTimeframe;
    entry.reasoning = decision.reasoning;
    entry.wasExecuted = metrics.shouldExecute;
    entry.executionPrice = 0.0; // Will be updated later
    entry.finalPL = 0.0; // Will be updated later
    entry.outcome = "PENDING";
    entry.metrics = metrics;
    entry.conditions = conditions;
    
    AddToHistory(entry);
}

//+------------------------------------------------------------------+
//| Add entry to history                                            |
//+------------------------------------------------------------------+
void DecisionValidator::AddToHistory(DecisionHistoryEntry &entry)
{
    if(m_currentHistoryIndex >= m_maxHistorySize)
    {
        // Shift array to make room
        for(int i = 0; i < m_maxHistorySize - 1; i++)
        {
            m_decisionHistory[i] = m_decisionHistory[i + 1];
        }
        m_currentHistoryIndex = m_maxHistorySize - 1;
    }
    
    m_decisionHistory[m_currentHistoryIndex] = entry;
    m_currentHistoryIndex++;
}

//+------------------------------------------------------------------+
//| Get ATR value                                                   |
//+------------------------------------------------------------------+
double DecisionValidator::GetATRValue(string symbol, ENUM_TIMEFRAMES timeframe = PERIOD_H1)
{
    int atr_handle = iATR(symbol, timeframe, 14);
    double atr_buffer[1];
    if(CopyBuffer(atr_handle, 0, 0, 1, atr_buffer) <= 0) return 0.0;
    double atr = atr_buffer[0];
    return atr;
}

//+------------------------------------------------------------------+
//| Get volume ratio                                                |
//+------------------------------------------------------------------+
double DecisionValidator::GetVolumeRatio(string symbol, ENUM_TIMEFRAMES timeframe = PERIOD_H1)
{
    long currentVolume = iVolume(symbol, timeframe, 0);
    long avgVolume = 0;
    
    // Calculate average volume over last 20 periods
    for(int i = 1; i <= 20; i++)
    {
        avgVolume += iVolume(symbol, timeframe, i);
    }
    avgVolume /= 20;
    
    if(avgVolume > 0)
        return (double)currentVolume / avgVolume;
    else
        return 1.0;
}

//+------------------------------------------------------------------+
//| Check if market session is active                              |
//+------------------------------------------------------------------+
bool DecisionValidator::IsMarketSession(string symbol)
{
    MqlDateTime dt;
    TimeToStruct(TimeCurrent(), dt);
    
    int currentHour = dt.hour;
    
    // London session: 8-17 GMT
    // New York session: 13-22 GMT
    // Overlap: 13-17 GMT (best liquidity)
    
    return (currentHour >= 8 && currentHour <= 22);
}

//+------------------------------------------------------------------+
//| Generate validation notes                                       |
//+------------------------------------------------------------------+
string DecisionValidator::GenerateValidationNotes(AIDecision &decision, MarketConditionAssessment &conditions)
{
    string notes = "Validation Analysis:\n";
    notes += "- Action: " + decision.action + " with " + DoubleToString(decision.confidence, 2) + " confidence\n";
    notes += "- Market Conditions: " + conditions.marketCondition + "\n";
    notes += "- Spread Quality: " + DoubleToString(conditions.spreadScore, 2) + "\n";
    notes += "- Volatility: " + DoubleToString(conditions.volatilityScore, 2) + "\n";
    notes += "- Liquidity: " + DoubleToString(conditions.liquidityScore, 2) + "\n";
    
    if(decision.stopLossPips > 0)
    {
        double rrRatio = (double)decision.takeProfitPips / decision.stopLossPips;
        notes += "- Risk:Reward Ratio: 1:" + DoubleToString(rrRatio, 1) + "\n";
    }
    
    return notes;
}

//+------------------------------------------------------------------+
//| Generate condition notes                                        |
//+------------------------------------------------------------------+
string DecisionValidator::GenerateConditionNotes(MarketConditionAssessment &conditions)
{
    string notes = "Market Condition Analysis:\n";
    notes += "- Overall Rating: " + conditions.marketCondition + "\n";
    notes += "- Spread Score: " + DoubleToString(conditions.spreadScore, 2) + "\n";
    notes += "- Volatility Score: " + DoubleToString(conditions.volatilityScore, 2) + "\n";
    notes += "- Liquidity Score: " + DoubleToString(conditions.liquidityScore, 2) + "\n";
    notes += "- Market Regime Score: " + DoubleToString(conditions.marketRegimeScore, 2) + "\n";
    notes += "- Tradeable: " + (conditions.isTradeable ? "YES" : "NO");
    
    return notes;
}

//+------------------------------------------------------------------+
//| Get validation success rate                                     |
//+------------------------------------------------------------------+
double DecisionValidator::GetValidationSuccessRate()
{
    if(m_totalValidations == 0) return 0.0;
    return (double)m_approvedDecisions / m_totalValidations * 100.0;
}

//+------------------------------------------------------------------+
//| Get average decision quality                                    |
//+------------------------------------------------------------------+
double DecisionValidator::GetAverageDecisionQuality()
{
    return m_averageQualityScore;
}

//+------------------------------------------------------------------+
//| Print validation report                                         |
//+------------------------------------------------------------------+
void DecisionValidator::PrintValidationReport()
{
    Print("=== Decision Validation Report ===");
    Print("Total Validations: ", m_totalValidations);
    Print("Approved Decisions: ", m_approvedDecisions);
    Print("Rejected Decisions: ", m_rejectedDecisions);
    Print("Approval Rate: ", DoubleToString(GetValidationSuccessRate(), 1), "%");
    Print("Average Quality Score: ", DoubleToString(m_averageQualityScore, 3));
    Print("History Entries: ", m_currentHistoryIndex);
}

//+------------------------------------------------------------------+
//| Check if initialized                                            |
//+------------------------------------------------------------------+
bool DecisionValidator::IsInitialized()
{
    return m_initialized;
}

#endif // DECISION_VALIDATOR_MQH