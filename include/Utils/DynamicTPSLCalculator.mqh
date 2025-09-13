//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                       DynamicTPSLCalculator.mqh |
//|                    Dynamic TP/SL Calculator based on ATR        |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property link      ""

//+------------------------------------------------------------------+
//| Dynamic TP/SL calculation results                               |
//+------------------------------------------------------------------+
struct TPSLResult
{
    double stopLossPips;
    double takeProfitPips;
    double atrValue;
    double supportLevel;
    double resistanceLevel;
    string calculationMethod;
};

//+------------------------------------------------------------------+
//| Dynamic TP/SL Calculator Class                                  |
//+------------------------------------------------------------------+
class CDynamicTPSLCalculator
{
private:
    string m_symbol;
    ENUM_TIMEFRAMES m_timeframe;
    int m_atrPeriod;
    double m_atrMultiplierSL;
    double m_atrMultiplierTP;
    double m_minSLPips;
    double m_maxSLPips;
    double m_minTPPips;
    double m_maxTPPips;
    
    // ATR handle
    int m_atrHandle;
    
    // Support/Resistance calculation
    int m_lookbackPeriods;
    
public:
    //+------------------------------------------------------------------+
    //| Constructor                                                      |
    //+------------------------------------------------------------------+
    CDynamicTPSLCalculator(string symbol = "", 
                         ENUM_TIMEFRAMES timeframe = PERIOD_M15,
                         int atrPeriod = 14,
                         double atrMultiplierSL = 1.5,
                         double atrMultiplierTP = 2.5,
                         double minSLPips = 10.0,
                         double maxSLPips = 100.0,
                         double minTPPips = 15.0,
                         double maxTPPips = 200.0,
                         int lookbackPeriods = 20)
    {
        m_symbol = (symbol == "") ? Symbol() : symbol;
        m_timeframe = timeframe;
        m_atrPeriod = atrPeriod;
        m_atrMultiplierSL = atrMultiplierSL;
        m_atrMultiplierTP = atrMultiplierTP;
        m_minSLPips = minSLPips;
        m_maxSLPips = maxSLPips;
        m_minTPPips = minTPPips;
        m_maxTPPips = maxTPPips;
        m_lookbackPeriods = lookbackPeriods;
        m_atrHandle = INVALID_HANDLE;
        
        Initialize();
    }
    
    //+------------------------------------------------------------------+
    //| Destructor                                                       |
    //+------------------------------------------------------------------+
    ~CDynamicTPSLCalculator()
    {
        if(m_atrHandle != INVALID_HANDLE)
            IndicatorRelease(m_atrHandle);
    }
    
    //+------------------------------------------------------------------+
    //| Initialize ATR indicator                                         |
    //+------------------------------------------------------------------+
    bool Initialize()
    {
        m_atrHandle = iATR(m_symbol, m_timeframe, m_atrPeriod);
        if(m_atrHandle == INVALID_HANDLE)
        {
            Print("❌ Failed to create ATR indicator for symbol: ", m_symbol);
            return false;
        }
        
        // Wait for indicator to be ready
        int timeout = 100;
        while(BarsCalculated(m_atrHandle) < 1 && timeout > 0)
        {
            Sleep(50);
            timeout--;
        }
        
        if(BarsCalculated(m_atrHandle) < 1)
        {
            Print("❌ ATR indicator failed to calculate for symbol: ", m_symbol);
            return false;
        }
        
        return true;
    }
    
    //+------------------------------------------------------------------+
    //| Calculate dynamic TP/SL based on ATR and market conditions      |
    //+------------------------------------------------------------------+
    TPSLResult CalculateTPSL(ENUM_ORDER_TYPE orderType, double entryPrice = 0.0)
    {
        TPSLResult result;
        ZeroMemory(result);
        
        if(m_atrHandle == INVALID_HANDLE)
        {
            Print("❌ ATR handle invalid, using default values");
            result.stopLossPips = 25.0;
            result.takeProfitPips = 50.0;
            result.calculationMethod = "FALLBACK_DEFAULT";
            return result;
        }
        
        // Get current ATR value
        double atrArray[1];
        if(CopyBuffer(m_atrHandle, 0, 1, 1, atrArray) <= 0)
        {
            Print("❌ Failed to get ATR value, using default");
            result.stopLossPips = 25.0;
            result.takeProfitPips = 50.0;
            result.calculationMethod = "FALLBACK_ATR_ERROR";
            return result;
        }
        
        double atrValue = atrArray[0];
        result.atrValue = atrValue;
        
        // Convert ATR to pips
        double pointsPerPip = (Digits() == 5 || Digits() == 3) ? 10.0 : 1.0;
        double atrPips = (atrValue / Point()) / pointsPerPip;
        
        Print("🔢 ATR Analysis: Value=", DoubleToString(atrValue, Digits()), 
              " Pips=", DoubleToString(atrPips, 1), 
              " Digits=", Digits(), 
              " PointsPerPip=", pointsPerPip);
        
        // Calculate support and resistance levels
        CalculateSupportResistance(result);
        
        // Calculate base TP/SL from ATR
        double baseSLPips = atrPips * m_atrMultiplierSL;
        double baseTPPips = atrPips * m_atrMultiplierTP;
        
        // Apply constraints
        result.stopLossPips = MathMax(m_minSLPips, MathMin(m_maxSLPips, baseSLPips));
        result.takeProfitPips = MathMax(m_minTPPips, MathMin(m_maxTPPips, baseTPPips));
        
        // Adjust based on support/resistance if we have valid levels
        if(result.supportLevel > 0 && result.resistanceLevel > 0)
        {
            AdjustForSupportResistance(result, orderType, entryPrice);
        }
        
        // Ensure TP is always larger than SL (risk/reward ratio)
        if(result.takeProfitPips <= result.stopLossPips)
        {
            result.takeProfitPips = result.stopLossPips * 2.0;
        }
        
        result.calculationMethod = "ATR_DYNAMIC";
        
        Print("✅ Dynamic TP/SL: SL=", DoubleToString(result.stopLossPips, 1), 
              " pips, TP=", DoubleToString(result.takeProfitPips, 1), 
              " pips, ATR=", DoubleToString(atrPips, 1), " pips");
        
        return result;
    }
    
    //+------------------------------------------------------------------+
    //| Calculate support and resistance levels                         |
    //+------------------------------------------------------------------+
    void CalculateSupportResistance(TPSLResult &result)
    {
        double highs[], lows[];
        
        if(CopyHigh(m_symbol, m_timeframe, 1, m_lookbackPeriods, highs) != m_lookbackPeriods ||
           CopyLow(m_symbol, m_timeframe, 1, m_lookbackPeriods, lows) != m_lookbackPeriods)
        {
            Print("⚠️ Failed to get price data for support/resistance calculation");
            result.supportLevel = 0;
            result.resistanceLevel = 0;
            return;
        }
        
        // Find recent support (lowest low) and resistance (highest high)
        result.supportLevel = lows[ArrayMinimum(lows)];
        result.resistanceLevel = highs[ArrayMaximum(highs)];
        
        double currentPrice = SymbolInfoDouble(m_symbol, SYMBOL_BID);
        
        Print("📊 S/R Levels: Support=", DoubleToString(result.supportLevel, Digits()),
              " Resistance=", DoubleToString(result.resistanceLevel, Digits()),
              " Current=", DoubleToString(currentPrice, Digits()));
    }
    
    //+------------------------------------------------------------------+
    //| Adjust TP/SL based on support/resistance levels                 |
    //+------------------------------------------------------------------+
    void AdjustForSupportResistance(TPSLResult &result, ENUM_ORDER_TYPE orderType, double entryPrice)
    {
        if(entryPrice <= 0.0)
            entryPrice = (orderType == ORDER_TYPE_BUY) ? 
                         SymbolInfoDouble(m_symbol, SYMBOL_ASK) : 
                         SymbolInfoDouble(m_symbol, SYMBOL_BID);
        
        double pointsPerPip = (Digits() == 5 || Digits() == 3) ? 10.0 : 1.0;
        
        if(orderType == ORDER_TYPE_BUY)
        {
            // For BUY: SL near support, TP near resistance
            if(result.supportLevel > 0 && result.supportLevel < entryPrice)
            {
                double supportSLPips = ((entryPrice - result.supportLevel) / Point()) / pointsPerPip;
                if(supportSLPips >= m_minSLPips && supportSLPips <= m_maxSLPips)
                {
                    result.stopLossPips = supportSLPips;
                    result.calculationMethod += "_SUPPORT_ADJUSTED";
                }
            }
            
            if(result.resistanceLevel > 0 && result.resistanceLevel > entryPrice)
            {
                double resistanceTPPips = ((result.resistanceLevel - entryPrice) / Point()) / pointsPerPip;
                if(resistanceTPPips >= m_minTPPips && resistanceTPPips <= m_maxTPPips)
                {
                    result.takeProfitPips = resistanceTPPips;
                    result.calculationMethod += "_RESISTANCE_ADJUSTED";
                }
            }
        }
        else if(orderType == ORDER_TYPE_SELL)
        {
            // For SELL: SL near resistance, TP near support
            if(result.resistanceLevel > 0 && result.resistanceLevel > entryPrice)
            {
                double resistanceSLPips = ((result.resistanceLevel - entryPrice) / Point()) / pointsPerPip;
                if(resistanceSLPips >= m_minSLPips && resistanceSLPips <= m_maxSLPips)
                {
                    result.stopLossPips = resistanceSLPips;
                    result.calculationMethod += "_RESISTANCE_ADJUSTED";
                }
            }
            
            if(result.supportLevel > 0 && result.supportLevel < entryPrice)
            {
                double supportTPPips = ((entryPrice - result.supportLevel) / Point()) / pointsPerPip;
                if(supportTPPips >= m_minTPPips && supportTPPips <= m_maxTPPips)
                {
                    result.takeProfitPips = supportTPPips;
                    result.calculationMethod += "_SUPPORT_ADJUSTED";
                }
            }
        }
    }
    
    //+------------------------------------------------------------------+
    //| Get current ATR value in pips                                   |
    //+------------------------------------------------------------------+
    double GetCurrentATRPips()
    {
        if(m_atrHandle == INVALID_HANDLE)
            return 0.0;
            
        double atrArray[1];
        if(CopyBuffer(m_atrHandle, 0, 1, 1, atrArray) <= 0)
            return 0.0;
            
        double pointsPerPip = (Digits() == 5 || Digits() == 3) ? 10.0 : 1.0;
        return (atrArray[0] / Point()) / pointsPerPip;
    }
    
    //+------------------------------------------------------------------+
    //| Update parameters                                                |
    //+------------------------------------------------------------------+
    void UpdateParameters(double atrMultiplierSL, double atrMultiplierTP, 
                         double minSLPips, double maxSLPips, 
                         double minTPPips, double maxTPPips)
    {
        m_atrMultiplierSL = atrMultiplierSL;
        m_atrMultiplierTP = atrMultiplierTP;
        m_minSLPips = minSLPips;
        m_maxSLPips = maxSLPips;
        m_minTPPips = minTPPips;
        m_maxTPPips = maxTPPips;
    }
};